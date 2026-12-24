#!/usr/bin/env bash
# KernOS Task 2, step 3: boot the kernel and the tiny system in QEMU.
#
#   bash build/run-qemu.sh           Interactive. You get a shell. Quit with Ctrl+A, then X.
#   bash build/run-qemu.sh --test    Automatic check. Prints PASS or FAIL.
#
# Needs:  sudo apt install qemu-system-x86

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$HERE/out"
KERNEL="$OUT/vmlinuz"
INITRD="$OUT/initramfs.cpio.gz"

command -v qemu-system-x86_64 >/dev/null || { echo "QEMU not found. Run: sudo apt install qemu-system-x86" >&2; exit 1; }
for f in "$KERNEL" "$INITRD"; do
  [ -f "$f" ] || { echo "Missing $f. Run get-kernel.sh and make-initramfs.sh first." >&2; exit 1; }
done

# KVM makes QEMU much faster. Without it QEMU still works, only slower.
ACCEL=()
if [ -w /dev/kvm ]; then
  ACCEL=(-enable-kvm -cpu host)
else
  echo "Note: no KVM here, so QEMU will be slow." >&2
fi

if [ "${1:-}" = "--test" ]; then
  LOG="$OUT/test.log"
  # -no-reboot + panic=1 make QEMU exit if the kernel crashes, so a test never hangs forever.
  timeout "${TEST_TIMEOUT:-240}" qemu-system-x86_64 "${ACCEL[@]}" -m 512M -nographic -no-reboot \
    -kernel "$KERNEL" -initrd "$INITRD" \
    -append "console=ttyS0 panic=1 kernos.test=1" < /dev/null > "$LOG" 2>&1 || true
  if grep -q "KERNOS-TEST-PASSED" "$LOG"; then
    echo "PASS: Linux booted and our init script ran. Log: $LOG"
  else
    echo "FAIL: test marker not found. Last lines of $LOG:" >&2
    tail -20 "$LOG" >&2
    exit 1
  fi
else
  exec qemu-system-x86_64 "${ACCEL[@]}" -m 512M -nographic \
    -kernel "$KERNEL" -initrd "$INITRD" -append "console=ttyS0"
fi
