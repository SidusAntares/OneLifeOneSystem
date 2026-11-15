import struct
import unittest
from elf_to_hex import BASE, images


def fixture():
    ident = b"\x7fELF\x01\x01\x01" + bytes(9)
    header = struct.pack("<16sHHIIIIIHHHHHH", ident, 2, 243, 1, BASE, 52, 0, 0, 52, 32, 2, 0, 0, 0)
    code = struct.pack("<8I", 1, 116, BASE, BASE, 4, 4, 5, 4)
    data = struct.pack("<8I", 1, 120, BASE+16, BASE+16, 2, 8, 6, 4)
    return header + code + data + bytes.fromhex("930010003412")


class ElfTests(unittest.TestCase):
    def test_load_addresses_endianness_and_zero_fill(self):
        inst, data, _ = images(fixture(), 64)
        self.assertEqual(inst[:4], bytes.fromhex("93001000"))
        self.assertEqual(data[:4], bytes.fromhex("93001000"))
        self.assertEqual(data[16:24], bytes.fromhex("3412000000000000"))
        self.assertEqual(inst[16:20], bytes.fromhex("13000000"))

    def test_reject_memory_overflow(self):
        with self.assertRaisesRegex(ValueError, "outside"):
            images(fixture(), 16)

    def test_reject_truncated_segment(self):
        with self.assertRaisesRegex(ValueError, "file range"):
            images(fixture()[:-1], 64)

    def test_reject_wrong_entry(self):
        blob = bytearray(fixture())
        struct.pack_into("<I", blob, 24, BASE+4)
        with self.assertRaisesRegex(ValueError, "Entry"):
            images(blob, 64)

    def test_ignore_empty_load_segment_at_zero(self):
        blob = bytearray(fixture())
        struct.pack_into('<8I', blob, 84, 1, 0, 0, 0, 0, 0, 6, 4)
        inst, _, segments = images(blob, 64)
        self.assertEqual(inst[:4], bytes.fromhex('93001000'))
        self.assertEqual(len(segments), 1)


if __name__ == "__main__":
    unittest.main()
