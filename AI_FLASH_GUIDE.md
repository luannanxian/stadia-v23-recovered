# AI Agent 自动编译、校验与刷新 Stadia 手柄固件指南

> 本文档面向协作开发的 **AI 编程助手（Antigravity / Claude Code / Cursor / Codex 等）**，规范如何在本仓库 `stadia-v23-recovered` 中安全地完成「修改代码 → 编译生成镜像 → 刷前二进制预检 → 人机协同进模式 → 自动刷机 → 刷后验收 → 异常救砖回滚」全流程。

---

## 1. 硬性安全红线（AI 必须严格遵守）

1. **eFuse 烧写必须由用户单独、明确授权**：
   - 当手柄在 SDP 模式（`1FC9:0135`）下枚举的 Product 字符串为 **`SP Blank RT Family`**（未熔断）时，**不得自动执行 eFuse 烧写**，必须立即中止自定义固件刷写并告知用户。
   - 普通刷机流程仅允许对已处于 **`FR Blank RT Family`**（已开启 `FIELD_RETURN`）的手柄刷入未签名的自编译固件（如 `build/v24-c.bin` 或 `build/v23-rebuilt.bin`）。对 `SP` 设备仅可刷入官方原厂签名固件 `stock/bruce_pvt_a_prod_signed.bin`。
   - 如果用户明确要求把 SP 变成 FR，按其独立流程 [EFUSE_BURN.md](EFUSE_BURN.md) 操作；该操作会永久烧写 `FIELD_RETURN` eFuse，不能撤销。
2. **严格单机接入**：刷机全过程中，电脑上**只能连接 1 台** Stadia 手柄，禁止同时插入多只手柄。
3. **只允许刷写 `Application A` 分区（`0x60040000`）**：
   - 严禁擦写或覆盖 `0x60000000..0x6003FFFF`（FCB / Bootloader / 摇杆与霍尔扳机出厂校准 / NVS 分区）。
   - 使用 `stadiatool.py flash_firmware` 前，必须通过预检确认镜像的 `reset_handler` 落在 `0x60040000..0x60800000` 且 `bootable == False`。
4. **先预检、留退路，再刷机**：
   - 严禁跳过编译与刷前二进制预检直接刷机。
   - 刷机前必须确认本地存在两份救砖基线：
     - 稳定基线：`build/v23-rebuilt.bin`（SHA-256: `50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e`）
     - 原厂蓝牙基线：`stock/bruce_pvt_a_prod_signed.bin`（SHA-256: `466ddd2dbcd8d1a66e2826f25849a6e5e45d9bb7e696e3fe0d500af56a5507a3`）
5. **物理动作禁止伪造**：进入 SDP 需要实体按键组合与插拔线，AI **必须停下来明确提示用户操作**，严禁假定设备已进入恢复模式。

---

## 2. USB VID:PID 状态机参考

| VID:PID | 典型产品名 (`iProduct`) | 当前所处阶段 | AI 下一步动作 |
| :--- | :--- | :--- | :--- |
| `1FC9:0135` | `FR Blank RT Family` | **已熔断 NXP SDP 恢复模式** | 可直接加载 `flashloader` 并刷写自编译固件 |
| `1FC9:0135` | `SP Blank RT Family` | **未熔断 NXP SDP 模式** | 普通刷机立即中止；仅用户明确授权时按 `EFUSE_BURN.md` 单独烧写 eFuse |
| `15A2:0073` | `SE Blank RT Family` / `Flashloader` | **NXP Flashloader 已就绪** | 跳过加载阶段，直接执行 `flash_firmware` |
| `045E:02B2` | `Xbox` / `Microsoft Xbox ...` | **自定义 Xbox 固件运行态** | 刷后验收目标状态；若需重刷，引导用户重进 SDP |
| `18D1:9400` | `Stadia Controller rev. A` | **原厂 Stock (Bruce/Gotham) 运行态** | 若需刷自定义固件，引导用户断开并重进 SDP |
| `18D1:946B` | `Stadia Bootloader` | **原厂 Bootloader 态** | 断电长按 Stadia 键 15 秒后冷按 `…` 进 SDP |

### 跨平台一键探测命令（优先使用本仓库 `tools/flash_hid.py status`）

