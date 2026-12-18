# Stock 固件 LED 呼吸/渐变链路分析

> 对原厂 `bruce_pvt_a_prod_signed.bin` 的静态分析笔记，不是厂商上游文档或原稿。
> 分析对象 SHA-256：`466ddd2dbcd8d1a66e2826f25849a6e5e45d9bb7e696e3fe0d500af56a5507a3`。

## 1. 硬件

- 驱动：TI **LP5562**，I2C 地址 0x30。
- 总线：`LPI2C2 @ 0x403F4000`，引脚 `GPIO_B0_04/05 ALT2`（IOMUXC 选择 `0x401F84D4/D8 = 1`）。
- **没有独立 EN/使能脚**。
- 通道对应关系（硬件验证）：`B_PWM 0x02` 未连接 LED，`G_PWM 0x03` 橙色/琥珀色，`R_PWM 0x04` 红色，`W_PWM 0x0E` 白色。
- 驱动底层：
  - `0x6006b10c` 写 PWM 寄存器 `0x04, 0x03, 0x02, 0x0E`；
  - `0x6006b1d0` 写各通道电流寄存器 `0x07, 0x06, 0x05, 0x0F`；
  - `0x6006b02c` 为 LP5562 初始化（CHIP_EN、运行模式、取消掉电等）。

## 2. 图案表与命名的呼吸过渡

Stock 中没有一个叫 `breathing` 的函数或字符串；呼吸/渐变由图中的 LED 图案域实现。`gotham_patterns.cc` 的构造代码在 `0x60067280` 附近，建立带名字的 pattern 描述对象。

```text
Fade out then into white
Fade out then into orange
Fade out then off
Ramp orange down
Ramp white down
Ramp white down to dim
Ramp white up from dim
Ramp white on from off
LedOff / LedOffSilent
WakeOrange / WakeWhite / WakeWhiteOn
Connected / ConnectedDim
OobeDiscovery / OobeDiscoveryAlt1 / Alt2 / OobeInProgress
...
```

- `FUN_600670f4(id)` 是普通 top-level LED pattern 的查表函数（switch 共 39 个 ID）。
- `Ramp ...` 是独立的过渡对象，不在 `FUN_600670f4` 的普通 ID 表内；不能直接当作普通 pattern ID 传入。
- 相关过渡对象：

| 对象地址 | 名称 | 语义 |
|---|---|---|
| `0x2001cb60` | `Ramp white down to dim` | 白色逐渐暗到微亮 |
| `0x2001cb78` | `Ramp white up from dim` | 白色从微亮逐渐升到最亮 |
| `0x2001c9e0` | `Ramp white down` | 白色下降 |
| `0x2001c950` | `Ramp white on from off` | 白色从熄灭渐亮 |
| `0x2001ca70` | `Ramp orange down` | 橙色下降 |

## 3. 白色呼吸的亮度曲线

从 `Ramp white up from dim`（`0x2001cb78`）的 6 个 step 和指针表解码：

- 共 6 个 step，每个 step `50 ms`，对象总时长 `300 ms`；
- 亮度级别依次为：

```text
25 → 29 → 34 → 44 → 63 → 100
```

- `Ramp white down to dim`（`0x2001cb60`）为反向：

```text
100 → 63 → 44 → 34 → 29 → 25
```

- 这些值是 0–100 的亮度级别；最后通过 LP5562 的 White PWM 寄存器 0x0E 落地。
- 每个 step 还有 50 ms 的子步长（数据中为 0x32）。
- 如果上层状态机把 up 和 down 连续串起来，一个完整“吸-呼”周期约 600 ms；是否循环、如何相连由上层状态机决定。

数据定位：

- `Ramp white up from dim` step 指针表起始：`0x60107b00`；
- `Ramp white down to dim` step 指针表起始：`0x601079ec`；
- 两个对象地址：`0x2001cb78`、`0x2001cb60`；
- 公共 vtable：`0x60106538`。

描述对象布局（`undefined4 *` 视角）：

```c
struct LedPattern {
    void *vtable;        // +0x00
    uint32_t index;      // +0x04
    void *steps;         // +0x08
    const char *name;    // +0x0c
    void (*callback)();  // +0x10
    void *callback_arg;  // +0x14
};
```

## 4. 执行路径

- `pattern_player.cc` 的全局 player 由 `FUN_6007f870()` 取得。
- `FUN_6007f8e4` 把 pattern 描述对象装进播放器。
- `FUN_600dee28`（与 `0x6007f758` 是同一块逻辑）推进当前 pattern，通过 vtable：
  - `+0x00`：推进当前 pattern；
  - `+0x04`：重置 index；
  - `+0x0c`：调用完成/回调；
- `FUN_6007f878` 是 player 的 tick/回调入口，决定当前使用哪个 slot。
- `Pattern player` 把下次变更时间压入长度 0x1e 的环形时间队列。

```text
上层 LED 状态机
  → 选择 pattern（Ramp white up/down ...）
  → Pattern Player 按 50 ms 时间片推进关键帧
  → LP5562 W_PWM 0x0E 渐变
```

## 5. 注意点

- 从已追到的调用链看，这是**软件时序/关键帧**驱动，而不是把呼吸曲线写入 LP5562 内部 program engine；原厂路径中没有看到启用其内部引擎的寄存器序列。
- `ConnectedDim`（普通 pattern ID 0x13，数据 `0x60106e8c`）等稳态图案也用低亮度，不能和 `Ramp` 过渡段混淆。
- 以上为静态分析；未实机测光，亮度值是否对应实际 PWM/电流线性百分比未实测验证。

## 6. Evidence 索引

- `ev_ac57326aace53ee95242d111e885055a827848510bd44af22b61e61557464caf` — `gotham_patterns.cc` 图案对象构造
- `ev_3c6daa981737bf558a3e459af8caa17a8cbb7ab3aa49bc31849612d5c50f7c1e` — `Ramp white down to dim` 对象引用
- `ev_3c9ae92181e2d64323e8453125463448d66e28ae9bac734d1a8565e57da476e9` — `Ramp white up from dim` 对象引用
- `ev_9550088a41a0dc19a79a9caa9738e0a9f4df6d0ccf2b2ee31d537f156aaf24a6` — `pattern_player.cc` 字符串与函数定位
- `ev_a4cedbf104c67d579334235a9232776a6ee1af8fd6626325841b5cd323faca0d` — `FUN_6007f8e4` 装入 pattern 的逻辑
