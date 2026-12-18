# Stadia v2.3 固件扩展重建稿

> **Stadia v2.3 固件扩展重建稿，不是上游原稿。**
>
> 结论：从 Stock 固件出发，按 `patches.json` 严格应用 20 组 old→new 补丁、空隙填 `ff`，并拼入由 `src/v23_exact.S` 经链接脚本生成的 6 个段后，得到 **0x107008 (1,077,256) 字节**的镜像；其 SHA-256 为
> **`50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e`**，
> 与 `stadia-baselines/v2.3-final.bin` **逐字节一致**。这是可重复构建的结果，不是对目标文件的就地改写。

## 1. 交付物

| 路径 | 作用 |
|---|---|
| `src/v23_exact.S` | **精确镜像的实际编译源**：依据 v2.3 目标镜像的指令布局整理的 Thumb 汇编，含全部 11 个扩展函数、常量表、Series 报告映射、3 个 USB config 与 tail。 |
| `src/bruce_direct.c`, `src/stadia_xinput.c`, `src/stadia_xinput.h`, `src/series_report_map.h` | 可读与可演进的 C 源码（已修复 X 轴编码、BLE 震动掩码/停震、摇杆 `raw==0` 溢出及 USB LED 并发问题）。 |
| `ld/v23.ld` | 固定地址链接脚本；显式规定 8 个入口指针、各函数段的顺序、`.series_map`、三个 config、`.tail`，并断言段大小。 |
| `ld/v23_c.ld` | 纯 C 构建链接脚本；允许 `.payload` 在 8 KB (`0x60142000..0x60144000`) 内自由增长，并禁止 `.data`/`.bss`。 |
| `patches.json` | 20 组严格 old→new 补丁，共 51 字节；构建前逐字节检查 old。 |
| `tools/build_v23.py` | 自包含构建脚本：Stock 校验 → 汇编 → ELF 段校验 → 补丁 → `ff` → 拼段 → 最终大小/SHA-256 校验 →（可选）目标比较。 |
| `tools/build_c.py` | 纯 C 构建脚本：支持 `arm-none-eabi-gcc` / `ziglang`，编译 C 源码并从 ELF 符号表动态回填 5 处指针与 2 处 Thumb-2 `BL`/`B.W` 补丁。 |
| `tools/flash_hid.py` | **跨平台免驱 HID 刷机脚本**：基于 `hidapi`，原生支持 macOS / Windows / Linux 刷入与状态探测（无需卸载内核驱动或 Zadig）。 |
| `AI_FLASH_GUIDE.md` | **AI 自动刷机指南**：供 AI 助手执行的编译、刷前预检、SDP 进模式协同、`tools/flash_hid.py` 自动刷入、验收与救砖回滚规范。 |
| `EFUSE_BURN.md` | **`FIELD_RETURN` eFuse 烧写步骤**：将 SDP 下的 `SP Blank RT Family` 变成 `FR Blank RT Family`；不可逆，仅在用户明确授权后执行。 |
| `nxp-sdp-overrun/` | SDP USB HID overrun 工具；`main.py --permanent` 烧写 `FIELD_RETURN` eFuse。 |
| `build/v23-rebuilt.bin` | 本次严格重建得到的最终镜像。 |
| `build/v23-exact.elf` | 本次链接的可复查 ELF 中间产物。 |
| `build/build-manifest.json` | 编译器版本、命令、Stock/段/最终哈希、所有填充区间。 |
| `evidence/verification.json` | 机器可读的最终验证记录。 |
| `VERIFICATION.zh-CN.md` | 中文验证报告。 |

“精确镜像的源”是**汇编级重建**。此前的高层 C 稿在 Zig 0.15.2 下仍会产生不同的指令选择/寄存器/循环形态（例如清零循环被折叠为 `__aeabi_memclear` 调用，字段基址折叠等），所以不能用它逐字节再现。两套文件都保留并明确标注，避免把“行为稿”误当成“原稿”。