NXP SDP (`1FC9:0135`) 与 Flashloader (`15A2:0073`) 本质上是标准 USB HID 设备：原版 `stadiatool.py` 基于 `pyusb` 强行卸载内核驱动，在 macOS（`IOUSBHostHIDDevice` + SIP 保护）下会失败且 Windows 需要额外装 Zadig WinUSB。**本仓库内置的 `tools/flash_hid.py` 走原生 `hidapi`（macOS `IOHIDManager` / Windows `WriteFile` / Linux `hidraw`），三端均免驱、免 `sudo`、无需关 SIP**，并自动在 macOS 上结合 `ioreg` 识别 `045E:02B2`：

```sh
python3 tools/flash_hid.py status
```

- **macOS 原生辅助查看**（`045E:02B2` 走 XUSB 供应商类接口，可用 `ioreg` 确认）：`ioreg -p IOUSB -l -w 0 | grep -E "USB Product Name|idVendor|idProduct"`
- **Linux 原生辅助查看**：`lsusb | grep -iE "1fc9:0135|15a2:0073|045e:02b2|18d1:94"`
- **Windows PowerShell 辅助查看**：`Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match "VID_(1FC9|15A2|045E|18D1)" } | Format-Table Status,Class,FriendlyName,InstanceId`

---

## 3. 端到端自动刷机执行流程（Step 0 → Step 5）

### Step 0：环境与依赖核查

AI 在首次操作前依次检查以下 4 项，缺失则补齐或告知用户：

1. **工具链**：`arm-none-eabi-gcc`（或 `python3 -m ziglang`）可用。
2. **Python HID 依赖（首选免驱方案）**：`python3 -c "import hid"` 可用（若缺失：`pip3 install hidapi`）。
   - **macOS**：原生直通 `IOHIDManager`，**无需关闭 SIP、无需 `sudo`、无需额外驱动**。
   - **Windows**：`tools/flash_hid.py` 走系统原生 HID，**无需 Zadig 安装 WinUSB**。（仅当回退使用旧版 `pyusb` 版 `stadiatool.py` 时，才需用 Zadig 为 `1FC9:0135` 和 `15A2:0073` 安装 WinUSB。）
   - **Linux**：若 `hidraw` 节点报权限不足，为 `1FC9:0135` 与 `15A2:0073` 添加 `udev` 规则。
   - **USB 端口建议**：若 SDP 阶段反复握手失败，优先建议换用主板后置 **USB 2.0** 口或普通 USB 2.0 Hub（避开部分供电/协议不兼容的 Type-C 直连口）。
3. **本地基线与引导文件**：确认 `stock/` 下已具备：
   - `stock/bruce_pvt_a_prod_signed.bin`（原厂恢复基线）与 `build/v23-rebuilt.bin`（v2.3 稳定基线）
   - `stock/restricted_ivt_flashloader.bin`
   - `stock/flashloader_fcb_get_vendor_id.bin`
   - `stock/flashloader_fcb_w25q128jw.bin`
4. **（可选 Linux 回退）`stadiatool`**：仅在需要对比或 Linux-only 调试时才需额外准备 `GaryOderNichts/StadiaController`。

---

### Step 1：编译并执行刷前强制预检

AI 在仓库根目录 `stadia-v23-recovered/` 下运行编译与**刷前全项预检**（任一断言失败则**立即停止**，绝不进入刷机）：

