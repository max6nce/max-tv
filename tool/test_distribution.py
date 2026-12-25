import hashlib
import os
import tarfile
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

import distribute
import licenses
import native_video
import relink_android
import sign_android


class ReleaseTests(unittest.TestCase):
    def test_android_replacement_abis(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            for abi, (bits, machine) in relink_android.ABIS.items():
                folder = root / abi
                folder.mkdir()
                (folder / "libmpv.so").write_bytes(
                    b"\x7fELF" + bytes([bits, 1]) + bytes(10) + bytes([3, 0, machine, 0]))
            self.assertEqual(len(relink_android.replacements(root)), 3)
            (root / "arm64-v8a/libmpv.so").write_bytes((root / "x86_64/libmpv.so").read_bytes())
            with self.assertRaises(ValueError):
                relink_android.replacements(root)

    def test_android_rejects_unreviewed_video(self):
        with tempfile.TemporaryDirectory() as work:
            apk = Path(work) / "fake.apk"
            with zipfile.ZipFile(apk, "w") as archive:
                archive.writestr("lib/arm64-v8a/libmediakitandroidhelper.so", b"unreviewed")
            with self.assertRaises(ValueError):
                native_video.verify_android(apk)

    def test_windows_rejects_old_bundle(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            (root / "runtime.json").write_text("{}")
            with patch.object(native_video, "CACHE", root), self.assertRaises(ValueError):
                native_video.verify_windows({"libmpv-2.dll": root / "legacy.dll"})

    def test_identity(self):
        digest = "ab" * 32
        line = f"Signer #1 certificate SHA-256 digest: {digest}"
        for newline in ["\r\n", "\n"]:
            sign_android.check_identity(line + newline, ":".join(["AB"] * 32))
        for report in ["", line + "\n" + line, line.replace("ab", "cd"),
                       "Signer #1 certificate DN: CN=Android Debug\n" + line]:
            with self.assertRaises(ValueError):
                sign_android.check_identity(report, digest)

    def test_reject_repository_key_and_debug_key(self):
        with self.assertRaises(ValueError):
            sign_android.external_store(sign_android.ROOT / "pubspec.yaml")
        with tempfile.TemporaryDirectory() as work:
            path = Path(work) / "debug.keystore"
            path.touch()
            with self.assertRaises(ValueError):
                sign_android.external_store(path)

    def test_sensitive_files_excluded(self):
        for name in ["key.properties", "signing.properties", "local.properties", ".env.prod",
                     "key.JKS", "cert.P12", "key.pem", "private.keystore", "signed.apk"]:
            with self.assertRaises(ValueError):
                distribute.require_safe(distribute.ROOT / name)
        with tempfile.TemporaryDirectory(dir=licenses.CACHE) as work:
            disguised = Path(work) / "readme.md"
            disguised.write_text("-----BEGIN " + "PRIVATE KEY-----")
            with self.assertRaises(ValueError):
                distribute.require_safe(disguised)

    def test_unreviewed_licenses(self):
        with self.assertRaises(ValueError):
            licenses.identify("new", "All rights reserved")
        with self.assertRaises(ValueError):
            licenses.check("dart", "changed")

    def test_checksum(self):
        with tempfile.TemporaryDirectory() as work:
            file = Path(work) / "file.zip"
            file.write_bytes(b"fixture")
            sign_android.checksum(file)
            expected = hashlib.sha256(b"fixture").hexdigest()
            self.assertEqual((Path(work) / "file.zip.sha256").read_text(),
                             expected + "  file.zip\n")

    @unittest.skipIf(os.name == "nt", "Modes POSIX")
    def test_linux_executable(self):
        with tempfile.TemporaryDirectory(dir=licenses.CACHE) as work:
            folder = Path(work)
            for name in ["max_tv", "lib/libapp.so", "lib/libflutter_linux_gtk.so",
                         "lib/libsqlite3mc.so", "data/flutter_assets/NOTICES.Z"]:
                file = folder / name
                file.parent.mkdir(parents=True, exist_ok=True)
                file.touch()
            (folder / "max_tv").chmod(0o755)
            (folder / "data/flutter_assets/NativeAssetsManifest.json").write_text(
                '{"native-assets":{"linux_x64":{"sqlite":["absolute","libsqlite3mc.so"]}}}')
            (folder / "lib/native_assets.json").write_text("private build paths")
            bundle = folder / "test.tar.gz"
            with patch.dict(distribute.DESKTOP, linux=folder):
                distribute.archive(bundle, distribute.desktop("linux"))
            with tarfile.open(bundle) as archive:
                self.assertEqual(archive.getmember(f"{distribute.PREFIX}/max_tv").mode, 0o755)
                self.assertNotIn(f"{distribute.PREFIX}/lib/native_assets.json", archive.getnames())
