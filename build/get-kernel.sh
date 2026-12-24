#!/usr/bin/env bash
# KernOS Task 2, step 1: get a ready-made Linux kernel.
#
# Downloads Ubuntu's kernel package and copies the kernel file to build/out/vmlinuz.
# Nothing gets installed. Needs Ubuntu or Debian (WSL2 Ubuntu works too).
# Run "sudo apt update" once before this, so apt knows the package names.
#
# Run it with:  bash build/get-kernel.sh

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/out"
WORK="$OUT/kernel-work"

mkdir -p "$WORK"
echo '*' > "$OUT/.gitignore"   # keeps everything in out/ out of git

# "linux-image-generic" is a meta package. It depends on the real kernel package.
PKG="$(apt-cache depends linux-image-generic | awk '/Depends: linux-image-[0-9]/ {print $2; exit}')"
if [ -z "$PKG" ]; then
  echo "Could not find the kernel package name. Run 'sudo apt update' and try again." >&2
  exit 1
fi
echo "Kernel package: $PKG"

cd "$WORK"
rm -rf extract
rm -f ./*.deb
apt-get download "$PKG"
mkdir extract
dpkg-deb -x ./*.deb extract          # unpack only; does not install anything
cp extract/boot/vmlinuz-* "$OUT/vmlinuz"

cd "$OUT"
rm -rf "$WORK"
echo "Done: $OUT/vmlinuz ($(du -h "$OUT/vmlinuz" | cut -f1))"
