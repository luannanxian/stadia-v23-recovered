#!/usr/bin/env python3
"""Cross-platform driver-free USB HID flasher for the Stadia Controller.

Uses hidapi (IOHIDManager on macOS, native HID WriteFile on Windows without
Zadig, hidraw on Linux) to run NXP SDP (1FC9:0135) and NXP Flashloader
(15A2:0073) without detaching kernel drivers.

Hard safety guardrails:
  * Only Application A (0x60040000) images with valid FirmwareBuildInfo are accepted.
  * Unfused controllers ("SP Blank RT Family") are blocked from custom firmware.
  * No eFuse programming commands are implemented.
"""
from __future__ import annotations

import argparse
import hashlib
import re
import struct
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path

try:
    import hid  # type: ignore
except ImportError:
    hid = None  # Allows unit-testing pure parsing/framing helpers without hidapi installed.

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_DATA_DIR = ROOT / "stock"
STOCK_SHA256 = "466ddd2dbcd8d1a66e2826f25849a6e5e45d9bb7e696e3fe0d500af56a5507a3"

TARGETS: dict[tuple[int, int], str] = {
    (0x1FC9, 0x0135): "SDP",
    (0x15A2, 0x0073): "FLASHLOADER",
    (0x045E, 0x02B2): "XBOX_CUSTOM_FW",
    (0x18D1, 0x9400): "STADIA_OEM",
    (0x18D1, 0x946B): "STADIA_BOOTLOADER",
}

MCU_TYPES: dict[int, str] = {
    0x6C0000: "106XA0",
    0x6C0001: "106XA1",
}

FLASH_TYPES: dict[int, str] = {
    0x17C8: "Giga-16m",
    0x17EF: "Winbond-16m",
}

# Fallback report sizes (including 1-byte leading Report ID) if OS does not expose descriptor.
DEFAULT_SDP_OUT_SIZES = {1: 17, 2: 1025}
DEFAULT_SDP_IN_MAX = 65
DEFAULT_FL_OUT_SIZES = {1: 36, 2: 516}
DEFAULT_FL_IN_MAX = 1024


class FlashToolError(Exception):
    """Base exception for flashing and validation errors."""


class SafetyError(FlashToolError):
    """Raised when a safety guardrail blocks an unsafe operation."""


class HIDTimeoutError(FlashToolError):
    """Raised when a HID report read times out."""


@dataclass(frozen=True)
class DetectedDevice:
    state: str
    vid: int
    pid: int
    product: str
    serial: str
    path: bytes | None
    source: str


@dataclass(frozen=True)
class FirmwareInfo:
    path: Path
    data: bytes
    sha256: str
    bootable: bool
    reset_handler: int
    partition_name: str
    partition_offset: int
    slot: int
    is_official_stock: bool


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def parse_firmware(path: Path) -> FirmwareInfo:
    if not path.is_file():
        raise FlashToolError(f"Firmware file not found: {path}")
    data = path.read_bytes()
    if len(data) < 0x1500:
        raise FlashToolError(f"Firmware file too small ({len(data)} bytes): {path}")

    bootable = struct.unpack(">I", data[0:4])[0] == 0xD1002041
    if bootable:
        raise SafetyError(
            "Refusing bootable/bootloader image (0xd1002041 header); only Application A images are allowed"
        )

    build_info_offset = 0x400
    hdr, _unk0, bsz = struct.unpack("<III", data[build_info_offset:build_info_offset + 12])
    ftr = struct.unpack("<I", data[build_info_offset + 0xFC:build_info_offset + 0x100])[0]
    if hdr != 0x747315A2:
        raise FlashToolError(f"Invalid FirmwareBuildInfo header: 0x{hdr:08x} != 0x747315a2")
    if ftr != 0x4786CD88:
        raise FlashToolError(f"Invalid FirmwareBuildInfo footer: 0x{ftr:08x} != 0x4786cd88")
    if bsz != 0x100:
        raise FlashToolError(f"Unexpected FirmwareBuildInfo size: 0x{bsz:x} != 0x100")

    reset_handler = struct.unpack("<I", data[4:8])[0]
    if not (0x60040000 <= reset_handler <= 0x60800000):
        raise SafetyError(
            f"Reset handler 0x{reset_handler:08x} is outside Application A (0x60040000..0x60800000); refusing"
        )

    sha = digest(data)
    return FirmwareInfo(
        path=path,
        data=data,
        sha256=sha,
        bootable=False,
        reset_handler=reset_handler,
        partition_name="Application A",
        partition_offset=0x60040000,
        slot=1,
        is_official_stock=(sha == STOCK_SHA256),
    )


