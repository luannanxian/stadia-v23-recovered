#!/usr/bin/env python3
"""Build the Stadia controller extension directly from C sources.

Compiles src/bruce_direct.c and src/stadia_xinput.c using ld/v23_c.ld,
resolves the real Thumb symbol addresses from the ELF symbol table, and
dynamically computes the 5 pointer hooks + 2 Thumb-2 BL hooks instead of
relying on hardcoded v2.3 assembly addresses.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import shutil
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORKSPACE = ROOT.parent
LOCAL_STOCK = ROOT / "stock/bruce_pvt_a_prod_signed.bin"
FALLBACK_STOCK = WORKSPACE / "stadia-multihost/StadiaController-main/stadiatool/data/bruce_pvt_a_prod_signed.bin"
DEFAULT_STOCK = LOCAL_STOCK if LOCAL_STOCK.exists() else FALLBACK_STOCK
V2_BASE = 0x60040000
PAYLOAD_BASE = 0x60142000
PAYLOAD_MAX_SIZE = 0x2000
FINAL_SIZE = 0x107008

# Fixed-address sections produced by ld/v23_c.ld (file offset = VMA - V2_BASE).
# .payload has a dynamic size up to 8 KB; the remaining 5 sections are fixed-size.
EXPECTED_SECTIONS: dict[str, tuple[int, int | None]] = {
    ".series_map": (0x60141000, 0x11B),
    ".payload": (PAYLOAD_BASE, None),
    ".usb_config_0": (0x60144000, 0x3A),
    ".usb_config_1": (0x60145000, 0xB6),
    ".usb_config_2": (0x60146000, 0x109),
    ".tail": (0x60147000, 0x8),
}

# Stock offsets containing 24-bit low pointers (0x60xxxxxx >> 0) to hook targets.
PTR_HOOKS: dict[int, str] = {
    0x00C1D8: "bruce_direct_ble_send",
    0x00C480: "bruce_direct_usb_send",
    0x018C0C: "bruce_direct_usb_receive",
    0x0341C8: "bruce_direct_usb_event",
    0x04144C: "bruce_direct_ble_receive",
}

# Stock offsets containing 32-bit Thumb-2 branch instructions: (symbol, link).
# 0x036588 is BL (link=True); 0x09F4F0 is tail-call B.W (link=False).
BRANCH_HOOKS: dict[int, tuple[str, bool]] = {
    0x036588: ("bruce_direct_poll_period", True),
    0x09F4F0: ("bruce_direct_ble_report_map", False),
}


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def encode_thumb_branch(src_vma: int, dst_vma: int, link: bool = True) -> bytes:
    """Encode a 32-bit Thumb-2 BL (link=True) or B.W (link=False) instruction."""
    offset = (dst_vma & ~1) - (src_vma + 4)
    if not (-16777216 <= offset <= 16777214) or (offset & 1) != 0:
        raise ValueError(f"Branch target out of range/unaligned: {src_vma:#x} -> {dst_vma:#x}")
    s = (offset >> 24) & 1
    i1 = (offset >> 23) & 1
    i2 = (offset >> 22) & 1
    imm10 = (offset >> 12) & 0x3FF
    imm11 = (offset >> 1) & 0x7FF
    j1 = (~i1 ^ s) & 1
    j2 = (~i2 ^ s) & 1
    hw1 = 0xF000 | (s << 10) | imm10
    op2 = 0xD000 if link else 0x9000
    hw2 = op2 | (j1 << 13) | (j2 << 11) | imm11
    return hw1.to_bytes(2, "little") + hw2.to_bytes(2, "little")


def encode_thumb_bl(src_vma: int, dst_vma: int) -> bytes:
    return encode_thumb_branch(src_vma, dst_vma, link=True)


def parse_elf(path: Path) -> dict[str, tuple[int, int, bytes]]:
    """Return name -> (VMA, file offset, bytes) for allocated nonempty ELF sections."""
    elf = path.read_bytes()
    (ident, _etype, _machine, _version, _entry, _phoff, shoff,
     _flags, _ehsize, _phentsize, _phnum, shentsize, shnum,
     shstrndx) = struct.unpack_from("<16sHHIIIIIHHHHHH", elf, 0)
    if ident[:4] != b"\x7fELF" or ident[4] != 1 or ident[5] != 1:
        raise ValueError("not a little-endian ELF32 image")
    if not shoff or not shentsize or not shnum:
        raise ValueError("ELF has no section header table")

    raw_headers = [
        struct.unpack_from("<IIIIIIIIII", elf, shoff + i * shentsize)
        for i in range(shnum)
    ]
    shstr = raw_headers[shstrndx]
    names = elf[shstr[4]:shstr[4] + shstr[5]]

    def get_name(offset: int) -> str:
        stop = names.index(0, offset)
        return names[offset:stop].decode("ascii")

    sections: dict[str, tuple[int, int, bytes]] = {}
    for sh in raw_headers:
        name = get_name(sh[0])
        flags, addr, offset, size = sh[2], sh[3], sh[4], sh[5]
        if flags & 2 and size:  # SHF_ALLOC and nonempty
            if name in sections:
                raise ValueError(f"duplicate ELF section {name}")
            sections[name] = (addr, offset, elf[offset:offset + size])

    if set(sections) != set(EXPECTED_SECTIONS):
        raise ValueError(
            f"unexpected allocated sections: {sorted(sections)} != {sorted(EXPECTED_SECTIONS)}"
        )

    for name, (want_addr, want_size) in EXPECTED_SECTIONS.items():
        addr, _offset, body = sections[name]
        if addr != want_addr:
            raise ValueError(f"{name}: got VMA {addr:#x}, want {want_addr:#x}")
        if want_size is None:
            if not (0 < len(body) <= PAYLOAD_MAX_SIZE):
                raise ValueError(
                    f"{name}: size {len(body):#x} out of bounds (1..{PAYLOAD_MAX_SIZE:#x})"
                )
        elif len(body) != want_size:
            raise ValueError(f"{name}: got size {len(body):#x}, want {want_size:#x}")
    return sections


def parse_elf_symbols(path: Path) -> dict[str, int]:
    """Parse ELF32 little-endian SHT_SYMTAB and return symbol -> st_value."""
    elf = path.read_bytes()
    shoff = struct.unpack_from("<I", elf, 32)[0]
    shentsize, shnum, _shstrndx = struct.unpack_from("<HHH", elf, 46)
    shdrs = [
        struct.unpack_from("<IIIIIIIIII", elf, shoff + i * shentsize)
        for i in range(shnum)
    ]
    syms: dict[str, int] = {}
    for sh in shdrs:
        if sh[1] == 2:  # SHT_SYMTAB
            strtab_sh = shdrs[sh[6]]  # sh_link
            strtab = elf[strtab_sh[4]:strtab_sh[4] + strtab_sh[5]]
            entsize = sh[9] or 16
            for off in range(sh[4], sh[4] + sh[5], entsize):
                st_name, st_value, _sz, _info, _other, _shndx = struct.unpack_from("<IIIBBH", elf, off)
                if st_name:
                    end = strtab.index(0, st_name)
                    syms[strtab[st_name:end].decode("ascii")] = st_value
    return syms


def has_ziglang() -> bool:
    try:
        proc = subprocess.run(
            [sys.executable, "-m", "ziglang", "version"],
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, check=False,
        )
        return proc.returncode == 0
    except OSError:
        return False


def resolve_compiler(choice: str, elf_path: Path) -> tuple[str, list[str]]:
    sources = ["src/bruce_direct.c", "src/stadia_xinput.c"]
    common_flags = [
        "-ffreestanding", "-nostdlib", "-fno-builtin",
        "-ffunction-sections", "-fdata-sections",
        "-Wall", "-Wextra", "-Werror",
        "-Wl,--gc-sections",
        "-Wl,-e,bruce_direct_usb_init",
        "-Wl,-T,ld/v23_c.ld",
    ]
    if choice in ("auto", "zig") and has_ziglang():
        ver = subprocess.check_output([sys.executable, "-m", "ziglang", "version"], text=True).strip()
        cmd = [
            sys.executable, "-m", "ziglang", "cc",
            "-target", "thumb-freestanding-eabi", "-mcpu=cortex_m7", "-Oz",
            *common_flags, *sources, "-o", str(elf_path),
        ]
        return f"ziglang {ver}", cmd
    if choice == "zig":
        raise SystemExit("ziglang Python module is not installed")

    gcc = shutil.which("arm-none-eabi-gcc")
    if gcc:
        ver = subprocess.check_output([gcc, "-dumpfullversion"], text=True).strip()
        cmd = [
            gcc, "-mcpu=cortex-m7", "-mthumb", "-Os",
            *common_flags, *sources, "-o", str(elf_path),
        ]
        return f"arm-none-eabi-gcc {ver}", cmd

    raise SystemExit("No suitable ARM Thumb compiler found (tried ziglang and arm-none-eabi-gcc)")


def compute_dynamic_hooks(syms: dict[str, int]) -> tuple[dict[int, bytes], dict[str, int]]:
    required = list(PTR_HOOKS.values()) + [name for name, _ in BRANCH_HOOKS.values()] + ["bruce_direct_usb_init"]
    resolved: dict[str, int] = {}
    for name in required:
        if name not in syms:
            raise SystemExit(f"Missing required ELF symbol: {name}")
        val = syms[name]
        even_addr = val & ~1
        if not (PAYLOAD_BASE <= even_addr < PAYLOAD_BASE + PAYLOAD_MAX_SIZE):
            raise SystemExit(f"Symbol {name} address {val:#x} outside .payload range")
        resolved[name] = val | 1

    hook_bytes: dict[int, bytes] = {}
    for off, name in PTR_HOOKS.items():
        hook_bytes[off] = (resolved[name] & 0xFFFFFF).to_bytes(3, "little")
    for off, (name, link) in BRANCH_HOOKS.items():
        hook_bytes[off] = encode_thumb_branch(V2_BASE + off, resolved[name], link=link)
    return hook_bytes, resolved


def run(command: list[str], cwd: Path) -> None:
    print("+", " ".join(command), flush=True)
    subprocess.run(command, cwd=cwd, check=True)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--stock", type=Path, default=DEFAULT_STOCK)
    ap.add_argument("--patches", type=Path, default=ROOT / "patches.json")
    ap.add_argument("--build-dir", type=Path, default=ROOT / "build")
    ap.add_argument("--output", type=Path, default=None)
    ap.add_argument("--compiler", choices=("auto", "arm-none-eabi-gcc", "zig"), default="auto")
    ap.add_argument("--compile-only", action="store_true",
                    help="compile C sources, validate ELF sections/symbols and print dynamic hooks without Stock image")
    args = ap.parse_args()

    build_dir = args.build_dir.resolve()
    build_dir.mkdir(parents=True, exist_ok=True)
    output = args.output.resolve() if args.output else build_dir / "v24-c.bin"
    elf_path = build_dir / "v24-c.elf"

    compiler_name, compile_command = resolve_compiler(args.compiler, elf_path)
    run(compile_command, ROOT)

    sections = parse_elf(elf_path)
    syms = parse_elf_symbols(elf_path)
    hook_bytes, resolved_syms = compute_dynamic_hooks(syms)

    payload_size = len(sections[".payload"][2])
    print(f"compiler: {compiler_name}")
    print(f".payload: {payload_size} / {PAYLOAD_MAX_SIZE} bytes ({PAYLOAD_MAX_SIZE - payload_size} bytes free)")
    for name, addr in resolved_syms.items():
        print(f"  sym {name:<28s} = 0x{addr:08x}")
    for off, new_b in sorted(hook_bytes.items()):
        if off in PTR_HOOKS:
            kind, target = "PTR", PTR_HOOKS[off]
        else:
            target, link = BRANCH_HOOKS[off]
            kind = "BL " if link else "B.W"
        print(f"  hook {kind} 0x{off:06x} -> {new_b.hex()} ({target})")

    if args.compile_only:
        return 0

    if not args.stock.exists():
        raise SystemExit(
            f"Stock firmware not found at {args.stock}; pass --stock <path> or use --compile-only"
        )

    manifest = json.loads(args.patches.read_text())
    stock = args.stock.read_bytes()
    if len(stock) != manifest["source"]["size"] or digest(stock) != manifest["source"]["sha256"]:
        raise SystemExit("Stock size or SHA-256 does not match patches.json")

    image = bytearray(stock)
    patch_records = []
    for p in manifest["patches"]:
        offset = p["offset"]
        old = bytes.fromhex(p["old"])
        new = hook_bytes.get(offset, bytes.fromhex(p["new"]))

        # 0x09f4f0 encodes a 4-byte Thumb-2 B.W tail call (a2f7bab8 in Stock);
        # patches.json only lists the first 3 bytes because v2.3 kept byte 4 (0xb8).
        if offset == 0x09F4F0:
            if image[offset:offset + 4] != old + b"\xb8":
                raise SystemExit(
                    f"patch {p['offset_hex']}: old B.W bytes {image[offset:offset+4].hex()} != {old.hex()}b8"
                )
        else:
            if len(old) != len(new):
                raise SystemExit(f"patch {p['offset_hex']}: length mismatch")
            if image[offset:offset + len(old)] != old:
                raise SystemExit(
                    f"patch {p['offset_hex']}: old bytes {image[offset:offset+len(old)].hex()} != {p['old']}"
                )

        image[offset:offset + len(new)] = new
        patch_records.append({
            "offset": p["offset_hex"],
            "old": old.hex(),
            "new": new.hex(),
            "dynamic": offset in hook_bytes,
        })

    image.extend(b"\xff" * (FINAL_SIZE - len(image)))
    if len(image) != FINAL_SIZE:
        raise SystemExit(f"wrong filled image length {len(image):#x} != {FINAL_SIZE:#x}")

    section_records = []
    for name, (vma, _expected_size) in EXPECTED_SECTIONS.items():
        _addr, _off, body = sections[name]
        file_off = vma - V2_BASE
        if image[file_off:file_off + len(body)] != b"\xff" * len(body):
            raise SystemExit(f"{name}: destination is not 0xff (overlap?)")
        image[file_off:file_off + len(body)] = body
        section_records.append({
            "name": name,
            "vma": f"0x{vma:08x}",
            "file_offset": f"0x{file_off:08x}",
            "size": len(body),
            "sha256": digest(body),
        })

    final = bytes(image)
    final_sha = digest(final)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(final)
    print(f"wrote {output} ({len(final)} bytes)")
    print(f"sha256 {final_sha}")

    record = {
        "schema": "stadia-v24-c-build-manifest-v1",
        "compiler": compiler_name,
        "command": compile_command,
        "stock": {"path": str(args.stock), "size": len(stock), "sha256": digest(stock)},
        "patches": patch_records,
        "symbols": {k: f"0x{v:08x}" for k, v in resolved_syms.items()},
        "sections": section_records,
        "final": {"path": str(output), "size": len(final), "sha256": final_sha},
    }
    (build_dir / "build-c-manifest.json").write_text(json.dumps(record, indent=2) + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
