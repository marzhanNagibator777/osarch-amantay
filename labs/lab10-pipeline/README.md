\# Lab 10 — The Fleet Report



\## How to run it

Requires \*\*PowerShell 7\*\* (`pwsh`) on Windows. Can be executed from any working directory because all paths are built from `$PSScriptRoot`:



&#x20;   cd $HOME

&#x20;   \& 'C:\\Users\\Админ\\osarch-amantay\\labs\\lab10-pipeline\\scripts\\Get-FleetReport.ps1'



\## What was wrong with the input

| Problem | How I found it | Rows | What the script does |

| :--- | :--- | :--- | :--- |

| Duplicate `EmployeeId` (`E1007`, `E1015`) | `Import-Csv .\\input\\staff.csv \\| Group-Object { $\_.EmployeeId.Trim().ToUpper() } \\| Where-Object Count -gt 1` | 2 duplicates (4 rows) | Keeps the first occurrence after normalization and counts the rest |

| Department spelled multiple ways (`it`, `I.T.`, `Information Technology`, ` finance `, `FIN`, `Human Resources`, `sales `) | `Import-Csv .\\input\\staff.csv \\| Group-Object Department -CaseSensitive` | 7 variations | Maps each spelling via a lookup table to `IT`, `Finance`, `HR`, `Sales`, or `Logistics` |

| Whitespace around values and uppercase email (`A.Tulegenova@INNOTECH.KZ`) | `Where-Object { $\_.Email -cne $\_.Email.ToLower() }` | 1 email + trimmed fields | Trims all fields and converts email to lowercase |

| Dates in `dd.MM.yyyy` format (`E1003`, `E1009`, `E1020`) | `Where-Object HireDate -notmatch '^\\d{4}-\\d{2}-\\d{2}$'` | 3 rows | Parses with `TryParseExact` and outputs `yyyy-MM-dd` |

| Ambiguous or impossible dates (`03/04/2023`, `2023-02-30`) | `TryParseExact` validation with `InvariantCulture` | 2 rows (`E1011`, `E1018`) | Flags row (`Status = FLAGGED`) with reason in `Issue` |

| Empty required fields (`EmployeeId`, `Department`, `Hostname`) | `Where-Object { \[string]::IsNullOrWhiteSpace(...) }` | 3 rows (`Arman Dzhaksybekov`, `E1017`, `E1014`) | Flags row with reason in `Issue` |

| Assigned hostname missing from `inventory.csv` (`ALM-SAL-04`, `ALM-FIN-05`, `ALM-HR-03`) | Hashtable lookup against `inventory.csv` + live host | 3 rows | Flags row with `no machine report` |

| Machines in `inventory.csv` with no owner (`ALM-OLD-07`, `ALM-MTG-01`) | Set difference against assigned hostnames | 2 machines | Listed in the "Machines With No Owner" section of the HTML report |



\## Rows

\- \*\*Rows in:\*\* 25

\- \*\*Duplicates removed:\*\* 2

\- \*\*Rows flagged:\*\* 6

\- \*\*Rows OK:\*\* 17

\- \*\*Check:\*\* `25 = 17 + 6 + 2`



\## What did not work the first time

1\. When comparing `FreeDiskGB` and `UptimeDays` as strings from `Import-Csv`, `"7.8" -lt 10` evaluated incorrectly; casting both fields with `\[double]` fixed the "Needs attention" filter.

2\. Pasting a multi-line script using here-strings directly into the terminal caused parser errors because quotes closed early; saving the script directly as a `.ps1` file resolved it.

