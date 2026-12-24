#!/usr/bin/env python3
"""Unit tests for scripts/qemu-screen-check.py."""
from __future__ import annotations
import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("qemu_screen_check", ROOT / "scripts" / "qemu-screen-check.py")
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("Unable to load qemu-screen-check.py")
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)

def make_ppm(width: int, height: int, pixels: bytes, *, comments: bool = False) -> bytes:
    header = (f"P6\r\n# QEMU screen fixture\r\n{width} {height}\r\n255\r\n" if comments
              else f"P6\n{width} {height}\n255\n").encode()
    return header + pixels

class QemuScreenCheckTests(unittest.TestCase):
    def test_black_frame_with_only_cursor_is_not_visible_desktop(self) -> None:
        pixels = bytes((0, 0, 0)) * 9990 + bytes((255, 255, 255)) * 10
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "black-with-cursor.ppm"
            path.write_bytes(make_ppm(100, 100, pixels))
            result = MODULE.analyze_ppm(path)
        self.assertFalse(result["visible"])
        self.assertLess(result["visible_ratio"], 0.01)

    def test_visible_desktop_pixels_pass(self) -> None:
        pixels = bytes((0, 0, 0)) * 7000 + bytes((45, 90, 160)) * 3000
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "desktop.ppm"
            path.write_bytes(make_ppm(100, 100, pixels, comments=True))
            result = MODULE.analyze_ppm(path)
        self.assertTrue(result["visible"])
        self.assertEqual(result["visible_pixels"], 3000)

    def test_bottom_panel_without_center_content_is_not_visible_desktop(self) -> None:
        # A KDE panel can exceed 1% of the whole screen while the desktop remains black.
        pixels = bytes((0, 0, 0)) * (100 * 90) + bytes((35, 70, 110)) * (100 * 10)
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "panel-only.ppm"
            path.write_bytes(make_ppm(100, 100, pixels))
            result = MODULE.analyze_ppm(path)
        self.assertGreater(result["visible_ratio"], 0.01)
        self.assertEqual(result["center_visible_ratio"], 0.0)
        self.assertFalse(result["visible"])

    def test_malformed_raster_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "truncated.ppm"
            path.write_bytes(make_ppm(10, 10, bytes((0, 0, 0)) * 12))
            with self.assertRaises(ValueError):
                MODULE.analyze_ppm(path)

if __name__ == "__main__":
    unittest.main()
