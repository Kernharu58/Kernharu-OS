# build/

Task 2 of the KernOS Path B plan (see `docs/OS_DESIGN.md`, Section 12): boot Linux to a shell in QEMU.

This is a test bench, not the final system. It proves that a Linux kernel boots in QEMU and runs our own `/init`.

## Files

| File | What it does |
|---|---|
| `get-kernel.sh` | Downloads Ubuntu's kernel and saves it as `out/vmlinuz` |
| `make-initramfs.sh` | Builds a tiny BusyBox system with our own `/init`, saved as `out/initramfs.cpio.gz` |
| `run-qemu.sh` | Boots both in QEMU (interactive, or `--test`) |

Everything is written to `build/out/`. Git ignores that folder.

## Run it (Ubuntu, or WSL2 Ubuntu on Windows)

From the repo root:

```bash
sudo apt update
sudo apt install qemu-system-x86 busybox-static cpio
bash build/get-kernel.sh
bash build/make-initramfs.sh
bash build/run-qemu.sh --test    # prints PASS or FAIL
bash build/run-qemu.sh           # gives you a shell
```

Run the scripts with `bash`, so you do not need `chmod`.

## What you should see

- `--test` prints `PASS: Linux booted and our init script ran.`
- The interactive run ends at a `kernos #` prompt. Try `uname -a` and `ls /`.
- Shut down with `poweroff -f`. Or press Ctrl+A, then X, to quit QEMU.

## Notes

- Plain `poweroff` does nothing here. It asks the init process to shut down, and our init is only a shell. `poweroff -f` forces it.
- Without KVM (hardware acceleration), QEMU is slower. The scripts use KVM automatically when `/dev/kvm` exists.
- The kernel is Ubuntu's ready-made one. It is downloaded and unpacked, not installed. Building our own kernel is a later option.
- If a tool is missing, the script prints the `apt install` command to run.
- On Windows, clone the repo inside WSL (for example in your home folder), not in a Windows folder. Otherwise Git may change the line endings and the scripts will fail.

Tested on Ubuntu 24.04 with QEMU 8.2.2 (no KVM), December 2026.
