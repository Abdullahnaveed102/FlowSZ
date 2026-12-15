"""Check the Python codec and the independent C++ frame verifier."""

import json
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile
import unittest

SOFTWARE = Path(__file__).resolve().parents[1]
FIXTURES = SOFTWARE.parent / "hardware/src/test/resources/flowsz"
sys.path.insert(0, str(SOFTWARE))

from flowsz import decode_stream, encode_stream
from flowsz.codec import CodecConfig, quantize_power2_nearest_integer


def f32(value):
    return struct.unpack("<f", struct.pack("<f", value))[0]


def from_bits(bits):
    return struct.unpack("<f", struct.pack("<I", int(bits, 16)))[0]


def malformed_frames(stream):
    yield stream[:-1]
    yield stream + b"x"
    yield b"BAD!" + stream[4:]
    yield stream[:20] + bytes(4) + stream[24:]
    yield stream[:20] + struct.pack("<I", 0x1B) + stream[24:]
    yield stream[:24] + bytes([stream[24] | 0x20]) + stream[25:]


class CodecTests(unittest.TestCase):
    def test_roundtrips(self):
        rng = random.Random(2027)
        for n in (1, 31, 32, 33, 255, 256, 257, 1025):
            for bound in (0.5, 0.01, 0.0001):
                values = [f32(rng.uniform(-100, 100)) for _ in range(n)]
                decoded = decode_stream(encode_stream(values, bound))
                self.assertEqual(len(decoded), n)
                error = max(abs(a - b) for a, b in zip(values, decoded))
                self.assertLessEqual(error, f32(bound))

    def test_directed_quantizer(self):
        groups = json.loads((FIXTURES / "quantizer.json").read_text())
        self.assertTrue(groups)
        for group in groups:
            bound = from_bits(group["bound_bits"])
            for case in group["cases"]:
                value = from_bits(case["value_bits"])
                expected = case["expected"]
                with self.subTest(value=case["value_bits"], bound=group["bound_bits"]):
                    if expected == "reject":
                        with self.assertRaises(ValueError):
                            quantize_power2_nearest_integer(value, bound)
                    else:
                        result = quantize_power2_nearest_integer(value, bound)
                        self.assertEqual(result, expected)

    def test_known_bytes(self):
        data = (FIXTURES / "sample.input.f32").read_bytes()
        expected = (FIXTURES / "sample.expected.fsz2").read_bytes()
        self.assertEqual(encode_stream(struct.unpack("<512f", data), 0.125), expected)
        header = struct.pack("<4sBBBBIfII", b"FSZ2", 2, 1, 8, 5, 1, 0.5, 1, 0x19)
        self.assertEqual(encode_stream([0.0], 0.5), header + bytes(8))

    def test_invalid_inputs(self):
        cases = (
            ([], 0.5),
            ([float("nan")], 0.5),
            ([float("inf")], 0.5),
            ([1.0], 0),
            ([1.0], -1),
            ([1e30], 1e-10),
        )
        for values, bound in cases:
            with self.subTest(values=values, bound=bound), self.assertRaises(ValueError):
                encode_stream(values, bound)

    def test_malformed_streams(self):
        original = encode_stream([1.0, 2.0, 3.0], 0.5)
        for size in range(len(original)):
            with self.assertRaises(ValueError):
                decode_stream(original[:size])
        for data in malformed_frames(original):
            with self.assertRaises(ValueError):
                decode_stream(data)

    def test_inexact_decoded_integer(self):
        # The stored anchor 2^24 + 1 would round to 2^24 in binary32.
        header = struct.pack("<4sBBBBIfII", b"FSZ2", 2, 1, 8, 5, 1, 0.5, 1, 0x19)
        stream = header + struct.pack("<B7xi", 0x40, 2**24 + 1)
        with self.assertRaisesRegex(ValueError, "not exactly representable"):
            decode_stream(stream)
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "input.f32"
            payload = Path(directory) / "payload.fsz2"
            source.write_bytes(struct.pack("<f", 2**24))
            payload.write_bytes(stream)
            result = subprocess.run(
                [SOFTWARE / "build/verify_frame", source, payload, "0x3f000000"],
                capture_output=True,
                text=True,
            )
            self.assertEqual(result.returncode, 1)
            self.assertIn("not exactly representable", result.stderr)

    def test_cpp_verifier(self):
        verifier = SOFTWARE / "build/verify_frame"
        self.assertTrue(verifier.exists(), "build the verifier with make decoder")
        rng = random.Random(5)
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "input.f32"
            payload = Path(directory) / "payload.fsz2"
            args = [str(verifier), str(source), str(payload), "0x3e000000"]
            for n in (1, 32, 257, 1025):
                values = [f32(rng.uniform(-10, 10)) for _ in range(n)]
                source.write_bytes(struct.pack(f"<{n}f", *values))
                for per_block in (False, True):
                    config = CodecConfig(per_block_modes=per_block)
                    stream = encode_stream(values, 0.125, config)
                    payload.write_bytes(stream)
                    passed = subprocess.run(args, capture_output=True, text=True)
                    self.assertEqual(passed.returncode, 0, passed.stdout + passed.stderr)
                    for bad in malformed_frames(stream):
                        payload.write_bytes(bad)
                        failed = subprocess.run(args, capture_output=True)
                        self.assertEqual(failed.returncode, 1)


if __name__ == "__main__":
    unittest.main()
