# Custom OS – Design Document (From Scratch, Vanilla)

> Status: planning stage. Nothing here is built or tested yet.
> Working name: **KernOS** (rename anytime).
> **Update (Dec 2026):** the build path is now **Path B** (Linux + Chromium + Rust launcher). See Section 12. Sections 1-11 describe Path A and are kept for reference. The Section 9 recommendation is superseded.

---

## 1. Goal

Build a small operating system **from scratch** with a **graphical interface (GUI)**, shipped as a **bootable `.iso`**, tested in a VM on Windows.

## 2. What "Vanilla" Means Here

- Language: **Rust** (`#![no_std]`, `#![no_main]`), plus a little assembly for boot.
- **No external crates** (no `bootloader`, `x86_64`, `uart_16550`, etc.).
- **No existing kernel** (no Linux, no Redox base).
- Only the Rust `core` library. Everything else (memory allocator, drivers, GUI, fonts) is written by hand.
- Only external tools allowed: the Rust compiler, an assembler/linker, and an emulator (QEMU / VirtualBox) to test.

> Reality check: "vanilla" is the hardest path. It is the best way to learn, but it takes months. Plan for small wins.

## 3. Target

| Item | Choice |
|---|---|
| CPU | x86_64 |
| Firmware | BIOS (simpler first), UEFI later |
| Boot | Own bootloader (Multiboot2 or custom) |
| Test VM | QEMU first, then VirtualBox/Hyper-V on Windows |
| Output | `kernos.iso` |

## 4. Architecture Overview

```
+-----------------------------+
|        GUI / Desktop        |   windows, mouse, taskbar
+-----------------------------+
|     Shell + User Programs   |   terminal, text editor
+-----------------------------+
|   Syscalls / Kernel API     |
+-----------------------------+
| Scheduler | Memory | FS     |
+-----------------------------+
|  Drivers: screen, keyboard, |
|  mouse, timer, disk         |
+-----------------------------+
|  CPU setup: GDT, IDT, IRQs  |
+-----------------------------+
|        Bootloader           |
+-----------------------------+
```

## 5. Components (Build Order)

### 5.1 Bootloader
- Load kernel into memory, switch CPU to **64-bit long mode**.
- Get a **framebuffer** (graphics mode) via VESA/VBE (BIOS) or GOP (UEFI).
- Pass memory map + framebuffer info to the kernel.

### 5.2 Kernel Entry
- `_start` in Rust, set up the stack, clear `.bss`.
- Panic handler that prints to screen/serial.

### 5.3 Output and Debugging
- **Serial port (COM1)** logging first. It is the easiest way to debug in a VM.
- Then framebuffer text with a **bitmap font** you define yourself.

### 5.4 CPU Setup
- **GDT** (Global Descriptor Table).
- **IDT** (Interrupt Descriptor Table) and exception handlers (page fault, double fault).
- **PIC/APIC** and **PIT** timer for interrupts.

### 5.5 Memory Management
- Read the memory map.
- **Physical frame allocator** (bitmap).
- **Paging** (page tables, virtual memory).
- **Kernel heap** allocator (bump first, then linked-list) so you can use `alloc` types.

### 5.6 Drivers
- **Keyboard** (PS/2), **Mouse** (PS/2).
- **Timer** (PIT).
- **Disk** (ATA PIO first).
- *(Later)* USB, network.

### 5.7 Multitasking
- Process/thread structure.
- Context switching.
- Round-robin scheduler.
- Syscalls (`int 0x80` or `syscall`) and user mode (ring 3).

### 5.8 File System
- Start with a simple **in-memory RAM disk**.
- Then a tiny custom disk format or **FAT32** (written by hand).

### 5.9 GUI
- **Framebuffer drawing**: pixel, line, rectangle, text.
- **Double buffering** to avoid flicker.
- **Mouse cursor** drawing.
- **Window manager**: windows, title bars, drag, z-order.
- **Events**: click, key press, redraw.
- Basic apps: terminal, text editor, file viewer, clock.

### 5.10 Shell
- Commands: `help`, `ls`, `cat`, `clear`, `reboot`, `echo`.

## 6. Suggested Project Structure

```
kernos/
├── boot/
│   ├── boot.asm
│   └── linker.ld
├── kernel/
│   ├── main.rs
│   ├── serial.rs
│   ├── framebuffer.rs
│   ├── font.rs
│   ├── gdt.rs
│   ├── idt.rs
│   ├── interrupts.rs
│   ├── memory/
│   │   ├── frame_allocator.rs
│   │   ├── paging.rs
│   │   └── heap.rs
│   ├── drivers/
│   │   ├── keyboard.rs
│   │   ├── mouse.rs
│   │   ├── timer.rs
│   │   └── ata.rs
│   ├── task/
│   │   ├── scheduler.rs
│   │   └── syscall.rs
│   ├── fs/
│   │   └── ramfs.rs
│   └── gui/
│       ├── canvas.rs
│       ├── window.rs
│       └── desktop.rs
├── Cargo.toml
├── build.sh
└── README.md
```

