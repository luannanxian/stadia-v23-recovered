# v2.3 重建验证报告（中文）

> **Stadia v2.3 固件扩展重建稿，不是上游原稿。**

## 1. 结论

**PASS：从 Stock 固件可重复地构建出与给定 v2.3 基线逐字节相同的 1,077,256 字节镜像。**

- 构建产物：`build/v23-rebuilt.bin`
- 大小：`0x107008` = 1,077,256 字节
- 已计算 SHA-256：`50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e`
- 与 `stadia-baselines/v2.3-final.bin` 逐字节比较：**完全相同（零差异）**
- 与期望 SHA-256 比较：**完全相同**

这一结论只描述构建产物与给定基线的字节一致性；它不把本稿的源文件说成上游原稿，也不为尚无直接证据的补丁语义背书。

## 2. 硬性判据

| 检查 | 期望 | 实测 | 结果 |
|---|---|---|---|
| Stock 大小 | `0x100968` (1,050,984) | 1,050,984 | PASS |
| Stock SHA-256 | `466ddd2dbcd8d1a66e2826f25849a6e5e45d9bb7e696e3fe0d500af56a5507a3` | 相同 | PASS |
| 补丁组数 | 20 | 20 | PASS |
| 补丁改变字节数 | 51 | 51 | PASS |
| 应用前 old 字节全匹配 | 逐组匹配 | 逐组匹配 | PASS |
| Stock 前缀改变位置 | 等于补丁清单 | 恰好 51 个且位置一致 | PASS |
| 编译段数 | 6 | 6 | PASS |
| `.payload` 大小 | `0x80b` (2059) | 2059 | PASS |
| 6 个 `ff` 填充区 | 全 `0xff` | 全 `0xff` | PASS |
| `.tail` | `0100010001000000` | 相同 | PASS |
| 最终大小 | `0x107008` | 1,077,256 | PASS |
| 最终 SHA-256 | `50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e` | 相同 | PASS |
| 与目标逐字节比较 | 完全相同 | 零差异 | PASS |

验证数据存放在 `evidence/verification.json`，构建过程数据在 `build/build-manifest.json`。

## 3. 实际构建流水线

`tools/build_v23.py` 按以下顺序执行，任一步失败即中止：

1. 读取 `patches.json`，检查 Stock 大小与 SHA-256。
2. 调用 Zig 0.15.2/LLVM 编译 `src/v23_exact.S`，使用 `ld/v23.ld` 链接出临时 ELF（固定 VMA 布局）。
3. 用 Python 解析 ELF32 section header，确认只剩且恰有 6 个已分配非空段，并且每个段的 VMA、大小、内容符合预期。
4. 在 Stock 前缀中逐组验证 old 字节，随后写入 new；总改变 51 字节。
5. 将镜像扩展至 1,077,256 字节并以 `0xff` 填充。
6. 在每个段的固定文件偏移写入独立编译得到的段内容，且写入前确认目标位置仍是 `0xff`。
7. 检查 6 个填充区全为 `0xff`，计算最终大小、SHA-256，并断言等于固定目标值。
8. 只有在输出文件已经写完并验证之后，才在显式提供 `--compare-target` 时读取 v2.3 基线作为**比较输入**。

核心编译命令（由脚本以 `sys.executable` 执行）：

```sh
python -m ziglang cc -target thumb-freestanding-eabi -mcpu=cortex_m7 -Oz \
  -ffreestanding -nostdlib -Wl,--gc-sections -Wl,-e,bruce_direct_usb_init \
  -Wl,-T,ld/v23.ld src/v23_exact.S -o build/v23-exact.elf
```

本次使用的 `python -m ziglang version`：`0.15.2`。

## 4. 编译段的实测身份

