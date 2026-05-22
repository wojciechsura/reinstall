<#
.SYNOPSIS
    Zapis i odczyt stanu postępu pomidzy uruchomieniami skryptu.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('State')) { return }
#endregion

function Get-ActionListHash {
    param([Parameter(Mandatory)] [object[]] $Actions)
    $text = ($Actions | ForEach-Object { $_.Id }) -join "`n"
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        ($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') }) -join ''
    }
    finally { $sha.Dispose() }
}

function Reset-State {
    param([Parameter(Mandatory)] [string] $StateFile)
    if (Test-Path $StateFile) {
        $backup = "$StateFile.$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
        Invoke-SideEffect "Move-Item '$StateFile' '$backup'" {
            Move-Item $StateFile $backup
        }
        if (-not $Global:DryRun) {
            Write-Host "Poprzedni stan zarchiwizowany do: $backup" -ForegroundColor DarkYellow
        }
    }
}

function Read-State {
    param(
        [Parameter(Mandatory)] [string] $StateFile,
        [Parameter(Mandatory)] [string] $ExpectedHash
    )
    if (-not (Test-Path $StateFile)) {
        return [pscustomobject] @{
            Hash        = $ExpectedHash
            Actions     = @{}
            HashMismatch = $false
        }
    }
    $raw = Get-Content -Path $StateFile -Raw | ConvertFrom-Json
    $actions = @{}
    if ($raw.Actions) {
        $raw.Actions.PSObject.Properties | ForEach-Object { $actions[$_.Name] = $_.Value }
    }
    if ($raw.Hash -and $raw.Hash -ne $ExpectedHash) {
        Write-Host 'UWAGA: lista akcji zmieniła się od poprzedniego uruchomienia.' -ForegroundColor Yellow
        return [pscustomobject] @{ Hash = $ExpectedHash; Actions = $actions; HashMismatch = $true }
    }
    return [pscustomobject] @{ Hash = $ExpectedHash; Actions = $actions; HashMismatch = $false }
}
function Save-State {
    param(
        [Parameter(Mandatory)] [string] $StateFile,
        [Parameter(Mandatory)] [object] $State,
        [Parameter(Mandatory)] [string] $Hash
    )
    $obj = [ordered] @{
        Hash      = $Hash
        UpdatedAt = (Get-Date).ToString('o')
        Actions   = $State.Actions
    }
    Invoke-SideEffect "Save state -> '$StateFile'" {
        $obj | ConvertTo-Json -Depth 5 | Set-Content -Path $StateFile -Encoding UTF8
    }
}

function Set-ActionStatus {
    param(
        [Parameter(Mandatory)] [object] $State,
        [Parameter(Mandatory)] [string] $Id,
        [Parameter(Mandatory)]
        [ValidateSet('Done', 'Skipped', 'Failed', 'Manual', 'Deferred')]
        [string] $Status
    )
    $State.Actions[$Id] = $Status
}