## 2. 一键复现

工作目录：`stadia-v23-recovered/`。必须使用带有 ziglang 0.15.2 的项目 venv Python：

```sh
cd /Users/zhenkunliu/Documents/deepseek-harness/default-workspace/stadia-v23-recovered
../stadia-multihost/src/.venv/bin/python tools/build_v23.py \
    --compare-target ../stadia-baselines/v2.3-final.bin
```

只做重建并校验固定目标哈希时，可以不写 `--compare-target`。脚本只在**写出镜像之后**才打开用于比较的目标文件；目标文件不是生成输入。核心编译命令为：

```sh
python -m ziglang cc -target thumb-freestanding-eabi -mcpu=cortex_m7 -Oz \
  -ffreestanding -nostdlib -Wl,--gc-sections -Wl,-e,bruce_direct_usb_init \
  -Wl,-T,ld/v23.ld src/v23_exact.S -o build/v23-exact.elf
```

本次输出（脚本日志）：

```text
wrote .../stadia-v23-recovered/build/v23-rebuilt.bin (1077256 bytes)
sha256 50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e
target ../stadia-baselines/v2.3-final.bin: 1077256 bytes sha256 50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e
target comparison: byte-for-byte MATCH; payload, all sections, every hole and patch verified
```

关键身份：

| 文件 | 字节数 | SHA-256 |
|---|---:|---|
| Stock `bruce_pvt_a_prod_signed.bin` | 1,050,984 (`0x100968`) | `466ddd2dbcd8d1a66e2826f25849a6e5e45d9bb7e696e3fe0d500af56a5507a3` |
| 已打补丁的 Stock 前缀（仅校验用） | 1,050,984 | `53a91cc18157070991ad2988af942423ced4bee0090d796406e7acaa921df1e7` |
| v2.3 基线（只作比较） | 1,077,256 (`0x107008`) | `50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e` |
| **重建 `build/v23-rebuilt.bin`** | **1,077,256 (`0x107008`)** | **`50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e`** |

## 3. 固定布局

文件偏移 = VMA − `0x60040000`。最终镜像由 Stock、补丁、`ff` 填充和下面 6 个编译段组成：

| ELF 段 | VMA | 文件偏移 | 大小 | 内容 SHA-256 |
|---|---|---|---:|---|
| `.series_map` | `0x60141000` | `0x00101000` | 283 | `a681e2cb8b5d9466f258e2f07f0fcc518ec438231af1b61b125c213d2c62e165` |
| `.payload` | `0x60142000` | `0x00102000` | 2059 | `57d6f701e4f9b48537fb794e300b5d1a96df7de8287e4610f47d16bb0de05126` |
| `.usb_config_0` | `0x60144000` | `0x00104000` | 58 | `e6ea17dd5d450d1579937d7f1a34501102b68bf48a3e35959d14ae27b17d86d7` |
| `.usb_config_1` | `0x60145000` | `0x00105000` | 182 | `df23b20ae0f79595e16905d70bf28af27cc1c16b85cf1647aeecf92747736439` |
| `.usb_config_2` | `0x60146000` | `0x00106000` | 265 | `62e009305f24e0e4e11277a9e89a597b712f84b0c6ba4d931c03ab4dce29fdd0` |
| `.tail` | `0x60147000` | `0x00107000` | 8 | `e7416d13eb6e700f34181669425e25e2591aa33c517b38796b391c75b6de3971` |

- Stock：文件 `0x000000`–`0x100968`，其中仅 20 组补丁范围内的 51 字节相对 Stock 改变。
- 其余未被段覆盖的位置全部为 `0xff`：

| 填充区间 | 字节数 |
|---|---:|
| `0x00100968`–`0x00101000` | 1688 |
| `0x0010111b`–`0x00102000` | 3813 |
| `0x0010280b`–`0x00104000` | 6133 |
| `0x0010403a`–`0x00105000` | 4038 |
| `0x001050b6`–`0x00106000` | 3914 |
| `0x00106109`–`0x00107000` | 3831 |

