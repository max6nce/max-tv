"""Build the redistributable x64 video DLLs from the reviewed sources.

Run from a fresh checkout. Requires Python 3.12+, Git for Windows and pip.
All tools and intermediate files stay in the ignored .dart_tool/video.
"""
import json
import os
import shutil
import subprocess
import sys
import tarfile
import zipfile

from native_video import CACHE, WINDOWS, digest, fetch

LLVM = "llvm-mingw-20261215-ucrt-x86_64"
PL = "libplacebo-275f7dea27924cdd34ab2e6c20e448b6bc4fab65"
FF = "ffmpeg-8.1.4"
PREFIX = CACHE / "prefix"
MPV_ARGS = [
    "-Dauto_features=disabled", "-Dwin32-threads=enabled", "-Dwasapi=enabled",
    "-Dgl=enabled", "-Dplain-gl=enabled", "-Dgl-win32=enabled",
    "-Degl-angle=enabled", "-Degl-angle-win32=enabled", "-Dd3d-hwaccel=enabled",
    "-Dcplayer=false", "-Dlibmpv=true", "-Dgpl=true",
]
FF_ARGS = """--cc=clang --cxx=clang++ --ar=llvm-ar --nm=llvm-nm --ranlib=llvm-ranlib
--strip=llvm-strip --target-os=mingw32 --arch=x86_64 --disable-autodetect
--enable-schannel --enable-d3d11va --enable-dxva2 --disable-gpl --disable-nonfree
--enable-version3 --disable-programs --disable-doc --disable-debug --disable-encoders
--enable-encoder=png,mjpeg,rawvideo,pcm_s16le,wrapped_avframe --disable-muxers
--enable-muxer=spdif,adts,matroska,mp4,webvtt,null,wav,image2 --enable-shared --disable-static""".split()


def run(*args, cwd=CACHE):
    subprocess.run(args, cwd=cwd, check=True)


def extract(name, submodule=None):
    path = fetch(name)
    if name.endswith(".zip"):
        if name == "toolchain.zip":
            run("tar.exe", "-xf", path)
        else:
            with zipfile.ZipFile(path) as archive:
                archive.extractall(CACHE)
        return
    with tarfile.open(path) as archive:
        for member in archive:
            if not member.isfile():  # No symlinks needed for the Windows targets.
                continue
            if submodule:
                member.name = member.name.split("/", 1)[1]
            archive.extract(member, path=submodule or CACHE, filter="data")


def component(src, build, *args):
    run("meson", "setup", build, src, "--prefix", PREFIX, "--libdir", "lib",
        "--buildtype", "release", "--wrap-mode", "nodownload", "-Dstrip=true", *args)
    run("ninja", "-C", build, "-j4", "install")


def ffmpeg():
    bash = os.path.join(os.environ["ProgramFiles"], "Git", "usr", "bin", "bash.exe")
    env_path = ("unset CFLAGS CXXFLAGS CC CXX AR PKG_CONFIG PKG_CONFIG_PATH; "
                "export PATH=$PWD/bin:$PWD/" + LLVM + "/bin:$PWD/nasm-2.16.03:/usr/bin:$PATH; ")
    run(bash, "-ec", env_path + 'cd ' + FF + '; ./configure --prefix="$(cygpath -m ../prefix)" '
        + " ".join(FF_ARGS))
    # Windows resolves <version> to VERSION in the source directory.
    src = CACHE / FF
    (src / "VERSION").rename(src / "RELEASE_VERSION.txt")
    # Keep workstation paths out of configuration strings in the DLLs.
    config = src / "config.h"
    data = config.read_bytes().replace(PREFIX.as_posix().encode(), b"../prefix")
    config.write_bytes(data)
    run(bash, "-ec", env_path + "cd " + FF + "; export revision=8.1.4; "
        + "make -j6 'EXTRALIBS-avfilter=-static -lstdc++ -lm'; "
        + "make install 'EXTRALIBS-avfilter=-static -lstdc++ -lm'")


def configure_mpv():
    # Keep all HLS quality tracks available through media_kit's track list.
    src = CACHE / "mpv-0.42.0/options/options.c"
    text = src.read_bytes()
    anchor = b"    .edition_id = -1,"
    if text.count(anchor) != 1 or b".flatten_editions =" in text:
        raise ValueError("Check mpv edition defaults before updating the recipe")
    src.write_bytes(text.replace(anchor, anchor +
                    b"\n    // Max TV, 2026-12-24: expose all HLS variants as tracks."
                    b"\n    .flatten_editions = true,"))