## 7. Build and Test

1. Compile the kernel with Rust for a custom bare-metal target (`x86_64-unknown-none` or your own target JSON).
2. Link with `linker.ld`.
3. Package the kernel + bootloader into an `.iso`.
4. Run in a VM:

```bash
qemu-system-x86_64 -cdrom kernos.iso -serial stdio -m 256M
```

On Windows, install QEMU and run the same command, or attach the `.iso` to VirtualBox/Hyper-V.

## 8. Milestones

| # | Milestone | Done when |
|---|---|---|
| 1 | Boots | Serial prints "Hello" |
| 2 | Screen | Framebuffer shows colored text |
| 3 | Interrupts | Keyboard typing appears on screen |
| 4 | Memory | Heap works, `Vec` and `String` usable |
| 5 | Mouse + GUI | Cursor moves, a window is drawn |
| 6 | Multitasking | Two tasks run at once |
| 7 | Filesystem | Read a file from disk |
| 8 | Desktop | Draggable windows and a terminal app |

## 9. Important Scope Note: Chrome and Discord

Earlier you wanted the OS to **run Chrome and open discord.com**. This conflicts with a from-scratch kernel:

- Chrome needs a huge set of OS features (POSIX/Linux APIs, GPU drivers, networking with TLS, audio, thousands of syscalls).
- A vanilla kernel cannot run it for a very long time.

Options:

| Path | Result | Trade-off |
|---|---|---|
| A. Pure from scratch (this doc) | Full learning, own GUI | No Chrome/Discord |
| B. Linux kernel + Chrome + own Rust shell | Chrome works soon | Kernel is not yours |

**Recommendation:** Build this document's plan (Path A) first. It teaches the real OS internals. Later, you can write your own tiny web browser or switch to Path B for a daily-use version.

## 10. Risks and Tips

- Bugs in kernels show up as silent reboots. Use serial logging and QEMU flags `-d int -no-reboot`.
- `unsafe` Rust is unavoidable in kernels. Keep it small and wrapped in safe functions.
- Commit often (Git). Finish one milestone before starting the next.
- Real hardware is riskier than a VM. Only test on real hardware after it is stable in the VM.

## 11. References

- OSDev Wiki: https://wiki.osdev.org
- Intel/AMD CPU manuals (official)
- Rust Embedded / Rustonomicon (for `unsafe`)
- "Writing an OS in Rust" (os.phil-opp.com), as a guide only, since it uses crates you will avoid

---

## 12. Path B Plan (Chosen): Linux + Chromium + Rust Launcher

> Decision: December 2026. Path B is the build path.
> Status: planning. Nothing in this section is built or tested yet. Code examples are untested.

### 12.1 Goal

A bootable `kernos.iso` that starts a Linux kernel, shows a graphical home screen written in Rust (the **KernOS Launcher**), and opens **Chromium** at `https://discord.com`. Tested in a VM on Windows.

### 12.2 What Is Yours and What Is Not

**Yours (you write or configure it):**
- The Rust launcher (home screen and app tiles)
- Startup setup (which programs start, and in what order)
- Build scripts and `.iso` packaging
- Kernel configuration (later, if you build the kernel yourself)

**Not yours (you reuse it):**
- The Linux kernel and its drivers
- Chromium
- The C library, fonts, and the display layer

Chromium is the open-source version of Chrome. It opens Discord's website the same way, and it is the right one to bundle. Google Chrome has its own terms and is not meant to be put inside an image you share.

### 12.3 Architecture

```
+--------------------------------+
|  Chromium  (opens discord.com) |   not yours
+--------------------------------+
|  KernOS Launcher (Rust)        |   YOURS: home screen, app tiles
+--------------------------------+
|  Display layer                 |   X11 or Wayland (decide in Task 3)
+--------------------------------+
|  Userspace base                |   init, shell, libc, fonts, network
+--------------------------------+
|  Linux kernel                  |   not yours, but you configure it
+--------------------------------+
|  Bootloader                    |   GRUB or ISOLINUX (decide in Task 6)
+--------------------------------+
```

Terms:
- **Userspace**: every program that runs on top of the kernel.
- **init**: the first program the kernel starts. It starts everything else.
- **Display layer**: the part that lets programs draw windows on the screen.