```sh
python3 tools/build_c.py && python3 -c '
import json, struct
from pathlib import Path
import tools.build_c as b

stock = Path("stock/bruce_pvt_a_prod_signed.bin").read_bytes()
v23 = Path("build/v23-rebuilt.bin").read_bytes()
v24 = Path("build/v24-c.bin").read_bytes()
elf_path = Path("build/v24-c.elf")
manifest = json.loads(Path("patches.json").read_text())

# 1. 总长度与 stadiatool FirmwareBuildInfo 校验（必须命中 Application A）
assert len(v24) == 0x107008 == 1077256
bootable = struct.unpack(">I", v24[0:4])[0] == 0xD1002041
assert not bootable, "unexpected bootable header"
hdr, _unk, bsz = struct.unpack("<III", v24[0x400:0x40C])
ftr = struct.unpack("<I", v24[0x4FC:0x500])[0]
reset_handler = struct.unpack("<I", v24[4:8])[0]
assert hdr == 0x747315A2 and bsz == 0x100 and ftr == 0x4786CD88
assert 0x60040000 <= reset_handler <= 0x60800000, f"bad reset_handler {reset_handler:#x}"

# 2. Stock 前缀仅允许改动 patches.json 指定的 20 处位置
allowed = {
    p["offset"] + i
    for p in manifest["patches"]
    for i in range(4 if p["offset"] == 0x09F4F0 else len(bytes.fromhex(p["old"])))
}
changed = {i for i in range(len(stock)) if v24[i] != stock[i]}
assert changed <= allowed, f"unexpected bytes changed: {changed - allowed}"

# 3. 5 处指针 Hook + 2 处 Thumb-2 分支 Hook（BL / B.W）反解校验
syms = b.parse_elf_symbols(elf_path)
for off, name in b.PTR_HOOKS.items():
    assert int.from_bytes(v24[off:off+3], "little") == ((syms[name] | 1) & 0xFFFFFF)

def decode_branch(pc, raw):
    hw1, hw2 = int.from_bytes(raw[0:2], "little"), int.from_bytes(raw[2:4], "little")
    S, imm10 = (hw1 >> 10) & 1, hw1 & 0x3FF
    J1, J2, imm11 = (hw2 >> 13) & 1, (hw2 >> 11) & 1, hw2 & 0x7FF
    I1, I2 = ~(J1 ^ S) & 1, ~(J2 ^ S) & 1
    imm = (S << 24) | (I1 << 23) | (I2 << 22) | (imm10 << 12) | (imm11 << 1)
    if S: imm -= (1 << 25)
    return (hw2 & 0x4000) != 0, pc + 4 + imm

for off, (name, want_link) in b.BRANCH_HOOKS.items():
    got_link, got_even = decode_branch(0x60040000 + off, v24[off:off+4])
    assert got_link == want_link and got_even == (syms[name] & ~1)

# 4. 0x102000 8 项入口表全部为 Thumb 奇地址
table_names = [
    "bruce_direct_usb_send", "bruce_direct_usb_receive", "bruce_direct_usb_event",
    "bruce_direct_ble_send", "bruce_direct_ble_receive", "bruce_direct_ble_report_map",
    "bruce_direct_usb_init", "bruce_direct_poll_period",
]
for idx, name in enumerate(table_names):
    assert struct.unpack_from("<I", v24, 0x102000 + idx * 4)[0] == (syms[name] | 1)

# 5. 固定段一致 & 6 处空隙全为 0xFF
for off, sz in [(0x101000, 283), (0x104000, 58), (0x105000, 182), (0x106000, 265), (0x107000, 8)]:
    assert v24[off:off+sz] == v23[off:off+sz]
payload_len = len(b.parse_elf(elf_path)[".payload"][2])
for s, e in [(0x100968, 0x101000), (0x10111B, 0x102000), (0x102000 + payload_len, 0x104000),
             (0x10403A, 0x105000), (0x1050B6, 0x106000), (0x106109, 0x107000)]:
    assert all(x == 0xFF for x in v24[s:e])

print("PRE-FLASH VERIFY PASS:", elf_path, "payload=", payload_len)
'
```

---

### Step 2：人机协同进入 SDP 恢复模式

1. AI 先运行第 2 节的探测脚本：
   - 若已处于 `FLASHLOADER`（`15A2:0073`）→ 直接跳到 **Step 3 第 2 步**；
   - 若已处于 `SDP`（`1FC9:0135`）且产品名为 `FR Blank RT Family` → 进入 **Step 3 第 1 步**；
   - 若产品名为 `SP Blank RT Family` → **立刻停止并告知用户手柄未熔断**；只有用户明确要求烧写 eFuse 时，才转入 [EFUSE_BURN.md](EFUSE_BURN.md) 的独立流程；
   - 若处于其他状态或未检测到设备 → 暂停并向用户输出以下操作提示：
     > 请操作手柄进入恢复模式：
     > 1. **拔掉 USB-C 线**，长按手柄中间 **Stadia 键 15 秒**确保完全断电；
     > 2. **先按住 `…`（Options 省略号键）不松手**，再将 USB-C 线插入电脑；
     > 3. 完成后回复“已插好”。
2. 用户确认后，AI 再次运行探测脚本，确认只存在 1 台设备且为 `FR Blank RT Family`（`1FC9:0135`）。

---

### Step 3：全自动刷写（优先使用 `tools/flash_hid.py`）

