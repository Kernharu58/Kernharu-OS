# Windows Internals (NT Architecture)

Windows is built on the **Windows NT architecture**. It has two main layers:

- **User mode**: where apps run (restricted, cannot touch hardware directly).
- **Kernel mode**: the core OS (full hardware access).

---

## 1. User Mode

### Your apps
Browsers, games, VS Code, and so on.

### Subsystem DLLs (the Win32 API)
- `kernel32.dll`
- `user32.dll`
- `gdi32.dll`

### `ntdll.dll`
The lowest user-mode layer. It turns calls into **system calls** (requests to the kernel).

### System processes

| Process | Job |
|---|---|
| `smss.exe` | Session manager, starts everything |
| `csrss.exe` | Console windows and process creation |
| `wininit.exe` | Starts background services |
| `services.exe` | Service control manager |
| `lsass.exe` | Login and security |
| `winlogon.exe` | Login screen |
| `svchost.exe` | Hosts many Windows services |

---

## 2. Kernel Mode

### `ntoskrnl.exe` (Kernel + Executive)

**Kernel**: schedules threads and handles interrupts.

**Executive components**:
- **Object Manager**: everything (files, processes, events) is an "object".
- **Process/Thread Manager**: creates and tracks programs.
- **Memory Manager**: virtual memory and paging.
- **I/O Manager**: talks to drivers.
- **Security Reference Monitor**: checks permissions.
- **Cache Manager**: file caching.
- **Configuration Manager**: the Registry.

### HAL (`hal.dll`)
Hardware Abstraction Layer. Hides CPU and motherboard differences from the kernel.

### Device drivers
Control disks, GPU, network, USB.

### `win32k.sys`
The windowing and graphics core.

---

## 3. Boot Process (Simplified)

1. **UEFI firmware** starts and checks Secure Boot.
2. **`bootmgfw.efi`** (Boot Manager) runs.
3. **`winload.efi`** loads the kernel, HAL, the Registry's SYSTEM hive, and boot drivers.
4. **`ntoskrnl.exe`** starts and initializes the Executive.
5. **`smss.exe`** starts, then **`winlogon.exe`**, and you get the login screen.
6. **`explorer.exe`** loads the desktop.

---

## 4. Key Concepts

- **Processes and threads**: a process holds memory, and threads run the code. The scheduler is preemptive and priority-based.
- **Virtual memory**: each process gets its own private address space. The Memory Manager maps it to RAM or the pagefile.
- **NTFS**: default file system, with permissions (ACLs), journaling, and encryption.
- **Registry**: a database of settings, stored in files called *hives*.
- **Security**: users get *access tokens*, and every object has an ACL. On top of that are UAC, Secure Boot, BitLocker, and VBS (virtualization-based security).
- **Hybrid kernel**: not a pure monolithic or microkernel. Core parts run in one kernel space for speed, but the design is modular.

---

## 5. Layer Diagram

```
+--------------------------------------------+
|  Apps (browser, games, VS Code)            |
+--------------------------------------------+
|  Subsystem DLLs (kernel32, user32, gdi32)  |
+--------------------------------------------+
|  ntdll.dll  (system call gateway)          |   USER MODE
+============================================+
|  System call interface                     |   KERNEL MODE
+--------------------------------------------+
|  ntoskrnl.exe: Kernel + Executive          |
|  (Object, Process, Memory, I/O, Security,  |
|   Cache, Registry managers)                |
+--------------------------------------------+
|  Device drivers  |  win32k.sys             |
+--------------------------------------------+
|  HAL (hal.dll)                             |
+--------------------------------------------+
|  Hardware (CPU, RAM, disk, GPU, ...)       |
+--------------------------------------------+
```

---

## 6. Tools to Explore It

- **Task Manager** and **Process Explorer** (Sysinternals): see processes and handles.
- **WinDbg**: Microsoft's kernel debugger.
- **Book**: *Windows Internals* (Yosifovich, Ionescu, Russinovich, Solomon), the standard reference.

---

## Note

Windows is closed source. These notes come from Microsoft's documented architecture and the published *Windows Internals* book. Exact details change between versions.
