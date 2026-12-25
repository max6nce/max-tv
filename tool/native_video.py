"""Lock and verify the externally built native video components of Max TV."""
import hashlib
import json
import re
import shutil
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / ".dart_tool/video"
LOCK = json.loads((ROOT / "tool/video-lock.json").read_text(encoding="utf-8"))
WINDOWS = (
    "libmpv-2.dll", "avcodec-62.dll", "avfilter-11.dll", "avformat-62.dll",
    "avutil-60.dll", "swresample-6.dll", "swscale-9.dll", "libass-9.dll",
    "libfribidi-0.dll", "libfreetype-6.dll", "libharfbuzz-0.dll", "libplacebo-387.dll",
)
TOOLS = {"bin/make.exe", "toolchain.zip", "nasm.zip"}
EXCLUDED = {"vk_swiftshader.dll", "vulkan-1.dll", "zlib.dll", "d3dcompiler_47.dll"}


def digest(file):
    with file.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def fetch(name):
    entry = LOCK["downloads"][name]
    dest = CACHE / name
    dest.parent.mkdir(parents=True, exist_ok=True)
    if not dest.exists():
        with tempfile.TemporaryDirectory(dir=CACHE) as work:
            part = Path(work) / "download"
            with urllib.request.urlopen(entry["url"], timeout=180) as src, part.open("wb") as out:
                shutil.copyfileobj(src, out)
            if digest(part) != entry["sha256"]:
                raise ValueError(f"Unexpected download for {name}")
            part.replace(dest)
    if digest(dest) != entry["sha256"]:
        raise ValueError(f"Unexpected SHA-256 for {name}")
    return dest


def verify_android(path):
    with zipfile.ZipFile(path) as apk:
        names = [name for name in apk.namelist() if name.startswith("lib/") and name.endswith(".so")]
        expected = set()
        for abi, entries in LOCK["android"].items():
            for lib, sha in entries.items():
                if lib == "jar":
                    continue
                name = f"lib/{abi}/{lib}"
                expected.add(name)
                if hashlib.sha256(apk.read(name)).hexdigest() != sha:
                    raise ValueError(f"Unreviewed native Android library {name}")
            for lib in ("app", "flutter", "sqlite3mc", "dartjni"):
                expected.add(f"lib/{abi}/lib{lib}.so")
        if sorted(names) != sorted(expected):
            raise ValueError("Unexpected Android native inventory")


def verify_windows(files):
    built = CACHE / "runtime"
    hashes = json.loads((CACHE / "runtime.json").read_text(encoding="utf-8"))
    if set(hashes) != set(WINDOWS):
        raise ValueError("Run python tool/windows_video.py before packaging")
    expected = set(WINDOWS) | set(LOCK["angle"]) | {
        "flutter_windows.dll", "sqlite3mc.dll", "dartjni.dll", "flutter_secure_storage_windows_plugin.dll",
        "file_selector_windows_plugin.dll", "media_kit_libs_windows_video_plugin.dll",
        "media_kit_video_plugin.dll",
    }
    if {n for n in files if n.lower().endswith(".dll")} != expected:
        raise ValueError("Unexpected Windows DLL inventory")
    for name, sha in (hashes | LOCK["angle"]).items():
        if digest(files[name]) != sha or (name in hashes and digest(built / name) != sha):
            raise ValueError(f"Unreviewed Windows DLL {name}")
        data = files[name].read_bytes().lower()
        if re.search(rb"[a-z]:[\\/]users[\\/]", data.replace(b"\0", b"")):
            raise ValueError(f"Personal build path in {name}")
