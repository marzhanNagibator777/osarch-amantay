# Lab 6 Live processes and memory pressure
Amantay Marzhan
Machine: Host OS (Windows), Guests (Windows 11 Eval, Ubuntu Server 26.04)
Date: 22.11.2026

## What I did
1. Ran `ping -t 127.0.0.1` on the Windows guest and recorded its metrics in Task Manager and Process Explorer.
2. Ran `ping 127.0.0.1 > /dev/null &` on the Linux guest and recorded its metrics using `htop` and `ps -o pid,ppid,user,cmd -C ping`.
3. Counted open file descriptors for the Linux process using:
   `sudo ls -1 /proc/$(pgrep -x ping)/fd | wc -l`
4. Started a memory pressure test on Linux using a Python script:
   `python3 -c "import time; a=[]; while True: a.append(b'x'*100_000_000); print(len(a)*100, 'MB', flush=True); time.sleep(1)"`
5. Monitored RAM and Swap usage with `watch -n 1 free -h` before, during, and after the script execution.
6. Extracted the OOM killer intervention log using:
   `sudo dmesg -T | grep -iE 'out of memory|oom|killed process'`
7. Checked the Windows System event log for ID 2004 using PowerShell:
   `Get-WinEvent -FilterHashtable @{LogName='System'; Id=2004} | Select-Object -First 5 TimeCreated, ProviderName, Message`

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
* Task Manager's default "Memory" column reports only the *Private Working Set* (`520 K`), hiding shared memory. Process Explorer shows the full *Working Set* (`5,376 K`), which includes shared DLLs.
* The same network utility uses `90` Handles in Windows (where the Object Manager counts registry keys, synchronization events, and threads as handles), compared to only `5` File Descriptors in Linux (which only counts files and sockets).
* During the Linux memory stress test, RAM exhaustion forced `737Mi` into Swap (causing thrashing) until the kernel's `oom-killer` terminated `python3` (PID `3189`) and restored available RAM to `1.2Gi`. On Windows, querying the `System` log for Event ID `2004` returned no `Resource-Exhaustion-Detector` events (only an older `Microsoft-Windows-Setup` log entry), as Windows relies on `pagefile.sys` expansion rather than immediate process termination.

## What did not work the first time
1. **VMware "File Not Found" Error:** Initially, VMware Workstation couldn't open my VMs because Windows OneDrive sync shifted the default `Documents` folder path. I located the `.vmx` files in `C:\Users\Admin\Documents\Virtual Machines`, re-added them to the library, and selected "I Moved It".
2. **Architecture Versioning Issue:** Launching Process Explorer initially failed because I ran `procexp64a.exe` (compiled for ARM). Switching to `procexp64.exe` solved the issue.
3. **Linux Permission Denied on File Descriptors:** Running `ls -l /proc/$(pgrep -x ping)/fd | wc -l` returned `Permission denied` because `ping` uses raw sockets protected by `root`. Adding `sudo` resolved the error.

## Evidence
* [evidence/task-manager.png](evidence/task-manager.png) — Proves PID `1320`, Private Working Set (`520 K`), full Working Set (`5,384 K`), and `90` Handles in Windows Task Manager.
* [evidence/process-explorer.png](evidence/process-explorer.png) — Proves Working Set (`5,376 K`), Private Bytes (`892 K`), Virtual Size, and PPID (`9276`) in Process Explorer.
* [evidence/htop.png](evidence/htop.png) — Proves PID `2302` and memory footprint (`VIRT` 8068 KB, `RES` 3188 KB, `SHR` 3024 KB) in Linux.
* [evidence/memory-pressure.txt](evidence/memory-pressure.txt) — Output of `free -h` before, during, and after the stress test proving Swap usage (`737Mi`) and RAM recovery (`1.2Gi`).
* [evidence/kernel-log-extract.txt](evidence/kernel-log-extract.txt) — Kernel `dmesg` output proving `oom-killer` terminated `python3` (PID `3189`).
