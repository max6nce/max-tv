"""Build Max-TV-Setup.exe from the Windows distribution ZIP."""
import argparse
import hashlib
import os
import re
import shutil
import subprocess
import tempfile
import urllib.request
import zipfile
from pathlib import Path, PurePosixPath

from sign_android import DIST, PREFIX, ROOT, VERSION, checksum

INNO_VERSION = "6.7.4"
INNO_SHA256 = "a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c"
UNPACKER_VERSION = "ui_2_2_14"
UNPACKER_SHA256 = "078ddb005aa17e669f0b5545980bff92200f7401418174172dca0d75f9e5d8f0"
RUNTIME_DLLS = ("msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll")
PORTABLE = DIST / f"{PREFIX}-windows-x64.zip"


def download_verified(url, destination, expected):
    with urllib.request.urlopen(url, timeout=60) as response, destination.open("wb") as file:
        shutil.copyfileobj(response, file)
    if hashlib.sha256(destination.read_bytes()).hexdigest() != expected:
        raise ValueError(f"Empreinte officielle incorrecte pour {destination.name}")


def compiler():
    tools = ROOT / ".dart_tool/inno-setup"
    tools.mkdir(parents=True, exist_ok=True)
    extracted = tools / f"{INNO_VERSION}-{UNPACKER_VERSION}"
    iscc = extracted / "ISCC.exe"
    if not iscc.is_file():
        name = f"innosetup-{INNO_VERSION}.exe"
        tag = f"is-{INNO_VERSION.replace('.', '_')}"
        url = f"https://github.com/jrsoftware/issrc/releases/download/{tag}/{name}"
        with tempfile.TemporaryDirectory(dir=tools) as work:
            installer = Path(work) / name
            download_verified(url, installer, INNO_SHA256)
            extractor = Path(work) / "innounp.exe"
            download_verified(
                "https://github.com/jrathlev/InnoUnpacker-Windows-GUI/releases/download/"
                f"{UNPACKER_VERSION}/innounp-2.zip",
                Path(work) / "unpacker.zip", UNPACKER_SHA256)
            with zipfile.ZipFile(Path(work) / "unpacker.zip") as archive:
                extractor.write_bytes(archive.read("innounp.exe"))
            unpacked = Path(work) / "unpacked"
            subprocess.run([extractor, "-x", f"-d{unpacked}", installer],
                           check=True, timeout=180, stdout=subprocess.DEVNULL)
            payload = unpacked / "{app}"
            if not (payload / "ISCC.exe").is_file():
                raise FileNotFoundError("Compilateur Inno Setup absent après extraction")
            try:
                payload.rename(extracted)
            except FileExistsError:
                if not iscc.is_file():
                    raise
    if not iscc.is_file():
        raise FileNotFoundError("Compilateur Inno Setup absent après extraction")
    return iscc


def runtime_folder():
    if os.environ.get("VCToolsRedistDir"):
        redist = Path(os.environ["VCToolsRedistDir"])
    else:
        vswhere = Path(os.environ["ProgramFiles(x86)"]) / (
            "Microsoft Visual Studio/Installer/vswhere.exe"
        )
        found = subprocess.check_output(
            [vswhere, "-latest", "-products", "*", "-requires",
             "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
             "-property", "installationPath"], encoding="utf-8"
        ).strip()
        if not found:
            raise FileNotFoundError("Outils Visual Studio x64 introuvables")
        versions = (Path(found) / "VC/Redist/MSVC").glob("*")
        redist = max((path for path in versions if re.fullmatch(r"\d+(?:\.\d+)+", path.name)),
                     key=lambda path: tuple(map(int, path.name.split("."))))
    folders = [folder for folder in (redist / "x64").glob("Microsoft.VC*.CRT")
               if all((folder / dll).is_file() for dll in RUNTIME_DLLS)]
    if len(folders) != 1:
        raise FileNotFoundError("Runtime Visual C++ x64 complet introuvable")
    return folders[0]


def stage_payload(destination, runtime):
    digest = hashlib.sha256(PORTABLE.read_bytes()).hexdigest()
    expected = PORTABLE.with_name(PORTABLE.name + ".sha256").read_text().split()[0]
    if digest != expected:
        raise ValueError("Somme SHA-256 du ZIP Windows incorrecte")
    with zipfile.ZipFile(PORTABLE) as payload:
        names = payload.namelist()
        if any(PurePosixPath(name).is_absolute() or ".." in PurePosixPath(name).parts or
               ":" in name or "\\" in name for name in names):
            raise ValueError("Chemin inattendu dans le ZIP Windows")
        required = {"max_tv.exe", "data/app.so", "data/flutter_assets/AssetManifest.bin",
                    "data/flutter_assets/NOTICES.Z", "flutter_windows.dll", "sqlite3mc.dll",
                    "libmpv-2.dll", "LICENSE", "THIRD-PARTY-NOTICES.txt"}
        if not required.issubset(names) or "d3dcompiler_47.dll" in names:
            raise ValueError("Contenu du ZIP Windows incomplet ou inattendu")
        payload.extractall(destination)
    for dll in RUNTIME_DLLS:
        shutil.copy2(runtime / dll, destination / dll)
    (destination / "MICROSOFT-RUNTIME.txt").write_text(
        "Microsoft Visual C++ Runtime x64 (application-local).\n"
        "Microsoft redistributable files from Visual Studio Build Tools.\n"
        "https://learn.microsoft.com/cpp/windows/redistributing-visual-cpp-files\n",
        encoding="utf-8")


def build(iscc=None):
    if os.name != "nt":
        raise OSError("La compilation de l’installateur nécessite Windows")
    runtime = runtime_folder()
    if iscc is None:
        iscc = compiler()
    version, _, build_number = VERSION.partition("+")
    numbers = f"{version.split('-')[0]}.{build_number}"
    if not re.fullmatch(r"\d+\.\d+\.\d+\.\d+", numbers):
        raise ValueError("Version numérique Windows invalide")
    with tempfile.TemporaryDirectory(dir=DIST) as work:
        stage = Path(work)
        payload = stage / "payload"
        stage_payload(payload, runtime)
        subprocess.run([iscc, f"/DPayloadDir={payload}", f"/DOutputFolder={stage}",
                        f"/DReleaseVersion={version}", f"/DFileVersion={numbers}",
                        ROOT / "windows/installer/Max-TV.iss"], check=True, timeout=180)
        setup = DIST / "Max-TV-Setup.exe"
        (stage / setup.name).replace(setup)
        checksum(setup)
        print(setup)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--iscc", type=Path, help="Compilateur Inno Setup existant")
    build(cli.parse_args().iscc)
