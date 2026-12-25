"""Assemble local beta files without publishing or using signing material."""
import argparse
import io
import json
import re
import shutil
import subprocess
import tarfile
import tempfile
import zipfile
from pathlib import Path

import licenses
import native_video
from sign_android import DIST, PREFIX, ROOT, UNSIGNED, checksum, validate_unsigned

DESKTOP = {
    "windows": ROOT / "build/windows/x64/runner/Release",
    "linux": ROOT / "build/linux/x64/release/bundle",
}
SOURCE_DIRS = {".github", "android", "assets", "docs", "integration_test", "lib",
               "linux","fastlane", "test", "test_driver", "tool", "windows"}
SOURCE_FILES = {".gitignore", ".gitattributes", ".metadata", "analysis_options.yaml", "l10n.yaml", "pubspec.yaml",
                "pubspec.lock", "README.md", "README.fr.md", "LICENSE", "CHANGELOG.md",
                "CONTRIBUTING.md", "SECURITY.md", "PRIVACY.md"}
FORBIDDEN = {".jks", ".keystore", ".p12", ".pfx", ".pem", ".key", ".pk8", ".sqlite",
             ".apk", ".aab", ".idsig", ".log", ".pyc", ".zip", ".db", ".salive"}


def require_safe(path):
    if (path.is_symlink() or path.suffix.lower() in FORBIDDEN or
            path.name.lower() in {"key.properties", "local.properties", "keystore.properties",
                                  "signing.properties", "google-services.json"} or
            path.name.lower().startswith(".env") or not path.resolve().is_relative_to(ROOT)):
        raise ValueError(f"Fichier exclu de la distribution {path.name}")
    if path.suffix.lower() not in {".dll", ".so", ".exe", ".png", ".ico", ".bin", ".dat"}:
        if re.search(rb"-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----", path.read_bytes()):
            raise ValueError(f"Clé privée détectée dans {path.name}")


def sources():
    # Also supports an uncommitted local working tree. Never enumerate ignored
    # directories, generated SDK artifacts or credentials.
    names = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=ROOT).decode().split("\0")
    result = {}
    for name in sorted(set(names) - {""}):
        if name not in SOURCE_FILES and name.split("/", 1)[0] not in SOURCE_DIRS:
            continue
        path = ROOT / name
        require_safe(path)
        result[name] = path
    for name in SOURCE_FILES | {"lib/main.dart", "tool/distribute.py",
                                 ".github/workflows/beta.yml"}:
        if name not in result:
            raise ValueError(f"Source manquante {name}")
    return result


def notices(text):
    files = {"LICENSE": ROOT / "LICENSE", "CHANGELOG.md": ROOT / "CHANGELOG.md",
             "THIRD-PARTY-NOTICES.txt": text.encode(),
             "docs/distribution.md": ROOT / "docs/distribution.md",
             "docs/native-video.md": ROOT / "docs/native-video.md",
             "tool/video-lock.json": ROOT / "tool/video-lock.json"}
    for pattern in ["licenses-*.tsv", "third-party/*.txt"]:
        for path in sorted(licenses.DOCS.glob(pattern)):
            require_safe(path)
            files[path.relative_to(ROOT).as_posix()] = path
    for name in ["sqlite3mc", "android-mpv", "windows-mpv", "LGPL-2.1",
                 "LGPL-3.0", "GPL-2.0", "Apache-2.0", "angle", "hls.js", "native-video",
                 "llvm", "mingw", "ffmpeg-windows", "ffmpeg-android", "zlib"]:
        if f"docs/third-party/{name}.txt" not in files:
            raise ValueError(f"Notice manquante pour {name}")
    # Include the actual unmodified MPL source used by the Linux plugin.
    dbus = licenses.package_roots()[0]["dbus"]
    for path in sorted(dbus.rglob("*")):
        if path.is_file() and (path.name in {"LICENSE", "pubspec.yaml", "README.md"}
                               or path.suffix == ".dart"):
            if path.is_symlink() or not path.resolve().is_relative_to(dbus.resolve()):
                raise ValueError("Source dbus non locale")
            files["sources/dbus/" + path.relative_to(dbus).as_posix()] = path
    return files


