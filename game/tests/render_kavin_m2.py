"""Convert actual Icarus framebuffer dumps into PNGs (Python standard library)."""

from pathlib import Path
import struct
import zlib


def chunk(kind, data):
    return (
        struct.pack(">I", len(data))
        + kind
        + data
        + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    )


def render(source, scale=4):
    pixels = [int(value, 16) for value in source.read_text().split()]
    if len(pixels) != 160 * 120 or any(value > 511 for value in pixels):
        raise ValueError(f"Invalid 160x120, nine-bit framebuffer: {source}")
    rows = bytearray()
    for y in range(120):
        row = bytearray(b"\x00")  # PNG filter: none.
        for value in pixels[y * 160 : (y + 1) * 160]:
            rgb = bytes(round(((value >> shift) & 7) * 255 / 7) for shift in (6, 3, 0))
            row.extend(rgb * scale)
        rows.extend(row * scale)
    header = struct.pack(">IIBBBBB", 160 * scale, 120 * scale, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", header)
    png += chunk(b"IDAT", zlib.compress(bytes(rows)))
    png += chunk(b"IEND", b"")
    destination = source.with_suffix(".png")
    destination.write_bytes(png)
    print(destination)


if __name__ == "__main__":
    sources = sorted((Path(__file__).resolve().parents[1] / ".build").glob("m2_*.hex"))
    if not sources:
        raise SystemExit("No captures found. Run make -C game kavin-m2 first.")
    for source in sources:
        render(source)
