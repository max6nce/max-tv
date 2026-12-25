#!/usr/bin/env bash
# Run in the extracted native source archive on a Linux build host.
# Uses only the default v1.1.7 dependency closure, with no network or sudo.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
work="$root/android-work"
scripts="$work/buildscripts"
if [[ "${1:-}" == prepare ]]; then
    [[ ! -e "$work" ]] || { echo "Use a fresh android-work directory" >&2; exit 1; }
    sha256sum -c SHA256SUMS.txt
    mkdir "$work"
    "${PYTHON:-python3}" -m zipfile -e libmpv-android-recipes.zip "$work"
    mv "$work"/libmpv-android-video-build-*/buildscripts "$scripts"
    cd "$scripts"
    unpack() {
        "${PYTHON:-python3}" - "$1" "$2" <<'PY'
import sys, tarfile
from pathlib import Path
with tarfile.open(Path("../..") / sys.argv[2]) as archive:
    directory = Path(archive.next().name).parts[0]
    archive.extractall("deps", filter="data")
    (Path("deps") / directory).rename(Path("deps") / sys.argv[1])
PY
    }
    unpack mpv mpv-android-78d4374.tar.gz
    unpack ffmpeg ffmpeg-6.0.tar.xz
    unpack libass libass-0.17.1.tar.gz
    unpack freetype freetype-2.13.0.tar.gz
    unpack harfbuzz harfbuzz-7.2.0.tar.gz
    unpack fribidi fribidi-1.0.12.tar.gz
    unpack libxml2 libxml2-2.10.3.tar.xz
    unpack dav1d dav1d-1.2.0.tar.xz
    unpack mbedtls mbedtls-3.4.0-no-tests.tar.gz
    unpack media-kit-android-helper android-helper-42054e5.tar.gz
    for dep in ffmpeg mpv; do
        for file in patches/"$dep"/*; do
            patch --batch -d "deps/$dep" -p1 < "$file"
        done
    done
    cp flavors/default.sh scripts/ffmpeg.sh
    sed -i 's/sudo chmod/chmod/' build.sh
    # The upstream target builds example programs linked to test credentials.
    # Only the three static libraries and public headers are inputs to FFmpeg.
    cat > scripts/mbedtls.sh <<'SCRIPT'
#!/bin/bash -e
. ../../include/depinfo.sh
. ../../include/path.sh
make -C library clean
if [[ "$1" == clean ]]; then exit 0; fi
make CFLAGS=-fPIC CXXFLAGS=-fPIC -j"$cores" lib
mkdir -p "$prefix_dir"/{lib,include}
cp -r include/{mbedtls,psa} "$prefix_dir/include/"
cp library/lib{mbedtls,mbedx509,mbedcrypto}.a "$prefix_dir/lib/"
SCRIPT
    chmod +x build.sh scripts/*.sh
    exit 0
fi
[[ "${1:-}" == build ]] || { echo "Use prepare, edit sources, then build" >&2; exit 1; }
: "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK root}"
cd "$scripts"
mkdir -p sdk
ln -sfn "$ANDROID_HOME" sdk/android-sdk-linux
unset ENCODERS_GPL
for arch in armv7l arm64 x86_64; do
    ./build.sh --arch "$arch" mpv
done
for abi in armeabi-v7a arm64-v8a x86_64; do
    mkdir -p "$root/replacement/$abi"
    cp "prefix/$abi/lib/libmpv.so" "$root/replacement/$abi/"
done