def desktop(target):
    folder = DESKTOP[target]
    windows = target == "windows"
    required = (["max_tv.exe", "data/app.so", "flutter_windows.dll", "sqlite3mc.dll",
                 "libmpv-2.dll"] if windows else
                ["max_tv", "lib/libapp.so", "lib/libflutter_linux_gtk.so", "lib/libsqlite3mc.so"])
    files = {}
    for path in sorted(folder.rglob("*")):
        if not path.is_file():
            continue
        name = path.relative_to(folder).as_posix()
        if name in {"native_assets.json", "lib/native_assets.json"}:
            continue  # Local Flutter test loader contains absolute host paths.
        if windows and path.name.lower() in native_video.EXCLUDED:
            continue  # Legacy outputs can persist in an incremental build.
        require_safe(path)
        if not name.startswith("data/"):
            if windows and name != "max_tv.exe" and not name.endswith(".dll"):
                raise ValueError(f"Fichier Windows inattendu {name}")
            if not windows and name != "max_tv" and not name.startswith("lib/"):
                raise ValueError(f"Fichier Linux inattendu {name}")
        files[name] = path
    for name in required + ["data/flutter_assets/NOTICES.Z"]:
        if name not in files:
            raise ValueError(f"Fichier manquant {name}")
    manifest = files["data/flutter_assets/NativeAssetsManifest.json"]
    bindings = json.loads(manifest.read_text(encoding="utf-8"))["native-assets"]
    paths = [asset[1] for libs in bindings.values() for asset in libs.values()
             if len(asset) == 2 and asset[0] == "absolute"]
    if not paths or any("/" in p or "\\" in p or ":" in p for p in paths):
        raise ValueError("Le manifeste natif ne doit contenir aucun chemin de la machine")
    if ("sqlite3mc.dll" if windows else "libsqlite3mc.so") not in paths:
        raise ValueError("Le manifeste ne référence pas la bibliothèque SQLite chiffrée")
    if windows:
        native_video.verify_windows(files)
    return files


def archive(path, files):
    if path.suffix == ".zip":
        with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as out:
            for name, value in files.items():
                if isinstance(value, bytes):
                    out.writestr(name, value)
                else:
                    out.write(value, name)
        with zipfile.ZipFile(path) as check:
            if check.testzip() is not None:
                raise ValueError("Échec du contrôle ZIP")
    else:
        with tarfile.open(path, "w:gz") as out:
            for name, value in files.items():
                full = f"{PREFIX}/{name}"
                if isinstance(value, bytes):
                    info = tarfile.TarInfo(full)
                    info.size = len(value)
                    out.addfile(info, io.BytesIO(value))
                else:
                    out.add(value, arcname=full, recursive=False)
        with tarfile.open(path) as check:
            if not check.getmember(f"{PREFIX}/max_tv").mode & 0o111:
                raise ValueError("Le lanceur Linux doit être exécutable")


def prepare(target):
    inventory, text = licenses.dart()
    licenses.check("dart", inventory)
    DIST.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=DIST) as tmp:
        stage = Path(tmp)
        if target == "source":
            archive(stage / f"{PREFIX}-source.zip", sources())
        elif target == "android":
            licenses.check("android", licenses.android())
            apk = stage / UNSIGNED.name
            shutil.copyfile(ROOT / "build/app/outputs/flutter-apk/app-release.apk", apk)
            validate_unsigned(apk)
            native_video.verify_android(apk)
            archive(stage / f"{PREFIX}-android-notices.zip", notices(text))
        else:
            extension = "zip" if target == "windows" else "tar.gz"
            archive(stage / f"{PREFIX}-{target}-x64.{extension}",
                    desktop(target) | notices(text))
        for file in sorted(stage.iterdir()):
            destination = DIST / file.name
            file.replace(destination)
            checksum(destination)
            print(destination.name)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("target", choices=["source", "android", "linux", "windows"])
    prepare(cli.parse_args().target)
