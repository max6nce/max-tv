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


class IntegrationRunnerTests(unittest.TestCase):
    """Only a launch that never ran a test may be retried."""

    def outcome(self, output, code=1):
        import contextlib
        import io
        import run_integration
        result = type("Result", (), {"stdout": output, "returncode": code})()
        with patch.object(run_integration.subprocess, "run", return_value=result), \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            return run_integration.attempt("device", [])

    def test_passed(self):
        self.assertEqual(self.outcome("00:44 +1: All tests passed!\n", 0), "passed")

    def test_debug_service_never_started_is_retried(self):
        self.assertEqual(self.outcome(
            "Failed to load app_test.dart: Failed to start Dart Development Service\n"
            "##[error]0 tests passed, 1 failed.\n"), "launch-failed")

    def test_no_test_found_is_retried(self):
        self.assertEqual(self.outcome("🎉 0 tests passed.\nNo tests were found.\n", 79), "launch-failed")

    def test_failed_test_is_never_retried(self):
        self.assertEqual(self.outcome("00:10 +0 -1: parcours\nExpected: true\n00:12 +3 -1: Some tests failed.\n"),
                         "failed")

    def test_test_ran_before_launch_failure_is_not_retried(self):
        self.assertEqual(self.outcome("00:20 +1: premier OK\n00:30 +1 -1: deuxième\n3 tests passed, 1 failed.\n"),
                         "failed")

    def test_unknown_failure_is_not_retried(self):
        self.assertEqual(self.outcome("Error: something else\n"), "failed")


class KeyringSessionTests(unittest.TestCase):
    def test_session_never_touches_the_real_keyring(self):
        import prevalidate
        script = (licenses.ROOT / "tool" / "keyring-session.sh").read_text(encoding="utf-8")
        # Throwaway HOME and data home: the real keyring is never read or written.
        self.assertIn('export HOME="$scratch/home"', script)
        self.assertIn('export XDG_DATA_HOME="$HOME/.local/share"', script)
        self.assertIn('export XDG_RUNTIME_DIR="$scratch/xdg"', script)
        # The scratch directory is deleted on exit; exec would drop the trap.
        self.assertIn('trap cleanup EXIT INT TERM', script)
        self.assertNotIn("\nexec dbus-run-session", script)
        # Fresh secret per session, never stored on disk.
        self.assertIn('secret="$(openssl rand -hex 32)"', script)
        self.assertNotIn("KEYRING_SECRET_FILE", script)
        # Build caches keep using the real home so nothing is downloaded again.
        self.assertIn('PUB_CACHE="${PUB_CACHE:-$real_home/.pub-cache}"', script)
        command, env = prevalidate.linux_session("true")
        self.assertEqual(command[-3:], ["bash", "-ec", "true"])
        self.assertTrue(command[1].endswith("keyring-session.sh"))
        self.assertEqual(env, {})
