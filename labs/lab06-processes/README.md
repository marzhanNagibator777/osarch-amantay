# Lab 6 Live processes and memory pressure

## What I did
1. Ran `ping -t 127.0.0.1` on the Windows guest and found its metrics in Task Manager and Process Explorer.
2. Ran `ping 127.0.0.1 > /dev/null &` on the Linux guest and found its metrics using `htop`.
3. Counted open file descriptors for the Linux process using:
   `sudo ls -1 /proc/$(pgrep -x ping)/fd | wc -l`
4. Started a memory pressure test on Linux using a Python script:
   `python3 -c "import time; a=[]; while True: a.append(b'x'*100_000_000); print(len(a)*100, 'MB', flush=True); time.sleep(1)"`
5. Monitored RAM and Swap usage with `watch -n 1 free -h` before, during, and after the script execution.
6. Extracted the OOM killer intervention log using:
   `sudo dmesg -T | grep -iE 'out of memory|oom|killed process'`
7. Checked the Windows System event log for ID 2004 using PowerShell:
   `Get-WinEvent -FilterHashtable @{LogName='System'; Id=2004}`

## Result
Comparison of the same process (`ping`) across three different tools:

| Metric | Windows Task Manager | Windows Process Explorer | Linux `htop` / `ps` |
| :--- | :--- | :--- | :--- |
| **PID / PPID** | PID `1320` | PID `1320` / PPID `9276` | PID `2302` / PPID `1918` |
| **Physical Memory** | Working set: `5,384 K` <br> (Private: `520 K`) | Working Set: `5,376 K` | `RES`: `3,188 KB` <br> (`SHR`: `3,024 KB`) |
| **Private / Committed** | Commit size: `900 K` | Private Bytes: `892 K` | - |
| **Virtual Memory** | - | Virtual Size: `2,151,730,376 K` | `VIRT`: `8,068 KB` |
| **Descriptors** | `90` Handles | `90` Handles | `5` File Descriptors |

**Disagreements & Observations:**
* Task Manager's default "Memory" column shows only the *Private Working Set* (520 K), hiding shared memory. Process Explorer shows the true *Working Set* (5,376 K) which includes shared DLLs.
* The same simple network process requires 90 Handles in Windows (because Windows counts events, registry keys, and threads as handles), but only 5 File Descriptors in Linux (which only counts actual files and sockets).

## What did not work the first time
1. **VMware "File Not Found" Error:** Initially, VMware Workstation couldn't launch my VMs because Windows OneDrive sync moved the default `Documents` path. I had to locate the `.vmx` files in the local `C:\Users\Admin\Documents\Virtual Machines` directory and re-add them.
2. **Architecture Versioning Issue:** When trying to launch Process Explorer, it failed to run. I realized I accidentally launched `procexp64a.exe` (compiled for ARM). Switching to the standard `procexp64.exe` fixed the issue.
3. **Linux Permission Denied on File Descriptors:** When counting the file descriptors for `ping` using `ls -l /proc/.../fd`, I received a `Permission denied` error because the directory is protected by root. Prepending `sudo` bypassed this restriction.

## Evidence
* `task-manager.png` — Proves the metrics hidden by default in Task Manager.
* `process-explorer.png` — Proves the true Working Set and Handle count in Windows.
* `htop.png` — Proves the memory mapping (`VIRT`, `RES`, `SHR`) in Linux.
* `memory-pressure.txt` — Output of `free -h` proving Swap thrashing and RAM recovery after OOM.
* `kernel-log-extract.txt` — Proves the Linux kernel deliberately killed `python3` to save the OS.