def stage(build):
    out = CACHE / "runtime"
    out.mkdir(exist_ok=True)
    records = {}
    for name in WINDOWS:
        source = (CACHE / build if name == "libmpv-2.dll" else PREFIX / "bin") / name
        shutil.copyfile(source, out / name)
        records[name] = digest(source)
    (CACHE / "runtime.json").write_text(json.dumps(records, indent=2), encoding="utf-8")
    print(f"Native Windows runtime ready in {out}")


def main():
    if os.name != "nt" or " " in str(CACHE):
        raise SystemExit("Use a Windows x64 checkout without spaces in the path.")
    if (CACHE / FF).exists():
        raise SystemExit("Use a clean .dart_tool/video directory for a fresh build.")
    fetch("bin/make.exe")
    for name in ("toolchain.zip", "nasm.zip", "pkgconf.tar.gz", "freetype-2.13.0.tar.gz",
                 "fribidi-1.0.12.tar.gz", "harfbuzz-7.2.0.tar.gz", "libass-0.17.4.tar.gz",
                 "libplacebo.tar.gz", "ffmpeg-8.1.4.tar.xz", "mpv.zip"):
        extract(name)
    for sub, file in (("fast_float", "fast_float.tar.gz"), ("Vulkan-Headers", "vulkan-headers.tar.gz")):
        extract(file, CACHE / PL / "3rdparty" / sub)
    run(sys.executable, "-m", "pip", "install", "--target", "python",
        "meson==1.13.1", "ninja==1.13.2", "Mako==1.4.3", "Jinja2==3.1.6", "MarkupSafe==3.0.4")
    paths = [PREFIX / "bin", CACHE / "python/bin", CACHE / LLVM / "bin", CACHE / "nasm-2.16.03"]
    flags = f"-ffile-prefix-map={CACHE.as_posix()}=. -ffile-prefix-map={CACHE}=."
    os.environ.update(PATH=os.pathsep.join(map(str, paths)) + os.pathsep + os.environ["PATH"],
                      PYTHONPATH=str(CACHE / "python"), CC="clang", CXX="clang++", AR="llvm-ar",
                      CFLAGS=flags, CXXFLAGS=flags, PKG_CONFIG=str(PREFIX / "bin/pkgconf.exe"),
                      PKG_CONFIG_PATH=str(PREFIX / "lib/pkgconfig"))
    component("pkgconf-pkgconf-3.0.11", "pkg", "--default-library=static")
    component("freetype-VER-2-13-0", "ft", "-Dauto_features=disabled", "-Dzlib=internal")
    component("fribidi-1.0.12", "fri", "-Ddocs=false", "-Dtests=false", "-Dbin=false")
    component("harfbuzz-7.2.0", "hb", "-Dauto_features=disabled", "-Dfreetype=enabled",
              "-Dtests=disabled", "-Ddocs=disabled", "-Dutilities=disabled")
    component("libass-0.17.4", "ass", "-Dauto_features=disabled", "-Ddirectwrite=enabled",
              "-Dasm=enabled", "--default-library=shared")
    component(PL, "lp", "-Dauto_features=disabled", "-Ddemos=false", "-Dtests=false",
              "-Dcpp_link_args=-static")
    ffmpeg()
    run("tar.exe", "-xf", fetch("angle-2693b03.tar.gz"), "--strip-components=2",
        "-C", PREFIX / "include", "*/include/EGL/*", "*/include/KHR/*", "*/include/GLES*/*")
    os.environ.update(PKG_CONFIG_ALLOW_SYSTEM_CFLAGS="1", PKG_CONFIG_ALLOW_SYSTEM_LIBS="1",
                      CPATH=str(PREFIX / "include"), LIBRARY_PATH=str(PREFIX / "lib"),
                      LDFLAGS=f"-L{PREFIX.as_posix()}/lib")
    configure_mpv()
    run("meson", "setup", "mpv", "mpv-0.42.0", "--buildtype", "release", "--wrap-mode",
        "nodownload", "-Dstrip=true", *MPV_ARGS)
    run("ninja", "-C", "mpv", "-j6", "libmpv-2.dll")
    stage("mpv")


if __name__ == "__main__":
    main()