推荐直接使用内置免驱工具 `tools/flash_hid.py`（自动完成加载 Flashloader、等待 `15A2:0073`、探测 MCU/Flash 颗粒、擦写 `Application A` 与重启验收）：

```sh
# 1. 先做干跑校验（不碰 USB 写操作）
python3 tools/flash_hid.py flash build/v24-c.bin --dry-run

# 2. 执行刷入（支持 SDP 1FC9:0135 或已处于 Flashloader 15A2:0073）
python3 tools/flash_hid.py flash build/v24-c.bin
```

- **内部执行顺序与护栏**：
  1. 校验镜像 `FirmwareBuildInfo` 与 `reset_handler`（`0x60040000..0x60800000`）；
  2. 若处于 `1FC9:0135`：先校验产品名必须为 `FR Blank RT Family`（否则中止），再写入 `stock/restricted_ivt_flashloader.bin` 并跳转 `0x20000400`；
  3. 轮询等待 `15A2:0073` 就绪，检测 MCU（`106XA0/A1`）与 Flash 颗粒（`Giga-16m` / `Winbond-16m`，未知颗粒在擦除前直接安全中止）；
  4. 擦除并写入 `Application A`，设置槽位并重启手柄。
- **Linux 回退命令**（可选，若使用原版 `stadiatool.py`）：
  ```sh
  python3 "$STADIATOOL_DIR/stadiatool.py" flashloader
  python3 "$STADIATOOL_DIR/stadiatool.py" flash_firmware build/v24-c.bin
  ```

---

### Step 4：刷后自动验收 + 人工快速手感测试

1. **USB 枚举自动验收**（重启后 3~10 秒内轮询）：
   - 运行第 2 节探测脚本，确认设备已枚举为 **`XBOX_CUSTOM_FW`（`045E:02B2`）**。
   - （可选检查）在 macOS/Linux/Windows 检查设备已同时出现 Xbox 控制器接口及 UAC 音频设备（插上 3.5mm 耳机后应可见扬声器/麦克风端点）。
   - 若重启后没有出现 `045E:02B2`，而是直接掉回 `1FC9:0135` 或无反应：**立即判定本次固件启动失败，直接执行 Step 5 救砖回滚**。

2. **引导用户做 30 秒实机测试清单**：
   - 有线模式下打开浏览器 Gamepad Tester 或 Windows `joy.cpl`：
     - 左右摇杆静置回中严格为 `0`；
     - 推到最左/最右/最上/最下（含极限打角）无符号反向跳变；
     - 有线触发双马达震动正常；插入 3.5mm 耳机/耳麦音频正常。
   - 拔线切蓝牙连接 Windows / iOS / Android：
     - 独立测试左强震与右弱震，确认各自独立响应且停止震动正常。

---

### Step 5：一键救砖与回滚预案

无论新固件出现卡死、HardFault 重启还是功能异常，按以下固定顺序回滚：

1. 让用户执行**硬件冷恢复**：
   > 拔掉 USB-C 线 → 长按 **Stadia 键 15 秒**强制断电 → **先按住 `…`（Options 键）不松手再插回 USB-C 线**（该冷启动组合不依赖 App 分区是否存活）。
2. AI 确认识别到 `FR Blank RT Family`（`1FC9:0135`）后，优先回刷仓库已验证的 `v2.3` 稳定基线：
   ```sh
   python3 tools/flash_hid.py flash build/v23-rebuilt.bin
   ```
   *(若需要恢复谷歌原厂官方蓝牙固件，执行 `python3 tools/flash_hid.py flash stock/bruce_pvt_a_prod_signed.bin`。)*

---

## 4. 给用户的快捷触发指令模板

以后你改完代码想让 AI 帮你自动编刷并测试时，可以直接把下面这段话发给 AI：

> 请阅读项目根目录的 `AI_FLASH_GUIDE.md` 并严格按流程执行：
> 1. 先检查环境、编译 `build/v24-c.bin` 并跑完刷前全项预检；
> 2. 检查当前 USB 上连接的 Stadia 手柄状态，如需我按组合键进 SDP 再提示我；
> 3. 确认处于 `FR Blank RT Family` 后自动刷入 `build/v24-c.bin`，并验证重新枚举为 `045E:02B2`；
> 4. 如果启动异常或测试不通过，立即带我按 Step 5 回滚到 `build/v23-rebuilt.bin`。