def enforce_sdp_guardrail(product_string: str, fw: FirmwareInfo) -> None:
    """Block custom firmware on unfused SP Blank RT Family devices."""
    if fw.is_official_stock:
        return
    if "fr blank" not in (product_string or "").lower():
        raise SafetyError(
            f"Safety block: SDP product is {product_string!r} (not 'FR Blank RT Family'). "
            "Unfused SP controllers must NOT be flashed with custom firmware; "
            "only official Stock bruce_pvt_a_prod_signed.bin is permitted."
        )


def parse_hid_report_sizes(desc: bytes) -> tuple[dict[int, int], dict[int, int]]:
    """Parse HID Report Descriptor into (in_sizes, out_sizes) keyed by Report ID.

    Each returned size includes 1 byte for the leading Report ID when Report ID != 0.
    """
    in_bits: dict[int, int] = {}
    out_bits: dict[int, int] = {}
    report_id = 0
    report_size = 0
    report_count = 0
    stack: list[tuple[int, int, int]] = []

    i = 0
    n = len(desc)
    while i < n:
        prefix = desc[i]
        i += 1
        if prefix == 0xFE:  # Long item
            if i >= n:
                break
            data_len = desc[i]
            i += 2 + data_len
            continue

        b_size = prefix & 0x03
        data_len = 4 if b_size == 3 else b_size
        if i + data_len > n:
            break
        val = int.from_bytes(desc[i:i + data_len], "little") if data_len else 0
        i += data_len

        tag_type = prefix & 0xFC
        if tag_type == 0x84:  # Report ID
            report_id = val
        elif tag_type == 0x74:  # Report Size
            report_size = val
        elif tag_type == 0x94:  # Report Count
            report_count = val
        elif tag_type == 0xA4:  # Push
            stack.append((report_id, report_size, report_count))
        elif tag_type == 0xB4 and stack:  # Pop
            report_id, report_size, report_count = stack.pop()
        elif tag_type == 0x80:  # Input
            in_bits[report_id] = in_bits.get(report_id, 0) + report_size * report_count
        elif tag_type == 0x90:  # Output
            out_bits[report_id] = out_bits.get(report_id, 0) + report_size * report_count

    in_sizes = {rid: (bits + 7) // 8 + (1 if rid else 0) for rid, bits in in_bits.items()}
    out_sizes = {rid: (bits + 7) // 8 + (1 if rid else 0) for rid, bits in out_bits.items()}
    return in_sizes, out_sizes


def _detect_macos_ioreg() -> list[DetectedDevice]:
    if sys.platform != "darwin":
        return []
    try:
        out = subprocess.check_output(
            ["ioreg", "-p", "IOUSB", "-l", "-w", "0"],
            text=True, stderr=subprocess.DEVNULL,
        )
    except Exception:
        return []

    devices: list[DetectedDevice] = []
    blocks = out.split("+-o ")
    for block in blocks[1:]:
        vid_m = re.search(r'"idVendor"\s*=\s*(\d+)', block)
        pid_m = re.search(r'"idProduct"\s*=\s*(\d+)', block)
        if not vid_m or not pid_m:
            continue
        vid, pid = int(vid_m.group(1)), int(pid_m.group(1))
        if (vid, pid) not in TARGETS:
            continue
        prod_m = re.search(r'"USB Product Name"\s*=\s*"([^"]*)"', block)
        ser_m = re.search(r'"USB Serial Number"\s*=\s*"([^"]*)"', block)
        devices.append(DetectedDevice(
            state=TARGETS[(vid, pid)],
            vid=vid,
            pid=pid,
            product=prod_m.group(1) if prod_m else "",
            serial=ser_m.group(1) if ser_m else "",
            path=None,
            source="ioreg",
        ))
    return devices


def detect_devices() -> list[DetectedDevice]:
    if hid is None:
        raise FlashToolError("Python package 'hidapi' is not installed (run: pip3 install hidapi)")

    by_key: dict[tuple[int, int, str], DetectedDevice] = {}
    for info in hid.enumerate():
        vid = info.get("vendor_id", 0)
        pid = info.get("product_id", 0)
        if (vid, pid) not in TARGETS:
            continue
        serial = info.get("serial_number") or ""
        path = info.get("path")
        key = (vid, pid, serial or str(path))
        if key not in by_key:
            by_key[key] = DetectedDevice(
                state=TARGETS[(vid, pid)],
                vid=vid,
                pid=pid,
                product=info.get("product_string") or "",
                serial=serial,
                path=path,
                source="hidapi",
            )

    # Supplement with ioreg on macOS to catch non-HID interfaces like 045E:02B2 (XUSB).
    for dev in _detect_macos_ioreg():
        if not any(d.vid == dev.vid and d.pid == dev.pid and (not dev.serial or d.serial == dev.serial) for d in by_key.values()):
            key = (dev.vid, dev.pid, dev.serial or f"ioreg:{len(by_key)}")
            by_key[key] = dev

    return list(by_key.values())


class HIDTransport:
    """Thin wrapper over hid.device with report-length padding."""

    def __init__(self, target: DetectedDevice, default_out: dict[int, int], default_in_max: int):
        if hid is None:
            raise FlashToolError("hidapi is not installed")
        self.dev = hid.device()
        if target.path is not None:
            self.dev.open_path(target.path)
        else:
            self.dev.open(target.vid, target.pid)

        self.product = target.product or self._safe_str(self.dev.get_product_string)
        self.in_sizes: dict[int, int] = {}
        self.out_sizes = dict(default_out)
        self.in_max = default_in_max

        try:
            raw_desc = bytes(self.dev.get_report_descriptor())
            if raw_desc:
                in_s, out_s = parse_hid_report_sizes(raw_desc)
                if out_s:
                    self.out_sizes.update(out_s)
                if in_s:
                    self.in_sizes = in_s
                    self.in_max = max(in_s.values())
        except Exception:
            pass

    @staticmethod
    def _safe_str(fn) -> str:
        try:
            return fn() or ""
        except Exception:
            return ""

    def close(self) -> None:
        try:
            self.dev.close()
        except Exception:
            pass

    def write_report(self, report: bytes) -> int:
        rid = report[0]
        target_len = self.out_sizes.get(rid)
        if target_len is not None:
            if len(report) > target_len:
                raise FlashToolError(
                    f"Report ID {rid} payload ({len(report)}B) exceeds descriptor size ({target_len}B)"
                )
            if len(report) < target_len:
                report = report + b"\x00" * (target_len - len(report))
        written = self.dev.write(report)
        if written < 0:
            raise FlashToolError(f"HID write failed: {self.dev.error()}")
        return written

    def read_report(self, timeout_s: float = 1.0) -> bytes:
        deadline = time.monotonic() + timeout_s
        while True:
            rem_ms = max(1, int((deadline - time.monotonic()) * 1000))
            data = self.dev.read(self.in_max, min(rem_ms, 250))
            if data:
                return bytes(data)
            if time.monotonic() >= deadline:
                raise HIDTimeoutError("HID read timed out")


class SDPClient:
    COMMAND_WRITE_FILE = 0x0404
    COMMAND_JUMP_ADDRESS = 0x0B0B

    def __init__(self, transport: HIDTransport):
        self.hid = transport

    def send_command(self, cmd_type: int, address: int, fmt: int, data_count: int, data: int) -> None:
        report = struct.pack(">BHIBIIB", 1, cmd_type, address, fmt, data_count, data_count, data)
        self.hid.write_report(report)

    def write_file(self, address: int, data: bytes) -> int:
        self.send_command(self.COMMAND_WRITE_FILE, address, 0, len(data), 0)
        chunk_max = max(1, self.hid.out_sizes.get(2, 1025) - 1)
        sent = 0
        while sent < len(data):
            chunk = data[sent:sent + chunk_max]
            self.hid.write_report(b"\x02" + chunk)
            sent += len(chunk)

        while True:
            report = self.hid.read_report(2.0)
            if report[0] == 0x03:  # HAB status
                continue
            if report[0] == 0x04:  # Result
                return struct.unpack(">I", report[1:5])[0]

    def jump_address(self, address: int) -> None:
        self.send_command(self.COMMAND_JUMP_ADDRESS, address, 0, 0, 0)


class FlashloaderClient:
    Command_FlashEraseRegion = 0x02
    Command_ReadMemory = 0x03
    Command_WriteMemory = 0x04
    Command_FillMemory = 0x05
    Command_Reset = 0x0B
    Command_ConfigureMemory = 0x11

    Response_Generic = 0xA0
    Response_ReadMemory = 0xA3

    def __init__(self, transport: HIDTransport):
        self.hid = transport

    def send_frame(self, report_id: int, payload: bytes) -> None:
        frame = struct.pack("<BBH", report_id, 0, len(payload)) + payload
        self.hid.write_report(frame)

    def receive_frame(self, timeout_s: float = 2.0) -> tuple[int, bytes]:
        report = self.hid.read_report(timeout_s)
        _unk0, size = struct.unpack("<BH", report[1:4])
        return report[0], report[4:4 + size]

    def _handle_response(self, resp: bytes) -> bool:
        tag, flags, _reserved, num_params = struct.unpack("<BBBB", resp[0:4])
        params = [struct.unpack("<I", resp[4 + i * 4:8 + i * 4])[0] for i in range(num_params)]
        if tag == self.Response_Generic and params[0] != 0:
            raise FlashToolError(f"Flashloader command 0x{params[1]:02x} failed: status 0x{params[0]:x}")
        if tag == self.Response_ReadMemory and params[0] != 0:
            raise FlashToolError(f"ReadMemory failed: status 0x{params[0]:x}")
        return bool(flags & 1)

    def receive_response(self, timeout_s: float = 5.0) -> bytes:
        data = b""
        while True:
            rid, payload = self.receive_frame(timeout_s)
            if rid == 0x03:
                if not self._handle_response(payload):
                    return data
            elif rid == 0x04:
                data += payload

    def send_command(self, tag: int, flags: int, params: list[int]) -> None:
        cmd = struct.pack("<BBBB", tag, flags, 0, len(params))
        for p in params:
            cmd += struct.pack("<I", p)
        self.send_frame(1, cmd)

    def read_memory(self, address: int, size: int) -> bytes:
        self.send_command(self.Command_ReadMemory, 0, [address, size, 0])
        return self.receive_response()

    def write_memory(self, address: int, data: bytes, progress_cb=None) -> None:
        self.send_command(self.Command_WriteMemory, 1, [address, len(data), 0])
        self.receive_response()
        max_chunk = min(512, max(64, self.hid.out_sizes.get(2, 516) - 4))
        sent = 0
        next_pct = 10
        while sent < len(data):
            chunk = data[sent:sent + max_chunk]
            self.send_frame(2, chunk)
            sent += len(chunk)
            if progress_cb and len(data) > 0:
                pct = (sent * 100) // len(data)
                if pct >= next_pct:
                    progress_cb(pct)
                    next_pct = (pct // 10 + 1) * 10
        self.receive_response(timeout_s=5.0)

    def fill_memory(self, address: int, size: int, pattern: int) -> None:
        self.send_command(self.Command_FillMemory, 0, [address, size, pattern])
        self.receive_response()

    def flash_erase_region(self, address: int, size: int) -> None:
        while size > 0:
            step = 0x4000 if size > 0x4000 else size
            self.send_command(self.Command_FlashEraseRegion, 0, [address, step, 0])
            self.receive_response(timeout_s=5.0)
            address += step
            size -= step

    def configure_memory(self, mem_type: int, address: int) -> None:
        self.send_command(self.Command_ConfigureMemory, 0, [mem_type, address])
        self.receive_response()

    def reset(self) -> None:
        self.send_command(self.Command_Reset, 0, [])
        try:
            self.receive_response(timeout_s=1.5)
        except HIDTimeoutError:
            pass

    def read32(self, address: int) -> int:
        data = self.read_memory(address, 4)
        if len(data) != 4:
            raise FlashToolError(f"Short read32 at 0x{address:08x}: {len(data)} bytes")
        return struct.unpack("<I", data)[0]

    def set32(self, address: int, value: int) -> None:
        self.fill_memory(address, 4, value)


def _write_flash_reg(fl: FlashloaderClient, reg: int, val: int, mask: bool = False) -> None:
    if mask:
        cur = fl.read32(0x402A8000 + reg)
        val = cur | val
        if val == cur:
            return
    fl.set32(0x402A8000 + reg, val)


def _flash_read32(fl: FlashloaderClient, offset: int, size: int) -> int:
    _write_flash_reg(fl, 0x80, 0x80000000, True)
    _write_flash_reg(fl, 0x14, 0x1E, True)
    _write_flash_reg(fl, 0xA0, offset)
    _write_flash_reg(fl, 0xB8, 1)
    _write_flash_reg(fl, 0xBC, 1)
    _write_flash_reg(fl, 0xA4, size & 0xFFFF)
    _write_flash_reg(fl, 0xB0, 1)
    return fl.read32(0x402A8100)


def wait_for_state(wanted: set[str], timeout_s: float, require_hid: bool = False) -> DetectedDevice:
    deadline = time.monotonic() + timeout_s
    while time.monotonic() < deadline:
        devs = detect_devices()
        if len(devs) > 1:
            raise SafetyError(f"Multiple controllers detected ({len(devs)}); keep only ONE plugged in")
        if devs and devs[0].state in wanted and (not require_hid or devs[0].path is not None):
            return devs[0]
        time.sleep(0.25)
    raise HIDTimeoutError(f"Timed out waiting for device state {sorted(wanted)}")


def check_helper_files(data_dir: Path) -> dict[str, Path]:
    needed = [
        "restricted_ivt_flashloader.bin",
        "flashloader_fcb_get_vendor_id.bin",
        "flashloader_fcb_w25q128jw.bin",
    ]
    paths: dict[str, Path] = {}
    for name in needed:
        p = data_dir / name
        if not p.is_file() or p.stat().st_size == 0:
            raise FlashToolError(f"Missing required flashloader helper file: {p}")
        paths[name] = p
    return paths


def cmd_status(_args: argparse.Namespace) -> int:
    devs = detect_devices()
    if not devs:
        print("No Stadia / NXP / Xbox target controller detected.")
        return 0
    for d in devs:
        print(f"[{d.state}] {d.vid:04x}:{d.pid:04x} product={d.product!r} serial={d.serial!r} via={d.source}")
    if len(devs) > 1:
        print("WARNING: Multiple target controllers connected; unplug extras before flashing.", file=sys.stderr)
        return 2
    return 0


def cmd_flash(args: argparse.Namespace) -> int:
    fw = parse_firmware(args.firmware.resolve())
    helpers = check_helper_files(args.data_dir.resolve())
    kind = "OFFICIAL STOCK" if fw.is_official_stock else "CUSTOM / UNSIGNED"
    print(f"Firmware: {fw.path} ({len(fw.data)} bytes, {kind})")
    print(f"  SHA-256      : {fw.sha256}")
    print(f"  Partition    : {fw.partition_name} @ 0x{fw.partition_offset:08x} (slot {fw.slot})")
    print(f"  ResetHandler : 0x{fw.reset_handler:08x}")

    if args.dry_run:
        if hid is not None:
            devs = detect_devices()
            print(f"Connected targets: {[(d.state, f'{d.vid:04x}:{d.pid:04x}', d.product) for d in devs]}")
        print("Dry-run checks PASSED.")
        return 0

    devs = detect_devices()
    if len(devs) > 1:
        raise SafetyError("Multiple controllers connected; keep only ONE plugged in.")
    if not devs:
        raise FlashToolError(
            "No controller detected. Unplug USB-C, hold Stadia button 15s, then hold '...' while plugging USB-C."
        )

    dev = devs[0]
    if dev.state == "SDP":
        enforce_sdp_guardrail(dev.product, fw)
        print(f"SDP ready ({dev.product}); loading restricted_ivt_flashloader.bin...")
        sdp_tr = HIDTransport(dev, DEFAULT_SDP_OUT_SIZES, DEFAULT_SDP_IN_MAX)
        try:
            enforce_sdp_guardrail(sdp_tr.product, fw)
            sdp = SDPClient(sdp_tr)
            res = sdp.write_file(0x20000000, helpers["restricted_ivt_flashloader.bin"].read_bytes())
            print(f"  SDP write_file status: 0x{res:08x}")
            sdp.jump_address(0x20000400)
        finally:
            sdp_tr.close()
        dev = wait_for_state({"FLASHLOADER"}, args.timeout, require_hid=True)
    elif dev.state == "FLASHLOADER":
        if not fw.is_official_stock:
            print(
                "Note: Device already in FLASHLOADER (15A2:0073); "
                "ensure this controller was previously fused (FR Blank RT Family)."
            )
    else:
        raise FlashToolError(
            f"Controller is in {dev.state} ({dev.vid:04x}:{dev.pid:04x}); "
            "please re-enter SDP mode (hold Stadia 15s, then hold '...' while plugging USB-C)."
        )

    print("Flashloader ready (15A2:0073); probing MCU & SPI flash...")
    fl_tr = HIDTransport(dev, DEFAULT_FL_OUT_SIZES, DEFAULT_FL_IN_MAX)
    try:
        fl = FlashloaderClient(fl_tr)
        mcu_id = fl.read32(0x400D8260)
        if mcu_id not in MCU_TYPES:
            raise FlashToolError(f"Unknown MCU type 0x{mcu_id:08x}")
        print(f"  MCU   : 0x{mcu_id:06x} ({MCU_TYPES[mcu_id]})")

        fl.write_memory(0x2000, helpers["flashloader_fcb_get_vendor_id.bin"].read_bytes())
        fl.configure_memory(9, 0x2000)
        flash_id = _flash_read32(fl, 0, 2)
        if flash_id not in FLASH_TYPES:
            raise FlashToolError(f"Unknown SPI flash ID 0x{flash_id:04x}; aborting before erase")
        flash_name = FLASH_TYPES[flash_id]
        print(f"  Flash : 0x{flash_id:04x} ({flash_name})")

        if flash_name == "Giga-16m":
            fl.set32(0x2000, 0xC0000206)
        else:
            fl.write_memory(0x2000, helpers["flashloader_fcb_w25q128jw.bin"].read_bytes())
        fl.configure_memory(9, 0x2000)

        for gpr in (0x400F8030, 0x400F8034, 0x400F8038):
            fl.set32(gpr, 0)

        print(f"Erasing {fw.partition_name} at 0x{fw.partition_offset:08x} ({len(fw.data)} bytes)...")
        fl.flash_erase_region(fw.partition_offset, len(fw.data))

        print(f"Writing {fw.partition_name}...")
        fl.write_memory(
            fw.partition_offset,
            fw.data,
            progress_cb=lambda pct: print(f"  progress: {pct}%", flush=True),
        )
        fl.set32(0x400F8038, fw.slot)
        print("Resetting controller...")
        fl.reset()
    finally:
        fl_tr.close()

    expected_state = {"STADIA_OEM"} if fw.is_official_stock else {"XBOX_CUSTOM_FW"}
    try:
        post = wait_for_state(expected_state | {"SDP"}, args.timeout)
        if post.state == "SDP":
            raise FlashToolError(
                "Controller fell back to SDP (1FC9:0135) after reset! "
                "If unfused SP device, flash Stock firmware to recover."
            )
        print(f"SUCCESS: Controller enumerated as {post.state} ({post.vid:04x}:{post.pid:04x}) {post.product!r}")
    except HIDTimeoutError:
        print(
            "Warning: Flash completed & reset sent, but post-reset USB enumeration was not observed "
            f"within {args.timeout}s. Run 'python3 tools/flash_hid.py status' to check."
        )
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Cross-platform hidapi flasher for Google Stadia Controller")
    sub = ap.add_subparsers(dest="cmd", required=True)

    sub.add_parser("status", help="Detect connected Stadia / NXP / Xbox controller state")

    p_flash = sub.add_parser("flash", help="Flash Application A firmware via hidapi")
    p_flash.add_argument("firmware", type=Path, help="Path to firmware .bin (e.g. build/v24-c.bin)")
    p_flash.add_argument("--data-dir", type=Path, default=DEFAULT_DATA_DIR,
                         help="Directory containing restricted_ivt_flashloader.bin & FCB helpers")
    p_flash.add_argument("--timeout", type=float, default=15.0,
                         help="Seconds to wait for Flashloader / post-reset enumeration")
    p_flash.add_argument("--dry-run", action="store_true",
                         help="Validate firmware & helper files without writing to USB")

    args = ap.parse_args()
    try:
        if args.cmd == "status":
            return cmd_status(args)
        if args.cmd == "flash":
            return cmd_flash(args)
    except FlashToolError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
