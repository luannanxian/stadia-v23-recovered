# SP Blank RT Family → FR Blank RT Family：FIELD_RETURN eFuse 烧写

> **不可逆：eFuse 一旦烧写不能恢复，也不能通过重新刷写固件撤销。**
> 本流程只能在用户明确要求后执行；它不是普通刷机的步骤，更不是可选的“试试看”项。
> 烧写期间不要拔线、断电或让电脑休眠。

## 1. 它在做什么

- `SP Blank RT Family`：i.MX RT1060 BootROM 的 NXP SDP 模式，`1fc9:0135`，尚未烧写 `FIELD_RETURN`。
- `FR Blank RT Family`：同一个 SDP 模式下，BootROM 读到已经烧写的 `FIELD_RETURN` eFuse（OCOTP eFuse 0 的 bit 31）。
- 从 SP 变成 FR，是 [nxp-sdp-overrun](nxp-sdp-overrun/README.md) 通过 NXP SDP 的 USB HID overrun 在 BootROM 内执行一小段代码，再用 `main.py --permanent` 烧写该 eFuse 并复位的结果。
- 成功后字段值持久保存在硬件中：重启、重新插线、再次进入 SDP，产品名仍是 `FR Blank RT Family`，不会回到 SP。
- FR 状态允许启动未签名镜像。“只给这一次启动临时绕过 HAB”是不带 `--permanent` 的 ROMC 路径，不烧 eFuse，复位后仍会回到 SP。

## 2. 前置条件

- 只连接 **一只** 目标手柄，避免误选设备。
- 仅适用于 **PVT 量产机**；序列号不要以 `91`–`94` 开头。
- 进入 SDP 模式（设备会保持到断电）：
  1. 拔掉 USB-C 线，长按 Stadia 键 15 秒确保完全断电；
  2. **先按住 `…`（Options 省略号键）不松手**，再插入 USB-C 线；
  3. 松开 `…`，随后同时按一下 `…`、助理键、`A`、`Y`。
- 确认当前状态是 SP 且只有一台 NXP 设备。先按第 3 节装好 venv，然后在项目根目录下执行：

  ```sh
  nxp-sdp-overrun/.venv/bin/python tools/flash_hid.py status
  ```

  应看到（末尾空格可忽略）：

  ```text
  [SDP] 1fc9:0135 product='SP Blank RT Family ' serial='' via=hidapi
  ```

  没有 `hidapi` 时，macOS 可用原生 `ioreg` 确认：

  ```sh
  ioreg -p IOUSB -l -w0 | grep -i -E 'SP Blank|idVendor|idProduct'
  ```

## 3. 安装 `nxp-sdp-overrun` 依赖

在仓库根目录执行：

```sh
cd nxp-sdp-overrun
python3 -m venv .venv
.venv/bin/pip install hidapi keystone-engine
```

**macOS arm64（实际在 1.49 上使用的组合）**：PyPI 的 `keystone-engine` wheel 在 Python 3.13 下可能缺少 `libkeystone.dylib` 且需要 `distutils`；此时补装 setuptools 和 Homebrew keystone：

```sh
/opt/homebrew/bin/python3.13 -m venv .venv
.venv/bin/pip install hidapi keystone-engine setuptools
PATH=/opt/homebrew/bin:$PATH brew install keystone
.venv/bin/python -c 'import hid, keystone; print("deps ok")'
```

Linux 上 `sudo` 可能会清掉 Python 环境变量；需要 root 时直接调用虚拟环境解释器：`sudo .venv/bin/python main.py --permanent`。

## 4. 烧写 `FIELD_RETURN` eFuse

确认上一节的状态探测仍显示 SP，并且没有第二个手柄，然后执行：

```sh
cd nxp-sdp-overrun
.venv/bin/python main.py --permanent
```

脚本会显示不可逆警告，必须输入区分大小写的：

```text
REOPEN
```

成功的关键输出：

```text
Writing payload...
Exploit written. "FR Blank RT Family" USB product string means success.
```

脚本会设置 OCOTP 写解锁和地址 0、写入 `FIELD_RETURN` 位、等待完成，然后通过 BootROM 复位回 SDP。

## 5. 验证烧写结果

复位后仍在 SDP 模式，**不要断电，直接验证**：

```sh
cd ..
nxp-sdp-overrun/.venv/bin/python tools/flash_hid.py status
```

应看到：

```text
[SDP] 1fc9:0135 product='FR Blank RT Family ' serial='' via=hidapi
```

macOS 还可以用 `ioreg` 交叉确认：

```sh
ioreg -p IOUSB -l -w0 | grep -i -E 'FR Blank|SP Blank|idVendor|idProduct'
```

`idVendor=8137`（0x1fc9）、`idProduct=309`（0x0135），且 `USB Product Name` / `kUSBProductString` 已变成 `FR Blank RT Family`，即为成功。

## 6. 烧写后

- 验证为 FR 后，**在同一会话**按 [AI_FLASH_GUIDE.md](AI_FLASH_GUIDE.md) 的 Step 3 继续刷入目标固件；eFuse 烧写步骤本身不刷写 Application A。
- 成功烧写后即使断电重启也不会变回 SP；普通启动时请以实际枚举的固件设备（例如 `045e:02b2`）为准。
- 如果复位后还是 `SP Blank RT Family`，说明没有烧成功。先确认仍是 `1fc9:0135` 的单只 SDP 设备、检查 `hidapi` 的写入结果，不要把它当成功。
- eFuse 烧写不可逆；原厂签名固件仍可正常刷入和启动，但不能把 FIELD_RETURN 重新写回 0。

## 7. 实际验证记录

2026-12-17 已在 `192.168.1.49`（`Hello-Tony.local`，macOS arm64）的实际手柄上执行过本流程：

- 烧写前：`1fc9:0135`，`SP Blank RT Family`
- 执行：`nxp-sdp-overrun/.venv/bin/python main.py --permanent`，输入 `REOPEN`
- 结果：`Exploit written. "FR Blank RT Family" USB product string means success.`
- 复位后：`ioreg` 与 `tools/flash_hid.py status` 均显示 `FR Blank RT Family`
- 未继续刷写其它固件
