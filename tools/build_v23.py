#!/usr/bin/env python3
"""Rebuild the v2.3 controller extension from the Stock image.

The image is assembled solely from:
  * Stock bytes, with the exact old-byte-checked patch list in patches.json;
  * 0xFF fill for the fixed holes;
  * sections produced by assembling src/v23_exact.S with ld/v23.ld.

The v2.3 target image is never an input.  It can be opened only by the explicit
--compare-target option after the rebuilt image has already been written.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORKSPACE = ROOT.parent
DEFAULT_STOCK = WORKSPACE / "stadia-multihost/StadiaController-main/stadiatool/data/bruce_pvt_a_prod_signed.bin"
DEFAULT_TARGET = WORKSPACE / "stadia-baselines/v2.3-final.bin"
V2_BASE = 0x60040000
FINAL_SIZE = 0x107008
EXPECTED_FINAL_SHA256 = "50f9bbc3decbc805a8912b709b20ef839e2ec90b769bdc4c2ec40b1aa01e421e"

# The ELF sections this linker script must create.  Address is the VMA; the
# file offset is VMA - 0x60040000 for this raw firmware image.
EXPECTED_SECTIONS = {
    ".series_map": (0x60141000, 0x11B),
    ".payload": (0x60142000, 0x80B),
    ".usb_config_0": (0x60144000, 0x3A),
    ".usb_config_1": (0x60145000, 0xB6),
    ".usb_config_2": (0x60146000, 0x109),
    ".tail": (0x60147000, 0x8),
}

# Everything between the copied sections, apart from the patched Stock prefix,
# must be 0xFF in the final image.
FF_RANGES = [
    (0x100968, 0x101000),
    (0x10111B, 0x102000),
    (0x10280B, 0x104000),
    (0x10403A, 0x105000),
    (0x1050B6, 0x106000),
    (0x106109, 0x107000),
]


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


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
            "unexpected allocated sections: "
            f"{sorted(sections)} != {sorted(EXPECTED_SECTIONS)}"
        )
    for name, (want_addr, want_size) in EXPECTED_SECTIONS.items():
        addr, _offset, body = sections[name]
        if addr != want_addr or len(body) != want_size:
            raise ValueError(
                f"{name}: got VMA/size {addr:#x}/{len(body):#x}, "
                f"want {want_addr:#x}/{want_size:#x}"
            )
    return sections


def run(command: list[str], cwd: Path) -> None:
    print("+", " ".join(command), flush=True)
    subprocess.run(command, cwd=cwd, check=True)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--stock", type=Path, default=DEFAULT_STOCK)
    ap.add_argument("--patches", type=Path, default=ROOT / "patches.json")
    ap.add_argument("--compare-target", type=Path, default=None,
                    help="optional comparison only: verify the rebuilt bytes equal this file")
    ap.add_argument("--build-dir", type=Path, default=ROOT / "build")
    ap.add_argument("--output", type=Path, default=None)
    args = ap.parse_args()

    build_dir = args.build_dir.resolve()
    build_dir.mkdir(parents=True, exist_ok=True)
    output = (args.output.resolve() if args.output else build_dir / "v23-rebuilt.bin")
    elf_path = build_dir / "v23-exact.elf"

    manifest = json.loads(args.patches.read_text())
    stock = args.stock.read_bytes()
    if len(stock) != manifest["source"]["size"] or digest(stock) != manifest["source"]["sha256"]:
        raise SystemExit("Stock size or SHA-256 does not match patches.json")

    # Assemble the instruction-level source.  sys.executable is the
    # project venv Python here; it carries the pinned ziglang 0.15.2 package.
    compile_command = [
        sys.executable, "-m", "ziglang", "cc",
        "-target", "thumb-freestanding-eabi", "-mcpu=cortex_m7",
        "-Oz", "-ffreestanding", "-nostdlib", "-Wl,--gc-sections",
        "-Wl,-e,bruce_direct_usb_init", "-Wl,-T,ld/v23.ld",
        "src/v23_exact.S", "-o", str(elf_path),
    ]
    run(compile_command, ROOT)
    version = subprocess.check_output([sys.executable, "-m", "ziglang", "version"], text=True).strip()
    if version != "0.15.2":
        raise SystemExit(f"unexpected ziglang version {version!r}; expected 0.15.2")
    sections = parse_elf(elf_path)

    # Apply only if every old-byte sequence matches; no partial patch is allowed.
    image = bytearray(stock)
    patch_records = []
    for p in manifest["patches"]:
        offset = p["offset"]
        old = bytes.fromhex(p["old"])
        new = bytes.fromhex(p["new"])
        if len(old) != len(new):
            raise SystemExit(f"patch {p['offset_hex']}: length mismatch")
        if image[offset:offset + len(old)] != old:
            raise SystemExit(
                f"patch {p['offset_hex']}: old bytes {image[offset:offset+len(old)].hex()} != {p['old']}"
            )
        image[offset:offset + len(old)] = new
        patch_records.append({
            "offset": p["offset_hex"], "old": p["old"], "new": p["new"],
        })

    patched_prefix_sha = digest(bytes(image))
    # Fixed ff-filled holes after the 0x100968-byte Stock prefix.
    image.extend(b"\xff" * (FINAL_SIZE - len(image)))
    if len(image) != FINAL_SIZE:
        raise SystemExit("wrong filled image length")

    # Insert compiled sections at their fixed virtual/file addresses.
    section_records = []
    for name, (vma, expected_size) in EXPECTED_SECTIONS.items():
        _addr, _off, body = sections[name]
        if len(body) != expected_size:
            raise SystemExit(f"{name}: size mismatch")
        file_off = vma - V2_BASE
        if image[file_off:file_off + len(body)] != b"\xff" * len(body):
            raise SystemExit(f"{name}: destination is not still ff (overlap?)")
        image[file_off:file_off + len(body)] = body
        section_records.append({
            "name": name, "vma": f"0x{vma:08x}", "file_offset": f"0x{file_off:08x}",
            "size": len(body), "sha256": digest(body),
        })

    for start, end in FF_RANGES:
        if any(b != 0xFF for b in image[start:end]):
            raise SystemExit(f"non-ff byte in fixed hole 0x{start:x}..0x{end:x}")

    final = bytes(image)
    final_sha = digest(final)
    if final_sha != EXPECTED_FINAL_SHA256:
        raise SystemExit(
            f"final SHA-256 {final_sha} does not equal expected {EXPECTED_FINAL_SHA256}"
        )
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(final)
    print(f"wrote {output} ({len(final)} bytes)")
    print(f"sha256 {final_sha}")

    record = {
        "schema": "stadia-v23-build-manifest-v1",
        "note": "Stadia v2.3 firmware extension rebuild draft, not upstream source; compiled from Stock plus exact patch list and assembly-level payload.",
        "compiler": f"ziglang {version} (python -m ziglang cc)",
        "command": compile_command,
        "stock": {"path": str(args.stock), "size": len(stock), "sha256": digest(stock)},
        "patches": {"path": str(args.patches), "count": len(patch_records), "bytes": sum(len(bytes.fromhex(x["old"])) for x in patch_records), "sha256": digest(args.patches.read_bytes())},
        "patched_stock_prefix_sha256": patched_prefix_sha,
        "sections": section_records,
        "ff_ranges": [{"start": f"0x{a:x}", "end": f"0x{b:x}", "length": b-a} for a,b in FF_RANGES],
        "final": {"path": str(output), "size": len(final), "sha256": final_sha},
    }
    (build_dir / "build-manifest.json").write_text(json.dumps(record, indent=2) + "\n")

    if args.compare_target:
        target = args.compare_target.read_bytes()
        print(f"target {args.compare_target}: {len(target)} bytes sha256 {digest(target)}")
        if target != final:
            mismatch = next((i for i,(a,b) in enumerate(zip(final,target)) if a!=b), min(len(final),len(target)))
            raise SystemExit(f"target differs at file offset 0x{mismatch:x}")
        print("target comparison: byte-for-byte MATCH; payload, all sections, every hole and patch verified")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