- 尾部 `0x107000`–`0x107008` 是 `.tail`：`01 00 01 00 01 00 00 00`。
- 8 个入口指针依次为 `bruce_direct_usb_send`, `bruce_direct_usb_receive`, `bruce_direct_usb_event`, `bruce_direct_ble_send`, `bruce_direct_ble_receive`, `bruce_direct_ble_report_map`, `bruce_direct_usb_init`, `bruce_direct_poll_period`，由链接器对 `.thumb_func` 符号计算并写入 Thumb 奇地址。

## 4. 20 组 Stock→v2.3 字节补丁

完整机器可读版本见 `patches.json`。每行 `old` 都在应用前逐字节匹配，任何一处不匹配脚本会中止。

| # | offset | 字节数 | old | new |
|---:|---|---:|---|---|
| 1 | `0x00061c` | 1 | `24` | `28` |
| 2 | `0x00c1d8` | 3 | `511508` | `b12314` |
| 3 | `0x00c480` | 3 | `170e0d` | `812214` |
| 4 | `0x018c0c` | 3 | `658b05` | `392314` |
| 5 | `0x021a0c` | 1 | `1f` | `09` |
| 6 | `0x021a20` | 1 | `cc` | `b6` |
| 7 | `0x021a28` | 1 | `50` | `3a` |
| 8 | `0x021a40` | 3 | `9ee511` | `006014` |
| 9 | `0x021a48` | 3 | `d2e411` | `005014` |
| 10 | `0x021a4c` | 3 | `5ae411` | `004014` |
| 11 | `0x0341c8` | 3 | `550d06` | `292114` |
| 12 | `0x036588` | 4 | `fff756ff` | `cbf086fd` |
| 13 | `0x04144c` | 3 | `c1f40d` | `212514` |
| 14 | `0x041574` | 1 | `10` | `11` |
| 15 | `0x09f4f0` | 3 | `a2f7ba` | `63f04b` |
| 16 | `0x0cb28c` | 1 | `0a` | `0e` |
| 17 | `0x0e6307` | 6 | `537461646961` | `58626f780000` |
| 18 | `0x0e639b` | 1 | `05` | `03` |
| 19 | `0x0e639d` | 1 | `03` | `01` |
| 20 | `0x0e6562` | 6 | `d11800940001` | `5e04130b0905` |

其中 5 组明确是把 Stock 的间接调用指针改为本扩展地址（偏移 `0xc1d8`, `0xc480`, `0x18c0c`, `0x341c8`, `0x4144c`）；`0xe6307` 是 ASCII `Stadia`→`Xbox\0\0`。**其余补丁的作用没有在缺少直接证据时硬猜，报告只记录字节事实。**

## 5. 证据、验证与边界

- 详见 `VERIFICATION.zh-CN.md` 和 `evidence/verification.json`。
- 验证包括：Stock/最终大小与 SHA-256；20 组 old 前置匹配；Stock 前缀恰有 51 个改变字节且位置等于 `patches.json`；6 段 VMA/大小/hash 等于 ELF 中编译产物；6 个 `ff` 区间全为 `0xff`；最终镜像与 v2.3 基线 `cmp` 零差异。
- **未声称**：这是上游 v2.3 原稿；高层 C 稿可以逐字节编译出同一镜像；未明确的补丁语义；目标来源之外的真实性。上游 master `a2f78448…` 无 v2.3 tag，`stadia-baselines/v23_readme.md` 为 0 字节；这些限制不改变本次“从已知 Stock 用可重复脚本重建出与给定 v2.3 基线逐字节一致镜像”的实测结论。
- 高层 C 行为稿最初不可逐字节还原 v2.3，现已提供独立纯 C 构建链路（`tools/build_c.py` + `ld/v23_c.ld`）用于后续功能演进；精确字节还原仍由 `v23_exact.S` + `tools/build_v23.py` 承担。
- 本交付为 Stadia v2.3 固件扩展重建稿，不是上游原稿。

