# KernOS Checkpoint Log

> Newest checkpoint first. Each one says what was done, what was tested, and what is next.
> Related files: `OS_DESIGN.md` (the plan) and `windows-internals.md` (reference notes).

## Checkpoint 1 - 2026-12-24: Tasks 1 and 2 done

### Where we are

| Task | Milestone | Status |
|---|---|---|
| 1 | Plan locked | Done |
| 2 | Boots | Done (tested in the Claude sandbox only) |
| 3 | Screen | Not started |
| 4 | Launcher | Not started |
| 5 | Browser | Not started |
| 6 | ISO | Not started |
| 7 | Windows VM | Not started |

Build path: **Path B** (Linux kernel + Chromium + Rust launcher). See `OS_DESIGN.md`, Section 12.

### What was done

**Task 1: Plan**
- Added Section 12 (the Path B plan) to `docs/OS_DESIGN.md`, plus one update note near the top.
- Checked with a diff: no original Path A line was changed or removed.

**Task 2: Boot Linux to a shell in QEMU**
- Added the `build/` folder:
  - `get-kernel.sh` downloads Ubuntu's ready-made kernel (package `linux-image-6.8.0-163-generic`, about 15 MB) and saves it as `build/out/vmlinuz`. Nothing is installed.
  - `make-initramfs.sh` builds a tiny system (about 1.1 MB) from BusyBox 1.36.1 with our own `/init`.
  - `run-qemu.sh` boots both in QEMU. The `--test` option prints PASS or FAIL.
  - `README.md` has the steps and notes.
- Our `/init` mounts `/dev`, `/proc`, `/sys` and `/tmp`, prints a "KernOS: Linux is running" banner, then starts a shell. In test mode it runs a few checks and powers off.
- The delivered files are byte-identical to the tested ones.

### What was tested

Environment: Claude sandbox (Ubuntu 24.04, QEMU 8.2.2, no KVM).

- `bash -n` syntax check on all three scripts: OK.
- `bash build/run-qemu.sh --test`: PASS. The kernel started our `/init` about 2 s after boot (kernel log time).
- Interactive run: reached the `kernos #` prompt. `uname -a`, `echo` and `ls /` worked. `poweroff -f` shut QEMU down by itself.

### Bugs found and fixed while testing

1. The static-BusyBox check failed by mistake. `ldd` exits with an error for static programs, and `set -o pipefail` turned that into a failure.
2. The loop that links BusyBox commands also replaced the real `busybox` program with a link to itself. The archive was 3 KB instead of 1.1 MB.
3. Plain `poweroff` does nothing, because our init is only a shell. The banner now says `poweroff -f`.

### Not verified yet

- The scripts have only run in the Claude sandbox. They have not been run on a PC (WSL2 Ubuntu or an Ubuntu VM).
- Not tested with KVM (hardware acceleration).
- Assumption: Chromium will not fit well in an initramfs, so a later task will probably use a root file system image instead. Not tested.

### Decisions so far

- Path B: Linux + Chromium + Rust launcher.
- A ready-made Ubuntu kernel for now. Building our own kernel stays optional.
- Docs live in `docs/`. Build scripts live in `build/`. Generated files go to `build/out/`, which git ignores.
- Scripts are run with `bash`, so no `chmod` is needed.

### Still open (OS_DESIGN.md, Section 12.5)

Base system, where the full build runs, display layer, launcher drawing method, Chromium source, ISO bootloader and firmware, and how to test the final ISO without a PC (Tasks 6 and 7).

Docs to fix: `OS_DESIGN.md` Sections 12.4 to 12.6 still mention a PC and a Windows VM. Update them the next time that file is edited.

### Limits to remember

- No PC at the moment (December 2026). Work happens from a phone, so building and testing run in the Claude sandbox or a Claude Code cloud session.
- The Claude sandbox has 1 CPU, 4 GB RAM, about 10 GB free disk and no KVM, so boots there are slow for big systems.
- Claude cannot push to GitHub from the chat. Files are uploaded by hand.
- `static.rust-lang.org` did not respond from the sandbox (checked December 2026), so Rust would have to come from Ubuntu's packages.

### Next

Task 3: show a graphical screen in QEMU. It starts with the base system decision. With no PC, the full build runs in the Claude sandbox or a Claude Code cloud session.

### Repo layout after this checkpoint

```
Kernharu-OS/
├── README.md
├── docs/
│   ├── OS_DESIGN.md
│   ├── windows-internals.md
│   └── CHECKPOINT.md
└── build/
    ├── README.md
    ├── get-kernel.sh
    ├── make-initramfs.sh
    └── run-qemu.sh
```

### How to continue in a new chat

Attach `docs/OS_DESIGN.md` and `docs/CHECKPOINT.md` from the repo, then say: "Continue from Checkpoint 1." Working agreement: one task at a time, Claude asks for approval before each task, and says what was tested and what was not.
