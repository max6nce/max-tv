"""Run the same checks as .github/workflows/beta.yml before pushing.

Stages mirror the workflow so a green run here means a green CI run:

  quick     format, licenses, tool tests, analyze, unit tests (no build)
  targeted  the stage that failed on a given platform
  full      quick + targeted + release build + archive checks

Examples:
  python tool/prevalidate.py quick
  python tool/prevalidate.py full --target windows
  python tool/prevalidate.py targeted --target linux
  python tool/prevalidate.py targeted --target android --device emulator-5554

Builds and integration tests stay incremental: Flutter and Gradle caches are
reused, and the Windows video DLLs are only rebuilt when their lock changes.
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FLUTTER_VERSION = "3.50.4"

STAGES = {"quick", "targeted", "full"}
TARGETS = {"android", "windows", "linux"}


def sdk_tool(name):
    """Resolve a Flutter SDK launcher.

    On Windows both ship as .bat wrappers that re-search PATH for the inner
    command, so system32/format.COM can shadow the SDK. Prefer the real
    executables from the SDK bin and Dart SDK cache.
    """
    which = shutil.which(name)
    if not which:
        return name
    if sys.platform != "win32":
        return which
    bin_dir = Path(which).parent
    dart_sdk = bin_dir / "cache" / "dart-sdk" / "bin"
    if name == "dart" and (dart_sdk / "dart.exe").exists():
        return str(dart_sdk / "dart.exe")
    if (bin_dir / f"{name}.exe").exists():
        return str(bin_dir / f"{name}.exe")
    return which


def run(name, command, *, shell=False, check=True, env=None):
    print(f"\n==> {name}", flush=True)
    merged = dict(os.environ, FLUTTER_SUPPRESS_ANALYTICS="true",
                  DART_SUPPRESS_ANALYTICS="true", PYTHONUTF8="1")
    merged.update(env or {})
    command = [str(c) for c in command]
    command = [sdk_tool(c) if c in {"flutter", "dart"} else c for c in command]
    print(f"    {command}", flush=True)
    result = subprocess.run(command, cwd=ROOT, shell=shell, env=merged)
    if check and result.returncode != 0:
        print(f"\n[ÉCHEC] {name} (code {result.returncode})", file=sys.stderr)
        sys.exit(result.returncode)
    return result.returncode


def flutter(*args, check=True):
    return run("flutter " + " ".join(args), ["flutter", *args], check=check)


def host_target():
    if sys.platform == "win32":
        return "windows"
    if sys.platform.startswith("linux"):
        return "linux"
    raise SystemExit(f"Plateforme hôte non prise en charge : {sys.platform}")


def check_flutter_version():
    launcher = sdk_tool("flutter")
    out = subprocess.check_output([launcher, "--version", "--machine"],
                                  cwd=ROOT, text=True, encoding="utf-8")
    for line in out.splitlines():
        if '"frameworkVersion"' in line:
            version = line.split('"')[3]
            if version != FLUTTER_VERSION:
                raise SystemExit(
                    f"Flutter {version} détecté, la CI utilise {FLUTTER_VERSION}.")
            return
    raise SystemExit("Version de Flutter introuvable.")


def quick():
    check_flutter_version()
    flutter("pub", "get", "--enforce-lockfile")
    run("Inventaire des licences", [sys.executable, "tool/licenses.py"])
    run("Tests des outils de distribution",
        [sys.executable, "-m", "unittest", "discover", "-s", "tool", "-p", "test_*.py"])
    run("Formatage", ["dart", "format", "--output=none", "--set-exit-if-changed",
                      "lib", "test", "integration_test", "test_driver"])
    flutter("analyze", "--no-pub")
    flutter("test", "--no-pub")


def linux_session(command):
    """Ephemeral keyring session shared with the workflow (see keyring-session.sh).

    Returns the command and the environment to run it with. The job-wide
    secret lets a later session reopen the keyring an earlier one created,
    instead of blocking on a prompt that cannot be answered headless.
    """
    env = {"KEYRING_SECRET_FILE": os.environ.get("KEYRING_SECRET_FILE")
           or str(ROOT / "build" / ".keyring-secret")}
    Path(env["KEYRING_SECRET_FILE"]).parent.mkdir(parents=True, exist_ok=True)
    return ["bash", str(ROOT / "tool" / "keyring-session.sh"), "bash", "-ec", command], env


def targeted_linux(device=None):
    flutter("build", "linux", "--debug")
    command, env = linux_session("python3 tool/run_integration.py linux")
    run("Parcours du catalogue sous Xvfb avec coffre éphémère", command, env=env)


def targeted_windows(device=None):
    ensure_windows_video()
    run("Parcours du catalogue sous Windows",
        [sys.executable, "tool/run_integration.py", "windows"])


def ensure_windows_video():
    """Make sure the Release folder ships the DLLs built from the reviewed sources.

    tool/windows_video.py stages them in .dart_tool/video/runtime with their
    digests. A Flutter rebuild can silently swap in an older lot (for example
    one predating the HLS track fix), so the folder is compared to the digests
    and restored from the staged copies. The sources are only rebuilt when no
    staged lot exists at all.
    """
    cache = ROOT / ".dart_tool" / "video"
    manifest = cache / "runtime.json"
    release = ROOT / "build/windows/x64/runner/Release"
    if not manifest.exists():
        run("Compiler les DLL vidéo x64 à partir des sources vérifiées",
            [sys.executable, "tool/windows_video.py"])
    records = json.loads(manifest.read_text(encoding="utf-8"))
    for name, digest in records.items():
        staged = cache / "runtime" / name
        current = release / name
        if hashlib.sha256(staged.read_bytes()).hexdigest() != digest:
            raise SystemExit(f"DLL {name} du lot vérifié ne correspond pas à runtime.json.")
        if not current.exists() or hashlib.sha256(current.read_bytes()).hexdigest() != digest:
            if current.exists():
                print(f"\n    {name} : version non vérifiée remplacée par le lot des sources vérifiées")
            current.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(staged, current)
    print(f"\n==> DLL vidéo Windows vérifiées ({len(records)})")


def targeted_android(device=None):
    device = device or os.environ.get("ANDROID_DEVICE", "emulator-5554")
    run("Parcours M3U et Xtream sur émulateur",
        [sys.executable, "tool/run_integration.py", device])


def full(target, device):
    if target == "android":
        flutter("build", "apk", "--release",
                "--target-platform", "android-arm,android-arm64,android-x64")
        run("Modules Release Android",
            [str(ROOT / "android" / ("gradlew.bat" if sys.platform == "win32" else "gradlew")),
             "-p", "android", ":app:releaseModules"])
    elif target == "windows":
        flutter("build", "windows", "--release")
    elif target == "linux":
        flutter("build", "linux", "--release")


def archive(target):
    run("Fichiers de distribution", [sys.executable, "tool/distribute.py", target])
    if target == "windows":
        run("Générer Max-TV-Setup.exe", [sys.executable, "tool/windows_setup.py"])
        run("Installer, démarrer et désinstaller",
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
             "-File", "tool/test_windows_setup.ps1"])
    elif target == "linux":
        check_linux_archive()
    elif target == "android":
        run("Essai de signature avec un certificat jetable",
            [sys.executable, "tool/sign_android.py", "--self-test"])


def check_linux_archive():
    script = '''
set -e
folder=$(mktemp -d)
tar -xzf dist/*-linux-x64.tar.gz -C "$folder" --strip-components=1
test -x "$folder/max_tv"
test -z "$(find "$folder/lib" -iname 'libmpv.so*' -o -iname 'libavcodec*.so*' | grep -v '_plugin.so' || true)"
ldd "$folder/max_tv" | tee "$folder/dependencies"
if grep -q 'not found' "$folder/dependencies"; then exit 1; fi
echo "Archive Linux vérifiée : $folder"
echo "$folder" > dist/.linux-bundle
'''
    run("Vérifier l’archive Linux", ["bash", "-ec", script])
    bundle = (ROOT / "dist" / ".linux-bundle").read_text(encoding="utf-8").strip()
    command, env = linux_session(f'"{bundle}/max_tv" & pid=$!; sleep 7; kill -0 "$pid"; kill "$pid"')
    run("Démarrage de l’archive extraite", command, env=env)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("stage", choices=sorted(STAGES))
    parser.add_argument("--target", choices=sorted(TARGETS), default=host_target())
    parser.add_argument("--device", help="Appareil Android pour le parcours d’intégration")
    args = parser.parse_args()

    if args.stage in {"quick", "full"}:
        quick()
    if args.stage in {"targeted", "full"}:
        globals()[f"targeted_{args.target}"](args.device)
    if args.stage == "full":
        full(args.target, args.device)
        archive(args.target)
    run("Verrouillage des dépendances", ["git", "diff", "--exit-code", "--", "pubspec.lock"])
    print("\nPrévalidation réussie.")


if __name__ == "__main__":
    main()
