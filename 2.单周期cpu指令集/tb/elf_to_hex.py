"""Convert little-endian RV32 ELF PT_LOAD segments to word-addressed readmemh files.

Standard library only. Both memories map BASE..BASE+size; data includes an initial
copy of executable bytes too, so program constants can be read through load.
"""
import argparse
import json
import struct
from pathlib import Path

BASE = 0x80000000
SIZE = 64 * 1024


def images(blob, size=SIZE):
    if len(blob) < 52:
        raise ValueError("Truncated ELF header")
    header = struct.unpack_from("<16sHHIIIIIHHHHHH", blob)
    ident, kind, machine, version, entry, phoff = header[:6]
    if ident[:7] != b"\x7fELF\x01\x01\x01" or machine != 243 or kind != 2 or version != 1:
        raise ValueError("Expected a little-endian ELF32 RISC-V executable")
    if entry != BASE:
        raise ValueError(f"Entry {entry:#x} differs from CPU reset PC {BASE:#x}")
    stride, count = header[9:11]
    if stride < 32 or phoff + stride * count > len(blob):
        raise ValueError("Invalid program header table")
    inst = bytearray(b"\x13\x00\x00\x00" * (size // 4))
    data = bytearray(size)
    segments = []
    for i in range(count):
        typ, off, va, pa, filesz, memsz, flags, align = struct.unpack_from("<8I", blob, phoff+i*stride)
        if typ != 1:
            continue
        if filesz > memsz or off + filesz > len(blob):
            raise ValueError("Invalid load segment file range")
        if memsz == 0:
            continue
        if va < BASE or va + memsz > BASE + size:
            raise ValueError(f"Load segment {va:#x}..{va+memsz:#x} outside configured memory")
        start = va - BASE
        data[start:start+memsz] = b"\0" * memsz
        data[start:start+filesz] = blob[off:off+filesz]
        if flags & 1:
            inst[start:start+memsz] = data[start:start+memsz]
        segments.append(dict(address=hex(va), filesz=filesz, memsz=memsz, flags=flags))
    if not segments or not any(s["flags"] & 1 for s in segments):
        raise ValueError("ELF has no executable load segment")
    return inst, data, segments


def write_hex(path, memory):
    path.write_text("".join(f"{int.from_bytes(memory[i:i+4], 'little'):08x}\n"
                            for i in range(0, len(memory), 4)), encoding="ascii")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("elf", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    inst, data, segments = images(args.elf.read_bytes())
    args.output.mkdir(parents=True, exist_ok=True)
    write_hex(args.output / "inst.hex", inst)
    write_hex(args.output / "data.hex", data)
    (args.output / "image.json").write_text(json.dumps(dict(source=str(args.elf.resolve()),
        base=hex(BASE), size=SIZE, segments=segments), indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
