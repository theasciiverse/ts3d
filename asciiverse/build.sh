#!/bin/sh
# Builds Thing Shooter 3D for the Asciiverse catalog. Leaves the binary in
# build/<platform>/ts3d (ts3d.exe on Windows); the game's data/ folder
# ships beside it.
#   Linux:   docker run --rm -v "$PWD":/src -w /src alpine:3.22 sh asciiverse/build.sh
#            (fully static against Alpine's ncurses; reads the system's
#            terminfo). Elsewhere it links static against the host's
#            ncursesw and tinfo.
#   macOS:   sh asciiverse/build.sh  (links the system's curses)
#   Windows: sh asciiverse/build.sh  in an MSYS2 UCRT64 or CLANGARM64 shell
#            with pdcurses installed (static PDCurses, as upstream's
#            make-windows does with MinGW)
#
# The flags are the Makefile's own (C99, POSIX 2001); only the curses
# library and the output path differ per platform.
set -eu
case "$(uname -s)" in
  Linux)  platform=linux ;;
  Darwin) platform=macos ;;
  MINGW*|MSYS*|UCRT*|CLANG*) platform=windows ;;
  *) echo "unknown platform $(uname -s)" >&2; exit 1 ;;
esac

if [ -f /etc/alpine-release ]; then
  apk add --no-cache build-base ncurses-dev ncurses-static >/dev/null
fi

out=build/$platform
mkdir -p "$out"
cflags="-std=c99 -O2 -Wall -Wextra -Wpedantic -D_POSIX_C_SOURCE=200112L -DJSON_WITH_STDIO"
version=$(cat version)

case $platform in
  linux)
    # Alpine's libncursesw.a has terminfo built in; elsewhere it is libtinfo
    libs="-static -lncursesw -lm"
    [ -f /etc/alpine-release ] || libs="-static -lncursesw -ltinfo -lm"
    exe=$out/ts3d ;;
  macos)
    libs="-lcurses -lm"
    exe=$out/ts3d ;;
  windows)
    # PDCurses' wincon port, which draws in the console, pinned and built
    # here (asciiverse/win-pdcurses.sh): MSYS2's pdcurses package is the
    # wingui port, a window of its own, and it needs GDI besides
    sh asciiverse/win-pdcurses.sh
    pdc=$(cygpath -m "$PWD/build/pdcurses")
    cflags="$cflags -DPDC_WIDE -DPDC_FORCE_UTF8 -I$pdc"
    libs="-static $pdc/pdcurses.a -lm"
    exe=$out/ts3d.exe ;;
esac

${CC:-cc} $cflags -DTS3D_VERSION="\"$version\"" -o "$exe" src/*.c $libs
strip "$exe"
rm -rf "$out/data"
cp -R data "$out/data"
echo "built $exe"
