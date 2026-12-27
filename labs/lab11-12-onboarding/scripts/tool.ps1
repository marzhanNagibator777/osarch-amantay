<#
.SYNOPSIS
    Small admin tool to inspect machine state and onboard a new employee.

.DESCRIPTION
    Supports four actions: Disk, Users, Check, and NewUser.
    Can be called with parameters (non-interactive) or without parameters (interactive menu).
    Validates user names with ^[a-z][a-z0-9]{2,15}$ and exits with code 2 on bad input
    or code 3 if the account already exists.

.PARAMETER Action
    Action to perform: Disk, Users, Check, or NewUser.

.PARAMETER UserName
    Target local account name (3-16 lowercase letters or digits, starting with a letter).

.EXAMPLE
    .\tool.ps1 -Action Disk

.EXAMPLE
    .\tool.ps1 -Action Check -UserName dabenova

.EXAMPLE
    .\tool.ps1 -Action NewUser -UserName dabenova
#>
param(
    [string]$Action,
    [string]$UserName
)

$ErrorActionPreference = 'Stop'

# PowerShell 7 compatibility: ensure LocalAccounts module is available
if ($PSVersionTable.PSVersion.Major -ge 7) {
    Import-Module Microsoft.PowerShell.LocalAccounts -UseWindowsPowerShell -ErrorAction SilentlyContinue | Out-Null
}

function Show-Usage {
    Write-Host "Usage:"
    Write-Host "  .\tool.ps1 -Action Disk"
    Write-Host "  .\tool.ps1 -Action Users"
    Write-Host "  .\tool.ps1 -Action Check -UserName <user>"
    Write-Host "  .\tool.ps1 -Action NewUser -UserName <user>"
    Write-Host "  .\tool.ps1   (interactive menu)"
}

function Test-UserNameValid {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) {
        Write-Host "tool.ps1: give a user name, for example: .\tool.ps1 -Action Check -UserName dabenova"
        exit 2
    }
    if ($Name -cnotmatch '^[a-z][a-z0-9]{2,15}$') {
        Write-Host "tool.ps1: user name must be 3-16 lowercase letters or digits, got '$Name'"
        exit 2
    }
}

function Invoke-Disk {
    Get-PSDrive -PSProvider FileSystem
}

function Invoke-Users {
    if (Get-Command quser -ErrorAction SilentlyContinue) {
        quser
    } else {
        (Get-CimInstance Win32_ComputerSystem).UserName
    }
}

function Invoke-Check {
    param([string]$Name)
    Test-UserNameValid -Name $Name
    net user $Name
}

function Test-IsAdmin {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-NewUser {
    param([string]$Name)
    Test-UserNameValid -Name $Name

    if (-not (Test-IsAdmin)) {
        Write-Host "tool.ps1: run PowerShell as Administrator to create accounts; nothing changed."
        exit 1
    }

    if (Get-LocalUser -Name $Name -ErrorAction SilentlyContinue) {
        Write-Host "tool.ps1: account '$Name' already exists; nothing changed."
        exit 3
    }

    if (-not (Get-LocalGroup -Name 'staff' -ErrorAction SilentlyContinue)) {
        New-LocalGroup -Name 'staff' -Description 'Standard non-admin employees' | Out-Null
    }

    $pw = Read-Host -AsSecureString "Password for '$Name'"
    New-LocalUser -Name $Name -Password $pw -FullName $Name -Description 'Onboarded via tool.ps1' | Out-Null
    $usersGroup = (Get-LocalGroup -SID 'S-1-5-32-545').Name
    Add-LocalGroupMember -Group $usersGroup -Member $Name -ErrorAction SilentlyContinue
    Add-LocalGroupMember -Group 'staff' -Member $Name
    net user $Name /logonpasswordchg:yes | Out-Null

    Write-Host "tool.ps1: onboarded '$Name' (groups: $usersGroup, staff; password change required at first logon)."
}

if ([string]::IsNullOrWhiteSpace($Action)) {
    Write-Host "=== Admin Tool Menu ==="
    Write-Host "1) disk    - Show disk usage"
    Write-Host "2) users   - Who is logged on"
    Write-Host "3) check   - Show one account and its groups"
    Write-Host "4) newuser - Onboard a new employee"
    Write-Host "q) quit"
    $choice = Read-Host "Select entry"
    switch ($choice.ToLower()) {
        '1'       { $Action = 'Disk' }
        'disk'    { $Action = 'Disk' }
        '2'       { $Action = 'Users' }
        'users'   { $Action = 'Users' }
        '3'       { $Action = 'Check';   $UserName = Read-Host "Enter username" }
        'check'   { $Action = 'Check';   $UserName = Read-Host "Enter username" }
        '4'       { $Action = 'NewUser'; $UserName = Read-Host "Enter username" }
        'newuser' { $Action = 'NewUser'; $UserName = Read-Host "Enter username" }
        'q'       { exit 0 }
        default {
            Write-Host "tool.ps1: '$choice' is not an entry. Use Disk, Users, Check or NewUser."
            exit 2
        }
    }
}

switch ($Action.ToLower()) {
    'disk'    { Invoke-Disk }
    'users'   { Invoke-Users }
    'check'   { Invoke-Check -Name $UserName }
    'newuser' { Invoke-NewUser -Name $UserName }
    '-h'      { Show-Usage; exit 0 }
    'help'    { Show-Usage; exit 0 }
    default {
        Write-Host "tool.ps1: '$Action' is not an entry. Use Disk, Users, Check or NewUser."
        exit 2
    }
}