"""Assemble corresponding sources, pinned recipes and notices for both players."""
import io
import tarfile
import zipfile
from pathlib import Path

from native_video import CACHE, LOCK, ROOT, TOOLS, digest, fetch


def omit_test_keys(source):
    # Upstream ships private test identities. Omit only the test suite,
    # leaving all code and build scripts for the linked libraries intact.
    dest = CACHE / "mbedtls-3.4.0-no-tests.tar.gz"
    with tarfile.open(source) as src, tarfile.open(dest, "w:gz") as out:
        for item in src:
            if "tests" in Path(item.name).parts[1:2]:
                continue
            out.addfile(item, src.extractfile(item) if item.isfile() else None)
        note = b"Max TV: omitted upstream tests including sample credentials. Library sources unchanged.\n"
        marker = tarfile.TarInfo("mbedtls-3.4.0/MAX-TV-CHANGES")
        marker.size = len(note)
        out.addfile(marker, io.BytesIO(note))
    return dest


def bundle(dest):
    files = {}
    for name in sorted(LOCK["downloads"].keys() - TOOLS):
        src = fetch(name)
        if name == "mbedtls-3.4.0.tar.gz":
            src = omit_test_keys(src)
        files[src.name] = src
    scripts = ["windows_video.py", "native_video.py", "relink_android.py",
               "video-lock.json", "sign_android.py", "video_sources.py", "android_video.sh"]
    for script in scripts:
        files["tool/" + script] = ROOT / "tool" / script
    for name in ["LICENSE", "docs/native-video.md", "pubspec.yaml"]:
        files[name] = ROOT / name
    for src in (ROOT / "docs/third-party").glob("*.txt"):
        files["docs/third-party/" + src.name] = src
    sums = "".join(f"{digest(src)}  {name}\n" for name, src in sorted(files.items()))
    with zipfile.ZipFile(dest, "x", zipfile.ZIP_STORED) as out:
        for name, src in sorted(files.items()):
            if src.is_symlink() or not src.resolve().is_relative_to(ROOT):
                raise ValueError(name)
            out.write(src, name)
        out.writestr("SHA256SUMS.txt", sums)
    with zipfile.ZipFile(dest) as check:
        if check.testzip() is not None or len(check.namelist()) != len(files) + 1:
            raise ValueError("Invalid source archive")


if __name__ == "__main__":
    bundle(ROOT / "dist/Max-TV-native-sources.zip")
