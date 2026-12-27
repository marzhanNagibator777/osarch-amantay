# Ticket 4 — "HR sent a spreadsheet and it is a disaster"

Date: 27.12.2026

## 1. What was asked

> From: Aliya B. (HR)
> Subject: staff list
> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed

Aliya asked to "just clean it up", but she also wrote **"every month from now on"**. So fixing the table once in Excel wouldn't work — she needs a PowerShell script she can run again every month with new files.

What was missing from the message and what I decided instead:
- **No hard-coded paths:** I made `-InputPath` and `-OutputDir` mandatory parameters so the script works on any computer, not just mine.
- **Duplicates:** she said "some people are in there twice", so I deduplicated rows by lowercase email and kept the first row.
- **Broken rows:** instead of quietly deleting bad rows (missing fields, impossible dates like `31.02.2023`, or bad salary), the script keeps them, marks `NeedsReview = True`, and writes the reason in `IssueReason`.
- **Department names:** in the raw file the same departments are written differently (`IT`, `it`, `I.T.`, `Information Technology`, `HR`, `hr`, `Human Resources`, `FIN`, `finance`, `Finance`, `ops`, `Ops`, `operations`, `Operations`, `sales`, `SALES`, `Sales`). I mapped them to standard names.
- **Missing file check:** if the input path does not exist, the script prints a clear error message and exits with code `1` instead of crashing.

## 3. What I did

1. Checked the real `input/staff-raw.csv` (4,519 bytes, 47 rows, UTF-8 without BOM).
2. Updated/used `Build-StaffReport.ps1` (8,656 bytes) with:
   - Comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, `.PARAMETER`, `.EXAMPLE`) so `Get-Help` works.
   - Mandatory `-InputPath` and `-OutputDir` parameters.
   - Mapping for IT, HR, Finance, Operations, and Sales.
   - Date parsing for `yyyy-MM-dd`, `dd.MM.yyyy`, `M/d/yyyy`, and `d/M/yyyy`.
   - Flagging unrepairable rows instead of dropping them.
   - Two outputs: `output/staff-clean.csv` and `output/staff-report.html` grouped by department with totals.
3. Ran it on my machine:

```powershell
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```

Output summary (same on my laptop and on my friend's laptop):
- **Rows in:** `47`
- **Duplicates removed:** `5`
- **Unique rows exported:** `42`
- **Flagged as unrepairable:** `4`

## 4. Evidence

- [evidence/get-help-output.txt](evidence/get-help-output.txt) — proves `Get-Help .\Build-StaffReport.ps1 -Full` works.
- [evidence/run-on-another-machine.txt](evidence/run-on-another-machine.txt) — my friend ran the exact same `Build-StaffReport.ps1` (8,656 bytes) on the exact same `staff-raw.csv` (4,519 bytes) on Windows PowerShell 5.1 and got 47 in, 5 duplicates removed, 42 unique, 4 flagged.
- [evidence/missing-file-error.txt](evidence/missing-file-error.txt) — shows the error message and exit code `1` when the input file doesn't exist.
- [output/staff-clean.csv](output/staff-clean.csv) — cleaned CSV with 42 unique rows and `NeedsReview`/`IssueReason` columns.
- [output/staff-report.html](output/staff-report.html) — HTML report grouped by department with totals and highlighted flagged rows.

## 5. What I would do differently

At first I accidentally used the wrong CSV file (`staff.csv` from Lab 10 with 25 rows) instead of `staff-raw.csv` from Ticket 4 (47 rows), and tested an older copy of the script on another computer. Next time I will check file sizes and row counts right away before generating reports and screenshots.
