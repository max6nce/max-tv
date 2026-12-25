"""Sign an already packaged Max TV APK locally. Never give Gradle a key."""
import argparse
import getpass
import hashlib
import os
import re
import secrets
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"
VERSION = re.search(r"^version: ([0-9A-Za-z.+-]+)$",
                    (ROOT / "pubspec.yaml").read_text(encoding="utf-8"), re.M)[1]
PREFIX = f"Max-TV-{VERSION}"
UNSIGNED = DIST / f"{PREFIX}-android-unsigned.apk"
SIGNED = DIST / f"{PREFIX}-android-signed.apk"


def jdk(name):
    if "JAVA_HOME" in os.environ:
        return str(Path(os.environ["JAVA_HOME"]) / "bin" / name)
    return name


def sdk():
    root = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    if not root:
        raise ValueError("Définir ANDROID_HOME avant la vérification")
    return Path(root) / "build-tools" / "36.0.0"


def signer(*args, data=None, check=True):
    return subprocess.run([jdk("java"), "-jar", sdk() / "lib/apksigner.jar", *args],
                          input=data, capture_output=True, check=check)


def checksum(path):
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    path.with_name(path.name + ".sha256").write_text(
        f"{digest}  {path.name}\n", encoding="ascii", newline="\n")


def validate_unsigned(path):
    subprocess.run([sdk() / "zipalign", "-c", "-P", "16", "4", path], check=True)
    info = subprocess.check_output([sdk() / "aapt", "dump", "badging", path]).decode()
    version, code = VERSION.split("+")
    header = f"package: name='org.maxtv.max_tv' versionCode='{code}' versionName='{version}'"
    if not info.startswith(header) or "application-debuggable" in info:
        raise ValueError("Cet APK ne correspond pas à la version Release de Max TV")
    manifest = subprocess.check_output(
        [sdk() / "aapt", "dump", "xmltree", path, "AndroidManifest.xml"]).decode()
    for feature in ["android.intent.category.LEANBACK_LAUNCHER", "android.intent.category.LAUNCHER",
                    "android.software.leanback", "android.hardware.touchscreen",
                    "android:banner", "android:supportsPictureInPicture"]:
        if feature not in manifest:
            raise ValueError(f"Déclaration Android absente : {feature}")
    with zipfile.ZipFile(path) as apk:
        for abi in ["armeabi-v7a", "arm64-v8a", "x86_64"]:
            for name in ["app", "flutter", "sqlite3mc", "mpv"]:
                apk.getinfo(f"lib/{abi}/lib{name}.so")
        if any(s.upper().endswith((".RSA", ".DSA", ".EC", ".SF")) for s in apk.namelist()):
            raise ValueError("L’APK contient déjà une signature JAR")
    result = signer("verify", path, check=False)
    if result.returncode != 1 or b"Missing META-INF/MANIFEST.MF" not in result.stderr:
        raise ValueError("Impossible de confirmer que l’APK est non signé")


def check_identity(report, expected):
    fingerprints = re.findall(r"^Signer #\d+ certificate SHA-256 digest: ([a-fA-F0-9]{64})\r?$",
                              report, re.M)
    if ("android debug" in report.lower() or len(fingerprints) != 1 or
            fingerprints[0].lower() != expected.replace(":", "").lower()):
        raise ValueError("Certificat inattendu ou certificat de débogage")


def external_store(path):
    real = path.resolve(strict=True)
    if not real.is_file() or real.is_relative_to(ROOT) or real.name.lower() == "debug.keystore":
        raise ValueError("Utiliser un coffre de publication hors du dépôt")
    return real


def sign(source, target, store, alias, expected, password):
    store = external_store(store)
    if target.exists():
        raise FileExistsError("Un APK signé existe déjà pour cette version")
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        result = Path(tmp) / "signed.apk"
        signer("sign", "--ks", store, "--ks-key-alias", alias, "--ks-pass", "stdin",
               "--key-pass", "stdin", "--v4-signing-enabled", "false",
               "--out", result, source, data=((password + "\n") * 2).encode())
        report = signer("verify", "--verbose", "--print-certs", result).stdout.decode()
        check_identity(report, expected)
        if "Verified using v2 scheme (APK Signature Scheme v2): true" not in report:
            raise ValueError("Signature APK v2 absente")
        with target.open("xb") as out, result.open("rb") as src:
            shutil.copyfileobj(src, out)
    checksum(target)


def self_test(source):
    # This identity and its APK never enter dist/ or any upload step.
    with tempfile.TemporaryDirectory(prefix="maxtv-sign-test-") as tmp:
        store = Path(tmp) / "temporary.p12"
        if store.resolve().is_relative_to(ROOT):
            raise ValueError("Le dossier temporaire doit être extérieur au dépôt")
        password = secrets.token_hex(24)
        env = dict(os.environ, MAXTV_TEMP_PASS=password)
        common = ["-alias", "qa", "-keystore", store, "-storepass:env", "MAXTV_TEMP_PASS"]
        subprocess.run([jdk("keytool"), "-genkeypair", "-keyalg", "RSA", "-keysize", "3072",
                        "-storetype", "PKCS12", "-validity", "1", "-dname", "CN=Max TV QA",
                        *common], env=env, check=True, capture_output=True)
        cert = subprocess.check_output([jdk("keytool"), "-exportcert", *common], env=env)
        sign(source, Path(tmp) / "test.apk", store, "qa", hashlib.sha256(cert).hexdigest(),
             password)
    print("Signature temporaire vérifiée. Coffre et APK de test supprimés.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--keystore", type=Path)
    parser.add_argument("--alias")
    parser.add_argument("--certificate-sha256")
    args = parser.parse_args()
    validate_unsigned(UNSIGNED)
    if args.self_test:
        if args.keystore or args.alias or args.certificate_sha256:
            parser.error("Le test ne prend aucun paramètre de signature")
        self_test(UNSIGNED)
        return
    if not (args.keystore and args.alias and args.certificate_sha256 and sys.stdin.isatty()):
        parser.error("Terminal local, --keystore, --alias et --certificate-sha256 obligatoires")
    store = external_store(args.keystore)
    password = getpass.getpass("Mot de passe PKCS12 : ")
    sign(UNSIGNED, SIGNED, store, args.alias, args.certificate_sha256, password)
    print(f"Signature et certificat vérifiés pour {SIGNED.name}")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError:
        sys.exit("Échec du contrôle ou de la signature. Vérifier le JDK, le SDK et le coffre.")