Rough comparison with Windows NT (see `windows-internals.md`):

| Windows NT | KernOS Path B |
|---|---|
| `bootmgfw.efi`, `winload.efi` | Bootloader (GRUB or ISOLINUX) |
| `ntoskrnl.exe` + HAL + drivers | Linux kernel + its drivers |
| `smss.exe`, `services.exe` | init |
| `win32k.sys`, GDI | Display layer |
| `ntdll.dll`, `kernel32.dll` | C library (libc) + system calls |
| `explorer.exe` | **KernOS Launcher (yours)** |

This is an analogy, not an exact match. Linux is a monolithic kernel (drivers can load as modules). NT is a hybrid kernel.

### 12.4 Tasks and Milestones

| Task | Milestone | Done when |
|---|---|---|
| 1 | Plan locked | This section is reviewed and approved |
| 2 | Boots | A Linux kernel boots in QEMU and shows a shell prompt |
| 3 | Screen | QEMU shows a graphical screen (a color or simple text) |
| 4 | Launcher | The Rust launcher shows a home screen with tiles |
| 5 | Browser | Chromium opens `https://discord.com` inside KernOS |
| 6 | ISO | `kernos.iso` boots from a virtual CD in QEMU |
| 7 | Windows VM | The same ISO boots in your Windows VM |

Rule: one task at a time. Each task is approved before it starts.

### 12.5 Open Decisions

Each one is decided with your approval, in the task shown.

| Decision | Candidates | Decide in |
|---|---|---|
| Kernel source | Ready-made kernel (fast start) or build from source (more learning) | Task 2 |
| Base system | Ubuntu minimal (debootstrap), Alpine, or Buildroot | Task 3 |
| Where the full build runs | The Claude sandbox, WSL2 Ubuntu, or an Ubuntu VM on your PC | Task 3 |
| Display layer | Xorg + small window manager, Wayland kiosk compositor (such as cage), or your own later | Task 3 |
| Launcher drawing method | Rust `std` only, or one small crate | Task 4 |
| Chromium source | Another distro's package, or a portable build | Task 5 |
| ISO bootloader and firmware | GRUB or ISOLINUX; BIOS, UEFI, or both | Task 6 |

Notes:
- A Wayland kiosk compositor shows one main app at a time. Check that it fits the launcher idea before choosing it.
- Building Chromium from source is not realistic for this project (hours of build time and very large disk use).

### 12.6 Build and Test

During development, boot the kernel directly. It is faster than making an ISO each time (untested example):

```bash
qemu-system-x86_64 -kernel bzImage -initrd initramfs.cpio.gz \
  -append "console=ttyS0" -nographic -m 512M
```

Final check, with internet so Discord can load (untested example):

```bash
qemu-system-x86_64 -cdrom kernos.iso -m 2G -nic user
```

On Windows, attach the `.iso` to Hyper-V or VirtualBox instead. Hyper-V Generation 2 VMs use UEFI, and Secure Boot may need to be off for a custom ISO (to verify in Task 7).

Where it runs (checked Dec 2026):
- The Claude sandbox has 1 CPU, 4 GB RAM, about 10 GB free disk, and no KVM (hardware acceleration), so boots there are slow. The Ubuntu package archive is reachable. The Rust website is not.
- Small pieces can be built and tested there. The full image with Chromium will likely be built and tested on your PC.

### 12.7 What Chromium Needs

- Enough RAM (try 2 GB for the VM)
- Network and DNS (QEMU's `-nic user` shares your PC's internet; the VM also needs a DHCP client)
- CA certificates, so HTTPS sites like discord.com load
- Fonts
- A `/dev/shm` mount
- A normal (non-root) user. Chromium refuses to run as root unless its sandbox is turned off, which is unsafe.

This list comes from general Chromium requirements. It will be confirmed in Task 5.

### 12.8 Risks and Tips (Path B)

- The kernel is not yours. You will learn to configure and boot Linux, not to write a kernel. Path A is still the way to learn that.
- The image will be large because of Chromium. We will measure it in Task 5.
- Some distros, such as Ubuntu, ship Chromium only as a snap, which does not work in a custom image. Check this when choosing the Chromium source (Task 5).
- Keep the launcher `std`-only until a crate is clearly needed. Write down why when you add one.
- If you share the ISO, check the licenses of what is inside (Linux is GPL-2.0, and Chromium includes many third-party licenses).

### 12.9 What Stays From Path A

The from-scratch kernel (Sections 1-8) stays a possible later project after Path B works. Some Path A ideas may still help the launcher, such as framebuffer drawing and bitmap fonts (5.9), depending on the display layer chosen in Task 3.