## 6. 纯 C 演进构建与已修复问题

如需直接修改 C 源码并生成新镜像（支持 `arm-none-eabi-gcc` 或 `ziglang`），可使用 `tools/build_c.py`：

```sh
# 仅编译验证（无需 Stock 固件，输出段大小与动态回填的 Hook 地址）
python3 tools/build_c.py --compile-only

# 从 Stock 固件构建完整镜像（默认输出 build/v24-c.bin）
python3 tools/build_c.py --stock /path/to/bruce_pvt_a_prod_signed.bin
```

相较早期 C 行为稿，本次已在 C 源码中修复以下问题：

1. **修复有线 X 轴编码与 `raw == 0` 溢出**：`src/stadia_xinput.c` 中 `encode_axis()` 改回无符号 `raw - 128`，并在有线与蓝牙路径均对 `raw == 0` 做钳位兜底，避免 `-33026` / `-256` 回绕成满偏正值。
2. **修复蓝牙震动左右使能掩码与停震**：`src/bruce_direct.c` 中 `bruce_direct_ble_receive()` 修正 Xbox BLE Report `0x03` 使能位检查（`0x02` 对应左强震、`0x01` 对应右弱震），并增加 `data[5] == 0` 时立即停震。
3. **优化 USB XInput LED 应答**：`bruce_direct_usb_receive()` 增加端点忙标志检查并使用标准 3 字节应答包，降低与 1000 Hz 输入上报并发冲突的风险。
4. **独立 C 构建链路**：新增 `ld/v23_c.ld` 与 `tools/build_c.py`（自动解析 ELF `.symtab` 并生成 5 处指针和 2 处 Thumb-2 `BL`/`B.W` 补丁，附带独立栈清零 shim）。
5. **AI 自动刷机与 macOS 免驱工具**：新增 `tools/flash_hid.py`（基于 `hidapi` 原生支持 macOS / Windows / Linux）与 [AI_FLASH_GUIDE.md](AI_FLASH_GUIDE.md)，覆盖安全红线、VID:PID 探测、刷前校验、自动刷写及救砖回滚流程。

## 7. SP Blank → FR Blank：FIELD_RETURN eFuse 烧写

如果手柄在 SDP 模式（`1fc9:0135`）下显示 `SP Blank RT Family`，而用户明确要求烧写 eFuse，可按 [EFUSE_BURN.md](EFUSE_BURN.md) 单独执行。核心步骤是：进入 SDP → 确认只有一只 `SP Blank RT Family` 设备 → 在 `nxp-sdp-overrun/` 下安装依赖 → 运行 `.venv/bin/python main.py --permanent` → 输入大写 `REOPEN` → 成功后设备重新枚举为 `FR Blank RT Family`。

**这一步不可逆**，不属于普通刷机流程；未获用户明确授权时按 [AI_FLASH_GUIDE.md](AI_FLASH_GUIDE.md) 立即停止。成功烧写后重启仍保持 FR，不会回到 SP。

## 8. 原厂外设行为分析笔记

以下三份是对 Stock 固件（SHA-256 `466ddd2d…5507a3`）的静态分析记录，旨在为新固件实现提供地址与行为参考；它们不是厂商上游源码或原稿：

- [Stock 固件触觉/马达链路分析](docs/stock-haptics-analysis.md) — HID Report 5、HidRumbleTimer、左右通道、电池电压补偿、eFlexPWM4 SM2/SM3 A 通道及 active-LOW driver enable。
- [Stock 固件音频链路分析](docs/stock-audio-analysis.md) — WM8904、TS3A227E、SAI1、USB audio 收发与音频状态机。
- [Stock 固件 LED 呼吸/渐变链路分析](docs/stock-led-breathing-analysis.md) — LP5562、gotham_patterns、Pattern Player、Ramp white 呼吸曲线及时间参数。