| ELF 段 | VMA | 文件偏移 | 大小 | 内容 SHA-256 |
|---|---|---|---:|---|
| `.series_map` | `0x60141000` | `0x101000` | 283 | `a681e2cb8b5d9466f258e2f07f0fcc518ec438231af1b61b125c213d2c62e165` |
| `.payload` | `0x60142000` | `0x102000` | 2059 | `57d6f701e4f9b48537fb794e300b5d1a96df7de8287e4610f47d16bb0de05126` |
| `.usb_config_0` | `0x60144000` | `0x104000` | 58 | `e6ea17dd5d450d1579937d7f1a34501102b68bf48a3e35959d14ae27b17d86d7` |
| `.usb_config_1` | `0x60145000` | `0x105000` | 182 | `df23b20ae0f79595e16905d70bf28af27cc1c16b85cf1647aeecf92747736439` |
| `.usb_config_2` | `0x60146000` | `0x106000` | 265 | `62e009305f24e0e4e11277a9e89a597b712f84b0c6ba4d931c03ab4dce29fdd0` |
| `.tail` | `0x60147000` | `0x107000` | 8 | `e7416d13eb6e700f34181669425e25e2591aa33c517b38796b391c75b6de3971` |

`.payload` 的 8 个入口指针、函数顺序和 Thumb 奇地址由 `.thumb_func` 符号与链接脚本共同产生，并由最终逐字节比较覆盖。

以下六个空隙全为 `ff`：`0x100968–0x101000`、`0x10111b–0x102000`、`0x10280b–0x104000`、`0x10403a–0x105000`、`0x1050b6–0x106000`、`0x106109–0x107000`。

## 5. 可复现命令与日志

```sh
cd /Users/zhenkunliu/Documents/deepseek-harness/default-workspace/stadia-v23-recovered
../stadia-multihost/src/.venv/bin/python tools/build_v23.py \
  --compare-target ../stadia-baselines/v2.3-final.bin
```

脚本输出（`evidence/build-log.txt` 有原文）包含：

```text
wrote /Users/zhenkunliu/Documents/deepseek-harness/default-workspace/stadia-v23-recovered/build/v23-rebuilt.bin (1077256 bytes)
sha256 50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e
target ../stadia-baselines/v2.3-final.bin: 1077256 bytes sha256 50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e
target comparison: byte-for-byte MATCH; payload, all sections, every hole and patch verified
```

## 6. 证据等级与未声称事项

- **直接证据**：Stock 与目标的长度/SHA-256；脚本对 20 组 old 的前置匹配；最终结果与给定目标逐字节相同；ELF 段布局与哈希；纯 `ff` 洞；可重复构建。
- **依据 v2.3 目标镜像的指令布局整理的源**：`src/v23_exact.S`。它包含 11 个扩展函数和全部常量/描述符；对应当前 0x80b 的 `.payload` 和其余 5 个段。它是本项目的汇编级重建稿子，**不是上游原稿**，也不是把所有业务含义都还原成 C 语言的上游代码。
- **可读 C 行为稿**：`src/bruce_direct.c`、`src/stadia_xinput.c`。它们按 v2.3 程序行为修订，并已分别通过 `-Wall -Wextra -Werror -c`；但 Zig 0.15.2 的指令选择（函数入口/槽位、清零循环、字段基址、栈布局等）与 v2.3 不同，因此 **C 稿不用于最终精确构建，也不声称逐字节等价**。
- **未推断的补丁语义**：除 `patches.json` 中明确标出的 5 个指针改写和 `0xe6307` 的 ASCII 改写外，其余补丁只记录 old→new 事实，不为它们编造功能含义。
- **上游核查限制**：原先核对过上游 master `a2f78448eebe2e9d77f4689beacbd38fdfa1fba6` 没有 v2.3 tag；`stadia-baselines/v23_readme.md` 为空。因此无法把这份稿子称为上游 v2.3 原稿。

## 7. 最终判定

**从 Stock 出发的公开可重复构建链已成功生成大小 `0x107008`、SHA-256 完全匹配的镜像。逐字节匹配检查通过。**

本交付为 Stadia v2.3 固件扩展重建稿，不是上游原稿。
