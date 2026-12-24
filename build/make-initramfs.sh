#!/usr/bin/env bash
# KernOS Task 2, step 2: build a tiny Linux system (an "initramfs") from BusyBox.
#
# BusyBox is one small program that provides many Linux commands (ls, cat, sh, mount, ...).
# An initramfs is a small file system that the kernel unpacks into memory and runs.
# Needs:  sudo apt install busybox-static cpio
#
# Run it with:  bash build/make-initramfs.sh

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/out"
ROOT="$OUT/initramfs-root"

mkdir -p "$OUT"
echo '*' > "$OUT/.gitignore"   # keeps everything in out/ out of git

BUSYBOX="$(command -v busybox || true)"
[ -n "$BUSYBOX" ] || { echo "busybox not found. Run: sudo apt install busybox-static" >&2; exit 1; }
command -v cpio >/dev/null || { echo "cpio not found. Run: sudo apt install cpio" >&2; exit 1; }

# There are no libraries inside our tiny system, so BusyBox must be a static build.
# (ldd exits with an error for static programs, so "|| true" keeps the script going.)
LDD_OUT="$(ldd "$BUSYBOX" 2>&1 || true)"
if ! grep -qE "not a dynamic executable|statically linked" <<< "$LDD_OUT"; then
  echo "$BUSYBOX is not a static build. Run: sudo apt install busybox-static" >&2
  exit 1
fi

rm -rf "$ROOT"
mkdir -p "$ROOT"/{bin,sbin,etc,proc,sys,dev,tmp,root}
cp "$BUSYBOX" "$ROOT/bin/busybox"

# One link per BusyBox command: ls -> busybox, cat -> busybox, and so on.
for applet in $("$BUSYBOX" --list); do
  # The list includes "busybox" itself. Skip it, or the real program would be replaced by a link.
  if [ "$applet" != "busybox" ]; then
    ln -sf busybox "$ROOT/bin/$applet"
  fi
done

# /init is the first program the kernel runs. This one is ours.
cat > "$ROOT/init" <<'EOF'
#!/bin/sh
export PATH=/bin:/sbin

# Create the device files, then send all output to the console (the serial port in QEMU).
mount -t devtmpfs devtmpfs /dev
exec </dev/console >/dev/console 2>&1

mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t tmpfs tmpfs /tmp
hostname kernos

echo
echo "================================"
echo "  KernOS: Linux is running"
echo "================================"
echo "Kernel: $(uname -r)"
echo

# Test mode (kernel option kernos.test=1): run a few checks, print the result, power off.
if grep -q 'kernos.test=1' /proc/cmdline; then
  echo "[test] $(uname -a)"
  echo "[test] $(grep -m1 MemTotal /proc/meminfo)"
  if [ -d /proc/self ] && [ -d /sys/kernel ] && [ -c /dev/console ]; then
    echo "KERNOS-TEST-PASSED"
  else
    echo "KERNOS-TEST-FAILED"
  fi
  poweroff -f
fi

# Plain "poweroff" asks the init process to shut down. Our init is just a shell, so we force it.
echo "Type 'poweroff -f' to shut down."
export PS1='kernos # '
exec setsid cttyhack sh
EOF
chmod +x "$ROOT/init"

# Pack the folder into one compressed file that the kernel can unpack.
# --owner=0:0 makes every file belong to root inside the archive.
( cd "$ROOT" && find . -print0 | cpio --null -o -H newc --owner=0:0 --quiet ) | gzip -9 > "$OUT/initramfs.cpio.gz"

echo "Done: $OUT/initramfs.cpio.gz ($(du -h "$OUT/initramfs.cpio.gz" | cut -f1))"
