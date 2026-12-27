# Labs 11 + 12 — One tool, two shells, one new employee

Host: Windows + Ubuntu Server 26.04.1 LTS VM
Date: 27.12.2026

## 1. How to run it

| # | Entry | bash (Ubuntu) | PowerShell (Windows) | Marked in |
|---|---|---|---|---|
| 1 | Disk usage | `./scripts/tool.sh disk` | `.\scripts\tool.ps1 -Action Disk` | Lab 11 |
| 2 | Who is logged on | `./scripts/tool.sh users` | `.\scripts\tool.ps1 -Action Users` | Lab 11 |
| 3 | Show one account and its groups | `./scripts/tool.sh check dabenova` | `.\scripts\tool.ps1 -Action Check -UserName dabenova` | Lab 11 |
| 4 | Onboard a new employee | `sudo ./scripts/tool.sh newuser dabenova` | `.\scripts\tool.ps1 -Action NewUser -UserName dabenova` (as Administrator) | Lab 12 |
| — | Menu | `./scripts/tool.sh` | `.\scripts\tool.ps1` | Lab 11 |
| — | Help | `./scripts/tool.sh -h` | `Get-Help .\scripts\tool.ps1 -Examples` | Lab 11 |

## 2. End state (Lab 12)

| Item | Linux (Ubuntu) | Windows | Why |
|---|---|---|---|
| Account | `dabenova` | `dabenova` | Same username on both systems, checked with `^[a-z][a-z0-9]{2,15}$`. |
| Groups | `dabenova` + `staff` | `Пользователи` (SID `S-1-5-32-545`) + `staff` | `Users`/`Пользователи` lets the person log in normally; `staff` is for regular employees and shared folders. |
| Admin rights | Not in `sudo` | Not in `Administrators` | Least privilege — a new employee does not need admin rights to work. |
| Home directory | `/home/dabenova`, mode `750` | Created at first logon | `750` keeps other regular users out of her home folder. |
| Password | Set at creation, changed at first login (`chage -d 0`) | Same (`/logonpasswordchg:yes`) | So she sets her own password and I do not keep knowing it. |

## 3. Which shell was easier

- **Entry 1 (`disk`):** `df -h` in bash immediately shows usage percentages, while `Get-PSDrive -PSProvider FileSystem` in PowerShell gives neat GB values as objects.
- **Entry 2 (`users`):** bash (`who`) was easier because it works out of the box. On Windows, `quser` was missing on my edition, so I had to add a fallback to `(Get-CimInstance Win32_ComputerSystem).UserName`.
- **Entry 3 (`check`):** bash (`id`) was much easier because it prints UID and all groups on one short line. On Windows, `net user` prints a long localized block where I have to look for the group names manually.
- **Entry 4 (`newuser`):** bash was simpler with `useradd -m -s /bin/bash -G staff` and `chmod 750`. In PowerShell 7 I had to deal with `WinPSCompatSession` for `LocalAccounts` and look up the Russian `Пользователи` group by SID `S-1-5-32-545`.

## 4. What did not work the first time

1. **`quser` was not found on Windows:** `.\scripts\tool.ps1 -Action Users` threw an error because `quser` is missing here. I added a `Get-Command quser` check with a fallback to `Win32_ComputerSystem`.
2. **Russian group name on Windows:** `Add-LocalGroupMember -Group 'Users'` failed with `Группа Users не найдена`. I fixed it by looking up the group via SID `S-1-5-32-545` (`Пользователи`).
3. **Scheduled task error `2147942402`:** Task Scheduler could not find `pwsh.exe` from the Store install, so `disk.log` was not created. Switching the task action to built-in `powershell.exe` fixed it (`LastTaskResult: 0`).
4. **Wrong password at `sudo` prompt:** On Ubuntu I accidentally typed the new user's password when `sudo` asked for my own `marzhan` password. After re-running with my password first, `dabenova` was created fine.

## Evidence

- [evidence/session-linux.txt](evidence/session-linux.txt) — menu, entries 1–3, `-h`, 3 bad calls (`exit 2`), and the 4 onboarding runs for `dabenova`.
- [evidence/session-windows.txt](evidence/session-windows.txt) — `Get-Help -Examples`, menu, entries 1–3, `-h`, 3 bad calls (`exit 2`), and the 4 onboarding runs on Windows.
- [evidence/shellcheck.txt](evidence/shellcheck.txt) — `shellcheck scripts/tool.sh` result (`exit 0`).
- [evidence/scheduled.txt](evidence/scheduled.txt) — Linux `cron` log (3 runs) and Windows Scheduled Task `Lab11-Disk` (`LastTaskResult: 0`, 6 runs).
