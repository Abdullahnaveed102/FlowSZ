"""FlowSZ reference compression and decompression."""
from .codec import encode_stream, decode_stream, encode_with_stats

__all__ = ["encode_stream", "decode_stream", "encode_with_stats"]
