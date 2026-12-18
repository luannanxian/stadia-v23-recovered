# Stock 固件触觉/马达链路分析

> 对原厂 `bruce_pvt_a_prod_signed.bin` 的静态分析笔记，不是厂商上游文档或原稿。
> 分析对象 SHA-256：`466ddd2dbcd8d1a66e2826f25849a6e5e45d9bb7e696e3fe0d500af56a5507a3`。

## 1. 从 HID Report 5 入口到状态

### `0x60058b64`：HID 输出报告入口

- 检查指针非空，`size-1 <= 0xfe`（长度为 1..255）。
- 要求 `report[0] == 5`；否则走 `Invalid data length: ...` 日志路径。
- 若为 Report 5，将 `report+1` 和 `size-1` 传给 `0x60058aa8`。

### `0x60058aa8`：解析两路强度

- 要求 payload 长度至少 4 字节。
- 将 4 字节按小端读成两个 `uint16_t`，写入状态结构 `0x2001a430` 的前四个字节：
  - `state + 0`: 第一个 16 位值
  - `state + 2`: 第二个 16 位值
  - 后续 `Haptics cluster` 路径将第一路作为左通道、第二路作为右通道。
- 读取 `state + 4` 的定时器 handle，通过 `0x600ca560` 获取 tick，调用 `xTimerGenericCommand`，命令字为 6（FreeRTOS `START_FROM_ISR`）。
- 返回唤醒标志为真时，向 `SCB->ICSR` (`0xe000ed04`) 写 `0x10000000`，触发 PendSV。

## 2. `HidRumbleTimer` 与到期回调

- 初始化在 `0x60058e84` 附近，实际构造器为 `0x60058e0c`。
- 定时器名字符串：`HidRumbleTimer`。
- period = 1 tick，auto-reload = 0（one-shot）。
- timer ID 为 `0x2001a430` 状态对象。
- 状态结构中保存：
  - `state + 8`：到 `0x600d3681` 的跳板
  - `state + 12`：到 `0x60058a7d` 的回调
- 到期回调 `0x600d36c4`：
  1. 取回 timer ID（即状态对象）；
  2. 载入 `state+8` / `state+12`；
  3. 经 `0x600d3680` 跳板，以状态对象为参数调用 `0x60058a7c`。
- `0x60058a7c` 从状态中取两个 `uint16_t`，构造两个小型 pulse 结构，valid 标志都填 1，然后调用：
  `0x600d6d2a(0x2000cfd0, left_pulse, right_pulse, 1)`。

每收到一帧 Report 5 都会重新启动这个 one-shot 定时器，因此实际应用时间在最后一帧之后约 1 个 tick。

## 3. Haptics cluster

`0x2000cfd0` 为 cluster 对象。初始化处把：

- `cluster+4` = 左通道对象 `0x2000ce88`（`0x200064c0 + 0x69c8`）
- `cluster+0xc` = 右通道对象 `0x2000cf2c`（`0x200064c0 + 0x6a6c`）
- `cluster+8` / `cluster+0x10`：左右当前强度

写入。左右通道对象通过 `0x60072260` 分别初始化，名字来自 `haptics_cluster.cc` 及 `haptics.cc` 相关路径。

### `0x600658b4`：应用左右强度

- 把左/右 `uint16_t` 写入 `cluster+8` 和 `cluster+0x10`。
- 左通道指针在 `cluster+4`，右通道指针在 `cluster+0xc`。
- 对有效通道调用 `0x600d6cf8`，内部转到 `0x6006573c`；强度为 0 时走 `0x600656a0` 停止路径。
- 当 `cluster+0xcc` 关闭时，会跳过 PWM duty 更新；硬件 PWM 路径以该标志打开为前提。

### `0x6006573c`：强度换算与 PWM 更新

- 非零强度先 `xTimerStart` 启动通道自己的定时器（`0x60065760` 附近的 `xTimerGenericCommand` 调用）。
- 用浮点将 16 位强度转换为百分比：

  ```c
  duty = (float)strength * 100.0f / 65535.0f;
  ```

