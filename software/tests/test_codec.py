import csv
import math
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile
import unittest

SOFTWARE = Path(__file__).resolve().parents[1]
ROOT = SOFTWARE.parent
sys.path.insert(0, str(SOFTWARE))
from flowsz import encode_stream, decode_stream
from flowsz.codec import quantize_power2_nearest_integer


def f32(x):
    return struct.unpack("<f", struct.pack("<f", x))[0]


def from_bits(x):
    return struct.unpack("<f", struct.pack("<I", int(x, 16)))[0]


class CodecTests(unittest.TestCase):
    def test_roundtrips(self):
        rng = random.Random(2027)
        for n in (1, 31, 32, 33, 255, 256, 257, 1025):
            for bound in (0.5, 0.01, 0.0001):
                values = [f32(rng.uniform(-100, 100)) for _ in range(n)]
                decoded = decode_stream(encode_stream(values, bound))
                self.assertEqual(len(decoded), n)
                self.assertLessEqual(max(abs(a-b) for a,b in zip(values, decoded)), f32(bound))

    def test_directed_quantizer(self):
        with (ROOT / "hardware/src/test/resources/flowsz/quantizer.csv").open() as file:
            for row in csv.DictReader(file):
                x, bound = from_bits(row["value_bits"]), from_bits(row["requested_eb_bits"])
                with self.subTest(case=row["name"]):
                    if row["status"] == "accept":
                        self.assertEqual(quantize_power2_nearest_integer(x, bound), int(row["q_signed"]))
                    else:
                        with self.assertRaises(ValueError):
                            quantize_power2_nearest_integer(x, bound)

    def test_known_bytes(self):
        fixture = ROOT / "hardware/src/test/resources/flowsz"
        data = (fixture / "sample.input.f32").read_bytes()
        self.assertEqual(encode_stream(struct.unpack("<512f", data), 0.125),
                         (fixture / "sample.expected.fsz2").read_bytes())
        zero = encode_stream([0.0], 0.5)
        self.assertEqual(zero, struct.pack("<4sBBBBIfII", b"FSZ2",2,1,8,5,1,0.5,1,0x19)+bytes(8))

    def test_invalid_inputs(self):
        for values, bound in (([],0.5), ([float("nan")],0.5), ([float("inf")],0.5),
                              ([1.0],0), ([1.0],-1), ([1e30],1e-10)):
            with self.subTest(values=values, bound=bound), self.assertRaises(ValueError):
                encode_stream(values,bound)

    def test_malformed_streams(self):
        original = encode_stream([1.,2.,3.],0.5)
        cases = [original[:i] for i in range(len(original))]
        cases += [original+b"x", b"BAD!"+original[4:], original[:20]+bytes(4)+original[24:]]
        for data in cases:
            with self.assertRaises(ValueError): decode_stream(data)

    def test_cpp_verifier(self):
        verifier = SOFTWARE / "build/verify_frame"
        self.assertTrue(verifier.exists(), "run software/build_decoder.sh first")
        rng = random.Random(5)
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for n in (1,32,257,1025):
                values = [f32(rng.uniform(-10,10)) for _ in range(n)]
                source, payload = root / "input.f32", root / "payload.fsz2"
                source.write_bytes(struct.pack(f"<{n}f",*values))
                stream = encode_stream(values,0.125); payload.write_bytes(stream)
                args = [str(verifier),str(source),str(payload),"0x3e000000"]
                passed = subprocess.run(args,capture_output=True,text=True)
                self.assertEqual(passed.returncode,0,passed.stdout+passed.stderr)
                for bad in (stream[:-1],stream+b"x", b"BAD!"+stream[4:]):
                    payload.write_bytes(bad)
                    self.assertNotEqual(subprocess.run(args,capture_output=True).returncode,0)


if __name__ == "__main__": unittest.main()
