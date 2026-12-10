# Lab 9 — The help-system scavenger hunt
Student: Amantay Marzhan
Machine: Windows 11 Host, PowerShell 7.7.1 & CMD
Date: 10.12.2026

## What I did
Updated the built-in PowerShell 7 help files using `Update-Help -UICulture en-US -ErrorAction SilentlyContinue` and answered all fifteen questions using only local help commands (`Get-Command`, `Get-Help`, `Get-Member`, `Get-Alias`, and `about_*` topics) with no web search. Then I checked three equivalent tasks in CMD (`help` and `<command> /?`) and saved the raw outputs to `evidence/cmd-equivalents.txt`.

## Result

### Part 1: Fifteen PowerShell Questions

#### Q1
**Answer:** Cmdlet `Stop-Service`, parameter `-Force`.
**Path:** `Get-Command *service*` -> `Get-Help Stop-Service -Examples` -> `Get-Help Stop-Service -Parameter Force`

#### Q2
**Answer:** `Get-Command -Noun Process`
**Path:** `Get-Help Get-Command` -> `Get-Help Get-Command -Parameter Noun` -> `Get-Command -Noun Process`

#### Q3
**Answer:** `-Recurse` (to enter subfolders) and `-Depth` (to limit recursion levels).
**Path:** `Get-Help Get-ChildItem -Examples` -> `Get-Help Get-ChildItem -Parameter Recurse` -> `Get-Help Get-ChildItem -Parameter Depth`

#### Q4
**Answer:** `Get-ChildItem -Hidden` (or `Get-ChildItem -Attributes Hidden`).
**Path:** `Get-Help Get-ChildItem -Parameter *` -> `Get-Help Get-ChildItem -Parameter Hidden` -> `Get-Help Get-ChildItem -Parameter Attributes`

#### Q5
**Answer:** `?` = `Where-Object`, `%` = `ForEach-Object`, `sort` = `Sort-Object`.
**Path:** `Get-Command *alias*` -> `Get-Help Get-Alias -Examples` -> `Get-Alias ?, %, sort`

#### Q6
**Answer:** `Get-Content` with parameter `-Tail 10` (alias `-Last 10`).
**Path:** `Get-Command *content*` -> `Get-Help Get-Content -Parameter *` -> `Get-Help Get-Content -Parameter Tail`

#### Q7
**Answer:** Topic `about_Comparison_Operators`, operator `-ceq`.
**Path:** `Get-Help about_*` -> `Get-Help about_Comparison_Operators`

#### Q8
**Answer:** `WorkingSet` (or `WS`, in bytes; also `WorkingSet64`), found via `Get-Process | Get-Member -MemberType Property`.
**Path:** `Get-Command *member*` -> `Get-Help Get-Member -Examples` -> `Get-Process | Get-Member -MemberType Property`

#### Q9
**Answer:** `Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 5 -Property Name, CPU`
**Path:** `Get-Help Sort-Object -Examples` -> `Get-Help Select-Object -Parameter First` -> `Get-Help Select-Object -Parameter Property`

#### Q10
**Answer:** Cmdlet `Test-NetConnection`, parameter `-Port`.
**Path:** `Get-Command *NetConnection*` -> `Get-Help Test-NetConnection -Examples` -> `Get-Help Test-NetConnection -Parameter Port`

#### Q11
**Answer:** Cmdlet `Import-Csv`, parameter `-Delimiter ';'`.
**Path:** `Get-Command *csv*` -> `Get-Help Import-Csv -Examples` -> `Get-Help Import-Csv -Parameter Delimiter`

#### Q12
**Answer:** Checked via `Get-ExecutionPolicy -List` (`MachinePolicy: Undefined`, `UserPolicy: Undefined`, `Process: Undefined`, `CurrentUser: Undefined`, `LocalMachine: RemoteSigned`); scopes are explained in `about_Execution_Policies`.
**Path:** `Get-Command *ExecutionPolicy*` -> `Get-Help Get-ExecutionPolicy -Parameter List` -> `Get-ExecutionPolicy -List` -> `Get-Help about_Execution_Policies`

