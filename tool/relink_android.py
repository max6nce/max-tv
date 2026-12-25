"""Repackage an unsigned Max TV build with user-supplied native libraries."""
import argparse
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

from sign_android import sdk, validate_unsigned

# ELF class and e_machine, Android little-endian shared objects.
ABIS = {"armeabi-v7a": (1, 40), "arm64-v8a": (2, 183), "x86_64": (2, 62)}


def replacements(folder):
    files = {}
    for abi, (bits, machine) in ABIS.items():
        for name in ("libmpv.so", "libmediakitandroidhelper.so"):
            path = folder / abi / name
            if name != "libmpv.so" and not path.exists():
                continue
            with path.open("rb") as stream:
                header = stream.read(20)
            if (header[:4] != b"\x7fELF" or header[4:6] != bytes([bits, 1]) or
                    header[16:20] != bytes([3, 0, machine, 0])):
                raise ValueError(f"Invalid Android shared library: {abi}/{name}")
            files[f"lib/{abi}/{name}"] = path
    return files


def repack(source, folder, output):
    if output.exists():
        raise FileExistsError(output)
    validate_unsigned(source)
    files = replacements(folder)
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        raw = Path(tmp) / "raw.apk"
        with zipfile.ZipFile(source) as apk, zipfile.ZipFile(raw, "x") as new:
            if len(set(apk.namelist())) != len(apk.namelist()) or not files.keys() <= set(apk.namelist()):
                raise ValueError("Ambiguous or missing APK members")
            for item in apk.infolist():
                data = files[item.filename].read_bytes() if item.filename in files else apk.read(item)
                item.extra = b""  # Recompute the offsets and alignment after replacement.
                new.writestr(item, data)
        aligned = Path(tmp) / "aligned.apk"
        subprocess.run([sdk() / "zipalign", "-P", "16", "4", raw, aligned], check=True)
        validate_unsigned(aligned)
        with zipfile.ZipFile(aligned) as apk:
            if any(apk.read(n) != file.read_bytes() for n, file in files.items()):
                raise ValueError("Replaced libraries did not survive packaging")
        with aligned.open("rb") as src, output.open("xb") as dst:
            shutil.copyfileobj(src, dst)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("unsigned", type=Path)
    cli.add_argument("library_dir", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    repack(args.unsigned, args.library_dir, args.output)
