"""Convert the teacher's flat, little-endian binaries to 64 KiB ROM/RAM files."""
import argparse
from pathlib import Path

SIZE = 65536


def convert(source, output):
    suffix = "-riscv32-nemu.bin"
    if not source.name.endswith(suffix):
        raise ValueError(f"Unexpected test name: {source.name}")
    test = source.name[:-len(suffix)]
    blob = source.read_bytes()
    if not 0 < len(blob) <= SIZE:
        raise ValueError(f"Expected 1..{SIZE} bytes: {source} ({len(blob)})")
    padded = blob + bytes((-len(blob)) % 4)
    # The supplied flat binaries are linked at 0x80000000, without ELF headers.
    # Keep initial constants in RAM too. The rest of RAM is zero; ROM is NOP.
    ram = padded + bytes(SIZE - len(padded))
    rom = padded + bytes.fromhex("13000000") * ((SIZE - len(padded)) // 4)
    output.mkdir(parents=True, exist_ok=True)
    for kind, memory in (("inst", rom), ("data", ram)):
        (output / f"{test}_{kind}.hex").write_text("".join(
            f"{int.from_bytes(memory[i:i+4], 'little'):08x}\n"
            for i in range(0, SIZE, 4)), encoding="ascii")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    sources = sorted(args.source.glob("*-riscv32-nemu.bin")) if args.source.is_dir() else [args.source]
    if not sources:
        parser.error(f"No test binaries found in {args.source}")
    for source in sources:
        convert(source, args.output)
    print(f"Converted {len(sources)} BIN file(s) into ROM and RAM HEX files.")