#### Q13
**Answer:** `Get-WinEvent -LogName System -MaxEvents 20`
**Path:** `Get-Command *event*` -> `Get-Help Get-EventLog` (not found in PowerShell 7) -> `Get-Help Get-WinEvent -Examples` -> `Get-Help Get-WinEvent -Parameter MaxEvents`

#### Q14
**Answer:** Type `System.DateTime`, method `.AddDays(30)` (e.g., `(Get-Date).AddDays(30)`).
**Path:** `Get-Date | Get-Member` -> `Get-Help Get-Date -Examples`

#### Q15
**Answer:** `-WhatIf`, documented in `about_CommonParameters`.
**Path:** `Get-Help Stop-Process -Full` -> `Get-Help about_CommonParameters`

---

### Part 2: Three Equivalents in CMD

#### Q3 (Subfolders and recursion depth)
* **CMD Command:** `dir /s` (no parameter to limit recursion depth exists in CMD).
* **Path:** `help` -> `dir /?` (lists `/S` for subdirectories, with no switch for depth).

#### Q5 (Aliases `?`, `%`, `sort`)
* **CMD Command:** No built-in command alias equivalent (`doskey /macros` only handles user-defined macros; `sort` is a standalone external executable `sort.exe`, while `?` and `%` do not exist as command aliases).
* **Path:** `help` -> `doskey /?` -> `sort /?`

#### Q10 (Check whether a remote TCP port is open)
* **CMD Command:** No built-in CMD equivalent (`netstat` only lists local connections and ports, and the `telnet` client is not installed by default on Windows 11).
* **Path:** `help` -> `netstat /?` -> `telnet /?`

---

### Part 3: Which Shell Was Harder and Why
CMD was much harder to get an answer out of, specifically in Q3, Q5, and Q10. In PowerShell 7, `Get-Command *NetConnection*` and `Get-Help Get-ChildItem -Full` gave clear parameter sentences and working code examples (Example 8 directly demonstrated `-Depth 2`), while `about_*` topics explained concepts like common parameters and execution policy scopes. In CMD, `help` only prints an unsearchable list of command names and `<command> /?` dumps a single screen of single-letter switches with zero examples — for Q3, `dir /?` does not mention depth at all, so I had to read every switch manually just to establish that CMD has no equivalent, and for Q10 I hit a dead end because `telnet /?` failed as an unrecognized command.

## What did not work the first time
1. **PowerShell 5.1 instead of 7.x and broken `Win + X` shortcut:** Opening PowerShell via `Win + X` failed due to a missing `Windows PowerShell 5.1.lnk` shortcut, and the built-in console ran version 5.1. Installing PowerShell 7.7.1 from the Microsoft Store and creating the missing shortcut resolved both issues.
2. **`winget install` source error (`0x8a15000f`):** Running `winget install --id Microsoft.PowerShell -e` failed due to a broken local source cache, so I installed PowerShell 7 directly via the Microsoft Store.
3. **`Get-EventLog` missing in Q13:** Initially checking `Get-Help Get-EventLog` failed because the legacy cmdlet was removed in PowerShell 7; running `Get-Command *event*` pointed to `Get-WinEvent -MaxEvents 20`.
4. **CMD output encoding (`CP866` vs `UTF-8`):** Redirecting localized CMD help directly with `>` produced unreadable characters in UTF-8 viewers, so I decoded the output from code page 866 and saved `evidence/cmd-equivalents.txt` as UTF-8.

## Evidence
* [evidence/cmd-equivalents.txt](evidence/cmd-equivalents.txt) — raw CMD built-in help outputs (`dir /?`, `help`, `doskey /?`, `sort /?`, `netstat /?`, `telnet /?`) used for Q3, Q5, and Q10.
