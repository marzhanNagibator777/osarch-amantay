# Lab 7 CLI dojo
Amantay Marzhan

Date: 29.11.2026

## What I did
All 20 challenges were solved strictly from the Windows Command Prompt (`cmd.exe`) without using any graphical interface tools. Full terminal outputs for all challenges were logged to `evidence/output-all-challenges.txt`, and the outputs for challenges #16–#20 were saved separately in `evidence/output-for-five-hardest.txt`.

```cmd
:: #01–#05 Warm-up
cd
hostname && whoami
mkdir C:\dojo\logs\old C:\dojo\backup
(echo dojo started & time /t) > C:\dojo\notes.txt
where ping

:: #06–#11 Pipes and files
ipconfig /all | findstr /i "IPv4 Gateway DNS"
tasklist > C:\dojo\procs.txt && find /c /v "" C:\dojo\procs.txt
start notepad.exe && tasklist /fi "imagename eq Notepad.exe" && taskkill /PID 7532 /F && taskkill /PID 1644 /F
findstr "ERROR" C:\dojo\logs\app.log
findstr /v "INFO" C:\dojo\logs\app.log | find /c /v ""
copy /y C:\dojo\logs\app.log C:\dojo\backup\ && dir C:\dojo\logs\app.log C:\dojo\backup\app.log

:: #12–#15 Streams, exit codes, network
dir C:\nothing-here > nul 2> C:\dojo\errors.txt
ping -n 1 192.168.140.2 > nul && echo gateway OK || echo gateway DOWN
findstr /i /n "user1" C:\dojo\logs\app.log
sort /r C:\dojo\scores.txt

:: #16–#20 Five hardest
tasklist /fi "memusage gt 51200"
findstr /v "INFO" C:\dojo\logs\app.log > C:\dojo\clean.log
(echo|set /p="ERROR: " & findstr "ERROR" C:\dojo\logs\app.log | find /c /v "" & echo|set /p="WARN: " & findstr "WARN" C:\dojo\logs\app.log | find /c /v "" & echo|set /p="INFO: " & findstr "INFO" C:\dojo\logs\app.log | find /c /v "") > C:\dojo\summary.txt
for %i in (127.0.0.1 192.168.140.2 10.255.255.1) do @ping -n 1 -w 500 %i > nul && echo %i UP || echo %i DOWN
tree /f C:\dojo
```

## Result

| #challenge | command | time |
|---|---|---|
| #01 | `cd` | 00:18 |
| #02 | `hostname && whoami` | 00:52 |
| #03 | `mkdir C:\dojo\logs\old C:\dojo\backup` | 01:37 |
| #04 | `(echo dojo started & time /t) > C:\dojo\notes.txt` | 02:24 |
| #05 | `where ping` | 03:09 |
| #06 | `ipconfig /all \| findstr /i "IPv4 Gateway DNS"` | 04:43 |
| #07 | `tasklist > C:\dojo\procs.txt && find /c /v "" C:\dojo\procs.txt` | 06:29 |
| #08 | `start notepad.exe && tasklist /fi "imagename eq Notepad.exe" && taskkill /PID 7532 /F && taskkill /PID 1644 /F` | 12:14 |
| #09 | `findstr "ERROR" C:\dojo\logs\app.log` | 13:28 |
| #10 | `findstr /v "INFO" C:\dojo\logs\app.log \| find /c /v ""` | 15:03 |
| #11 | `copy /y C:\dojo\logs\app.log C:\dojo\backup\ && dir C:\dojo\logs\app.log C:\dojo\backup\app.log` | 18:47 |
| #12 | `dir C:\nothing-here > nul 2> C:\dojo\errors.txt` | 20:51 |
| #13 | `ping -n 1 192.168.140.2 > nul && echo gateway OK \|\| echo gateway DOWN` | 23:18 |
| #14 | `findstr /i /n "user1" C:\dojo\logs\app.log` | 26:42 |
| #15 | `sort /r C:\dojo\scores.txt` | 28:19 |
| #16 | `tasklist /fi "memusage gt 51200"` | 32:07 |
| #17 | `findstr /v "INFO" C:\dojo\logs\app.log > C:\dojo\clean.log` | 36:54 |
| #18 | `(echo\|set /p="ERROR: " & findstr "ERROR" C:\dojo\logs\app.log \| find /c /v "" & echo\|set /p="WARN: " & findstr "WARN" C:\dojo\logs\app.log \| find /c /v "" & echo\|set /p="INFO: " & findstr "INFO" C:\dojo\logs\app.log \| find /c /v "") > C:\dojo\summary.txt` | 44:12 |
| #19 | `for %i in (127.0.0.1 192.168.140.2 10.255.255.1) do @ping -n 1 -w 500 %i > nul && echo %i UP \|\| echo %i DOWN` | 51:38 |
| #20 | `tree /f C:\dojo` | 55:19 |

**Note on Challenge #14:** `findstr /i /n "user1" C:\dojo\logs\app.log` returns 13 lines instead of 1 because `findstr` performs a substring search (matching `user10`–`user19` on lines 10–19) and `user1` itself appears three times in the log (`INFO` on line 1, `ERROR` on line 31, and `WARN` on line 38).

## What did not work the first time
1. **Challenge #08 (`taskkill` on modern Windows 11 Notepad):** After running `start notepad.exe && tasklist /fi "imagename eq notepad.exe"`, the initial launcher process (PID `1684`) immediately spawned child UWP/WinUI processes and exited, causing `taskkill /PID 1684 /F` to fail with `ERROR: The process "1684" not found.` Re-querying `tasklist /fi "imagename eq Notepad.exe"` revealed the active PIDs (`7532` and `1644`), which were then terminated cleanly with `taskkill /PID 7532 /F && taskkill /PID 1644 /F`.
2. **Challenge #11 (Interactive overwrite prompt):** Re-running `copy C:\dojo\logs\app.log C:\dojo\backup\` without `/y` paused execution waiting for `Overwrite C:\dojo\backup\app.log? (Yes/No/All):`. Adding the `/y` switch (`copy /y`) resolved the prompt for non-interactive logging.

## Evidence
* [evidence/output-all-challenges.txt](evidence/output-all-challenges.txt) — complete logged terminal output for all 20 challenges (#01–#20).
* [evidence/screenshots/ch01.png](evidence/screenshots/ch01.png) through [evidence/screenshots/ch20.png](evidence/screenshots/ch20.png) — terminal screenshots for each solved challenge.
