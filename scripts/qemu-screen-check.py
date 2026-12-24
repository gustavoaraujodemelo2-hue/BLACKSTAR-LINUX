#!/usr/bin/env python3
"""Check that a QEMU PPM capture contains meaningful visible framebuffer content."""
from __future__ import annotations
import argparse
import json
from pathlib import Path
import sys

_WHITESPACE = b" \t\r\n\v\f"

def _ppm_header(data: bytes) -> tuple[int, int, int]:
    offset = 0
    tokens: list[bytes] = []
    while len(tokens) < 4:
        while offset < len(data):
            byte = data[offset]
            if byte in _WHITESPACE:
                offset += 1
                continue
            if byte == ord("#"):
                newline = data.find(b"\n", offset)
                if newline < 0:
                    raise ValueError("unterminated PPM comment")
                offset = newline + 1
                continue
            break
        start = offset
        while offset < len(data) and data[offset] not in _WHITESPACE and data[offset] != ord("#"):
            offset += 1
        if start == offset:
            raise ValueError("incomplete PPM header")
        tokens.append(data[start:offset])
    if tokens[0] != b"P6":
        raise ValueError("only binary P6 PPM files are supported")
    try:
        width, height, maximum = (int(token) for token in tokens[1:])
    except ValueError as exc:
        raise ValueError("invalid numeric PPM header") from exc
    if width <= 0 or height <= 0 or maximum != 255:
        raise ValueError("invalid PPM dimensions or unsupported maxval")
    if offset >= len(data) or data[offset] not in _WHITESPACE:
        raise ValueError("missing PPM raster separator")
    if data[offset:offset + 2] == b"\r\n":
        offset += 2
    else:
        offset += 1
    return width, height, offset

def analyze_ppm(path: Path, *, threshold: int = 16, minimum_visible_ratio: float = 0.01) -> dict[str, object]:
    data = path.read_bytes()
    width, height, raster_offset = _ppm_header(data)
    raster = memoryview(data)[raster_offset:]
    expected = width * height * 3
    if len(raster) != expected:
        raise ValueError(f"PPM raster has {len(raster)} bytes; expected {expected}")
    visible_pixels = 0
    for index in range(0, expected, 3):
        if max(raster[index], raster[index + 1], raster[index + 2]) > threshold:
            visible_pixels += 1
    total_pixels = width * height
    ratio = visible_pixels / total_pixels
    return {
        "file": str(path), "format": "P6", "width": width, "height": height,
        "total_pixels": total_pixels, "visible_pixels": visible_pixels,
        "visible_ratio": ratio, "minimum_visible_ratio": minimum_visible_ratio,
        "visible": ratio >= minimum_visible_ratio,
    }

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ppm", type=Path)
    parser.add_argument("--threshold", type=int, default=16)
    parser.add_argument("--minimum-visible-ratio", type=float, default=0.01)
    args = parser.parse_args()
    try:
        result = analyze_ppm(args.ppm, threshold=args.threshold, minimum_visible_ratio=args.minimum_visible_ratio)
    except (OSError, ValueError) as exc:
        print(json.dumps({"file": str(args.ppm), "visible": False, "error": str(exc)}, sort_keys=True))
        return 2
    print(json.dumps(result, sort_keys=True))
    return 0 if result["visible"] else 1

if __name__ == "__main__":
    sys.exit(main())
