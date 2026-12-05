# Lab 8 — Bandit 0–12
Student: Amantay Marzhan
Machine: Ubuntu Server 26.04.1 LTS VM -> bandit.labs.overthewire.org:2220
Date: 05.12.2026

## What I did
Connected to the OverTheWire Bandit server on port `2220` and solved levels 0 to 12. I saved the passwords locally in `~/pass*.txt` outside the repository, then wrote `scripts/bandit.sh` to automate the SSH connection and checked it with ShellCheck.

## Result

| Level | Command | Reasoning |
|---|---|---|
| 0 | `ssh bandit0@bandit.labs.overthewire.org -p 2220` | Normal SSH uses port 22, so `-p 2220` is needed to reach the Bandit server. |
| 1 | `cat ./-` | A single `-` tells `cat` to read from keyboard input instead of a file, so `./-` makes it treat `-` as a file in the current folder. |
| 2 | `cat "./--spaces in this filename--"` | Quotes keep the spaces together as one filename, and `./` stops `--` from being read as a command flag. |
| 3 | `ls -la inhere && cat inhere/...Hiding-From-You` | Files starting with a dot (`.`) are hidden from regular `ls`, so `-a` shows `...Hiding-From-You` inside `inhere`. |
| 4 | `file ./inhere/-* && cat ./inhere/-file07` | All ten files look similar by name, so `file` checks their contents and finds the only readable `ASCII text` file (`-file07`). |
| 5 | `find inhere -type f -size 1033c ! -executable -exec cat {} +` | `find` searches through all subfolders in `inhere` for a regular file that is exactly 1033 bytes (`1033c`) and not executable, which leaves only `inhere/maybehere07/.file2`. |
| 6 | `find / -type f -user bandit7 -group bandit6 -size 33c 2>/dev/null` | Searching the whole system `/` prints lots of `Permission denied` errors, so `2>/dev/null` hides those errors and shows only the 33-byte file owned by `bandit7` and group `bandit6`. |
| 7 | `grep "millionth" data.txt` | `data.txt` has thousands of lines, so `grep` searches for the word `millionth` and prints just that line with the password. |
| 8 | `sort data.txt \| uniq -u` | `uniq -u` only compares lines that sit next to each other, so `sort` groups duplicate lines together first and leaves the one line that appears once. |
| 9 | `strings data.txt \| grep "==="` | `data.txt` is a binary file, so `strings` pulls out readable text and `grep "==="` finds the line marked with `=` signs. |
| 10 | `base64 -d data.txt` | The text in `data.txt` is encoded in Base64, and `-d` decodes it back into plain text. |
| 11 | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | The letters are shifted by 13 places (ROT13), so `tr` maps each letter back by 13 positions in the alphabet. |
| 12 | `cd "$(mktemp -d)" && xxd -r ~/data.txt > data` (then repeated `file` with `gunzip`, `bunzip2`, and `tar` across `data5.bin`, `data6.bin`, and `data8.bin` until `cat data`) | The home folder is read-only and `/tmp` is shared with other players, so `mktemp -d` creates a private temp folder, `xxd -r` turns the hex dump back into a binary file, and `file` shows whether to unpack the next layer with `gunzip`, `bunzip2`, or `tar` (8 layers in total). |

## What did not work the first time
1. **Thought the VM froze during SSH login:** When SSH asked for the password, nothing appeared on the screen while I typed. I forgot that Linux hides password characters for security, thought the VM had hung, and rebooted it before realizing I just needed to type the password and press Enter.
2. **Level 2 (`cat "spaces in this filename"` failed):** I typed `cat "spaces in this filename"` without the dashes and got `No such file or directory`. Looking closer at `ls`, the file actually had `--` on both ends (`--spaces in this filename--`), so I needed `cat "./--spaces in this filename--"`.
3. **ShellCheck `SC1128` warning:** I accidentally left an empty line at the top of `scripts/bandit.sh`, so `#!/usr/bin/env bash` ended up on line 2 and ShellCheck failed. Removing the blank line with `sed` fixed it (`exit code: 0`).

## Evidence
* [scripts/bandit.sh](scripts/bandit.sh) — executable bash script that checks the level argument and connects to Bandit on port `2220`.
* [evidence/script-run-no-argument.txt](evidence/script-run-no-argument.txt) — shows the usage error on `stderr` and `exit code: 1` when run with no arguments.
* [evidence/script-run-level-5.txt](evidence/script-run-level-5.txt) — recorded session connecting to `bandit5` and running `whoami`, `pwd`, and `ls -la`.
* [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) — shows `shellcheck scripts/bandit.sh` finished with `exit code: 0`.
