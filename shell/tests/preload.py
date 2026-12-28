"""Check file selection and advisory ranges without warming the desktop."""
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch


MODULE = runpy.run_path(str(Path(__file__).resolve().parents[2] / "config/shayar/bin/shayar-preload"))
preload = MODULE["preload_files"]


class TestPreload(unittest.TestCase):
    def test_regular_files_only_once(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            f = root / "one"
            f.write_bytes(b"hello")
            (root / "link").symlink_to(f)
            (root / "hard").hardlink_to(f)
            (root / "broken").symlink_to(root / "missing")
            (root / "empty").touch()
            (root / "truncated").write_bytes(b"\x7fELF")
            os.mkfifo(root / "pipe")
            with patch("os.posix_fadvise") as hint:
                self.assertEqual(preload(root.iterdir(), dry_run=True), (1, 5))
                hint.assert_not_called()
                self.assertEqual(preload(root.iterdir()), (1, 5))
                hint.assert_called_once()
                self.assertEqual(hint.call_args.args[1:], (0, 5, os.POSIX_FADV_WILLNEED))

    def test_failure_closes_descriptor(self):
        with patch("os.posix_fadvise", side_effect=OSError) as hint:
            self.assertEqual(preload([Path(__file__)]), (0, 0))
            with self.assertRaises(OSError):
                os.fstat(hint.call_args.args[0])

    @unittest.skipUnless(shutil.which("readelf"), "binutils unavailable")
    def test_elf_ranges(self):
        for name in ("python3", "quickshell", "Hyprland"):
            if not (filename := shutil.which(name)):
                continue
            with self.subTest(binary=name):
                data = subprocess.check_output(["readelf", "-Wl", filename], text=True,
                                               env={**os.environ, "LC_ALL": "C"})
                end = max(int(fields[1], 16) + int(fields[4], 16)
                          for line in data.splitlines() if (fields := line.split()) and fields[0] == "LOAD")
                with open(filename, "rb") as f:
                    self.assertEqual(MODULE["startup_length"](f.fileno(), os.fstat(f.fileno()).st_size), end)

    def test_no_bulk_cache_or_wallpaper_traversal(self):
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ, {"HOME": tmp, "XDG_CONFIG_HOME": tmp}):
            root = Path(tmp)
            for rel in ("shayar/wallpapers/large.png", ".cache/qmlcache/old", "quickshell/caelestia/shell.qml"):
                f = root / rel
                f.parent.mkdir(parents=True)
                f.touch()
            paths = list(MODULE["startup_files"]())
            self.assertIn(root / "quickshell/caelestia/shell.qml", paths)
            self.assertNotIn(root / "shayar/wallpapers/large.png", paths)
            self.assertNotIn(root / ".cache/qmlcache/old", paths)
            self.assertNotIn(Path("/etc/xdg/quickshell/caelestia/shell.qml"), paths)
            self.assertFalse(any("WebEngine" in str(p) for p in paths))


if __name__ == "__main__":
    unittest.main()
