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

def analyze_ppm(
    path: Path,
    *,
    threshold: int = 16,
    minimum_visible_ratio: float = 0.01,
    minimum_center_visible_ratio: float = 0.01,
) -> dict[str, object]:
    if not 0 <= threshold <= 255:
        raise ValueError("threshold must be between 0 and 255")
    if not 0.0 <= minimum_visible_ratio <= 1.0:
        raise ValueError("minimum_visible_ratio must be between 0 and 1")
    if not 0.0 <= minimum_center_visible_ratio <= 1.0:
        raise ValueError("minimum_center_visible_ratio must be between 0 and 1")

    data = path.read_bytes()
    width, height, raster_offset = _ppm_header(data)
    raster = memoryview(data)[raster_offset:]
    expected = width * height * 3
    if len(raster) != expected:
        raise ValueError(f"PPM raster has {len(raster)} bytes; expected {expected}")

    center_left = width // 10
    center_right = width - center_left
    center_top = height // 10
    center_bottom = height - center_top
    center_total_pixels = (center_right - center_left) * (center_bottom - center_top)

    visible_pixels = 0
    center_visible_pixels = 0
    for index in range(0, expected, 3):
        if max(raster[index], raster[index + 1], raster[index + 2]) > threshold:
            visible_pixels += 1
            pixel_index = index // 3
            x = pixel_index % width
            y = pixel_index // width
            if center_left <= x < center_right and center_top <= y < center_bottom:
                center_visible_pixels += 1

    total_pixels = width * height
    visible_ratio = visible_pixels / total_pixels
    center_visible_ratio = center_visible_pixels / center_total_pixels
    global_visible = visible_ratio >= minimum_visible_ratio
    center_visible = center_visible_ratio >= minimum_center_visible_ratio

    return {
        "file": str(path),
        "format": "P6",
        "width": width,
        "height": height,
        "total_pixels": total_pixels,
        "visible_pixels": visible_pixels,
        "visible_ratio": visible_ratio,
        "minimum_visible_ratio": minimum_visible_ratio,
        "center_region": {
            "left": center_left,
            "top": center_top,
            "width": center_right - center_left,
            "height": center_bottom - center_top,
        },
        "center_total_pixels": center_total_pixels,
        "center_visible_pixels": center_visible_pixels,
        "center_visible_ratio": center_visible_ratio,
        "minimum_center_visible_ratio": minimum_center_visible_ratio,
        "global_visible": global_visible,
        "center_visible": center_visible,
        "visible": global_visible and center_visible,
    }

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ppm", type=Path)
    parser.add_argument("--threshold", type=int, default=16)
    parser.add_argument("--minimum-visible-ratio", type=float, default=0.01)
    parser.add_argument("--minimum-center-visible-ratio", type=float, default=0.01)
    args = parser.parse_args()
    try:
        result = analyze_ppm(
            args.ppm,
            threshold=args.threshold,
            minimum_visible_ratio=args.minimum_visible_ratio,
            minimum_center_visible_ratio=args.minimum_center_visible_ratio,
        )
    except (OSError, ValueError) as exc:
        print(json.dumps({"file": str(args.ppm), "visible": False, "error": str(exc)}, sort_keys=True))
        return 2
    print(json.dumps(result, sort_keys=True))
    return 0 if result["visible"] else 1

if __name__ == "__main__":
    sys.exit(main())
