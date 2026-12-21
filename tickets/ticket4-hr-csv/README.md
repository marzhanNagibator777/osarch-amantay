# Ticket 4 — HR sent a spreadsheet and it is a disaster

## 1. What was asked
> From: Aliya B. (HR)
> Subject: staff list
> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed
The phrase "every month from now on" means Aliya does not need a one-off manually cleaned spreadsheet — she needs a reusable, portable PowerShell tool that can process any new HR export with no code edits. The request also leaves out which fields are required, how duplicates should be defined (case/whitespace differences), which department spellings are canonical, which date formats are unambiguous, and what to do with unrepairable rows. I would have asked HR for the official department list and date standard; instead, I assumed the canonical departments are `IT`, `Finance`, `HR`, `Sales`, and `Logistics`, accepted `yyyy-MM-dd` and `dd.MM.yyyy`, deduplicated by normalised email (falling back to `EmployeeId`), and flagged unrepairable rows with explicit reasons rather than dropping them silently.

## 3. What I did
1. Built `Build-StaffReport.ps1` as a reusable tool with mandatory `-InputPath` and `-OutputDir` parameters so no hardcoded local paths appear anywhere in the script.
2. Added comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, `.PARAMETER`, `.EXAMPLE`) so `Get-Help .\Build-StaffReport.ps1 -Full` works natively.
3. Added an explicit file-existence check (`Test-Path -Path $InputPath -PathType Leaf`) that prints a clear error message and exits with code `1` instead of throwing a stack trace when the input file is missing.
4. Normalised whitespace, lowercased emails, mapped department variants via a lookup table, parsed unambiguous dates with `TryParseExact` (`InvariantCulture`), removed duplicates (`2` removed from `25` rows on the local copy), and flagged unrepairable rows (`3` flagged, `20` OK; check: `20 + 3 + 2 = 25`).
5. Exported `output/staff-clean.csv` with UTF-8 BOM (`Export-Csv -Encoding utf8BOM`) for Excel compatibility and assembled a readable department-grouped HTML report (`output/staff-report.html`) using `ConvertTo-Html -Fragment`.
6. Tested portability on a partner's machine (`KOMPUTER`, PowerShell 7.7.1) from `C:\Users\Asus\Downloads`, where the script processed `47` rows (`38` OK + `4` flagged + `5` duplicates removed) and wrote both output files without errors.

    .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output

**Why these choices:** Using parameters instead of hardcoded paths allows HR or another colleague to run the script on any machine without editing code. Flagging bad rows instead of deleting them ensures every single input row is accounted for (`25 = 20 OK + 3 flagged + 2 duplicates`).

## 4. Evidence
* [evidence/get-help-output.txt](evidence/get-help-output.txt) — full output of `Get-Help .\Build-StaffReport.ps1 -Full` proving comment-based help works.
* [evidence/missing-file-error.txt](evidence/missing-file-error.txt) — output when passed a non-existent CSV path, showing the clean error message and `Exit code: 1`.
* [evidence/run-on-another-machine.txt](evidence/run-on-another-machine.txt) — output from running the script on a partner's machine (`KOMPUTER`, PowerShell 7.7.1): `Rows in: 47 | duplicates removed: 5 | flagged: 4 | OK: 38`.
* [output/staff-clean.csv](output/staff-clean.csv) — cleaned CSV export with `Status` and `Issue` columns.
* [output/staff-report.html](output/staff-report.html) — grouped HTML report with summary counts and flagged rows section.

## 5. What I would do differently
In PowerShell, `[Console]::Error.WriteLine` is not captured by `2>&1` redirection inside the same session; next time I would use `Write-Error` cleanly so error redirection works seamlessly in automated tests, and I would remove the obsolete `-NoTypeInformation` switch on `Export-Csv` for PowerShell 7.7+.