- 调 `0x600655dc` 做电池电压补偿（失败日志：`Failed to get battery voltage, can't scale haptics.`）。
- 再按通道对象中的两个使能位分别调用：
  - `0x600601a4`（PWM A 对应的设置路径）
  - `0x60060284`（PWM B 对应的设置路径）
- 最后通过 `0x600cedd8` 更新一个位图，并调用 `0x600d4ada` 更新 MCTRL/LDOK。
- 底层 `0x6006012c` 根据 `*param_1` 选择 eFlexPWM 实例；`0x600600c4` 选择子模块；`0x600600f8` 给出该子模块的位掩码。

## 4. 硬件映射（Board-level 验证）

以下映射与公开的 [Stadia controller hardware-pinout](https://github.com/gomezluisj/stadia-controller-re/blob/94a19710032d820ab80d636a974c0f32e98e25d9/docs/hardware-pinout.md) 及 Stock pinmux 常量一致：

| | 左马达（heavy ERM） | 右马达（lighter ERM） |
|---|---|---|
| eFlexPWM | FlexPWM4 SM2 Ch A (`FLEXPWM4_PWMA02`) | FlexPWM4 SM3 Ch A (`FLEXPWM4_PWMA03`) |
| PWM 输出 | `GPIO_B1_14` | `GPIO_B1_15` |
| MUX 寄存器 | `0x401F81B4 = ALT1` | `0x401F81B8 = ALT1` |
| SELECT_INPUT | `0x401F849C = 1` | `0x401F84A0 = 1` |
| 驱动使能 GPIO | `GPIO2_16` (`GPIO_B1_00`) | `GPIO2_17` (`GPIO_B1_01`) |
| 使能 MUX | `0x401F817C = ALT5` | `0x401F8180 = ALT5` |
| 使能极性 | **active-LOW: 0=ON, 1=OFF** | **active-LOW: 0=ON, 1=OFF** |

补充：

- `PWM4_BASE = 0x403E8000`。
- `XBARA1 @ 0x403BC000` 需要把 `LOGIC_HIGH` 路由到 `FLEXPWM4_FAULT0..3`（选择码 `0x13F,0x140,0x125,0x126`），并清 `SM2/SM3.DISMAP0=0`；**不要写 DISMAP1 (+0x2E)**，MIMXRT1061 上为保留位。
- 参考实现设置 `CTRL2 = INDEP|FORCE`、`CTRL = FULL|PRSC(/64)|LDMOD`、`VAL1 = 69`（约 30 kHz）。
- 未发现 I2C 可配置的独立电机驱动芯片；现有证据是 PWM + 两路 GPIO driver-enable，未见可确认的驱动 IC 型号。

## 5. Watchdog

- 每个通道构造时经 `0x60072260` 建立名为 `Haptic watchdog` 的软件定时器，period = 5000 ticks。
- 到期回调路径 `0x6007143c` 记录 `Haptics watchdog expired: Stopping motor`，随后调用 `0x600656a0` 停马达。

## 6. 证据与限制

- 主要 REA Evidence：`ev_19025e704849d1f446ac362c74a90ebb6dab8f880f4980003750f3afb53fd94f`（`0x60058b64`）、`ev_5179a797fd52e4886d5c991c5914c26e7719da84df6bdd8c70a64b94b39455e7`（`0x60058aa8`）、`ev_2e5911e41123a71ae920580abdc3bf36499bc027589b5565e507ab6e0c31be8b`（timer 构造）、`ev_4e5ab4173d6072324d66acbfba02126dbf6292173b89ae5e670e773bce2429f7`（到期回调）、`ev_17b4a5ca85b7f989938f0cea4fb69f3232653ba768908e373ad37633b86b83ab`（cluster 分发）、`ev_230d4470c90b7938bce5bb090d94926df358072537aec79d564d11132ae923f8`（转换到 PWM）。
- 以上为静态分析；未做真机电流/波形测量，`1 tick` 的具体毫秒值未单独确认。
