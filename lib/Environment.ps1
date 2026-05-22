<#
.SYNOPSIS
    Walidacja środowiska i pomocnicze funkcje zakresu uruchomienia.
.NOTES
    WYMAGA: Context.ps1 (Test-IsAdmin), Prompts.ps1 (Wait-ForUser)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Context.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Environment')) { return }
#endregion

function Assert-Environment {
    <#
    .SYNOPSIS
        Sprawdza wymagania środowiskowe przed rozpoczęciem reinstalacji.
    #>
    param([object[]] $Actions)

    # --- Administrator ---
    $needsAdmin = $Actions | Where-Object {
        $_.PSObject.Properties['RequiresAdmin'] -and $_.RequiresAdmin
    }
    if ($needsAdmin -and -not (Test-IsAdmin)) {
        Write-Host 'Niektóre akcje wymagają uprawnień administratora, a skrypt nie działa jako admin.' -ForegroundColor Yellow
        Write-Host 'Uruchom PowerShell jako Administrator i ponów.' -ForegroundColor Yellow
        throw 'Brak uprawnień administratora.'
    }

    # --- WinGet ---
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host 'OSTRZEŻENIE: brak WinGet w PATH. Akcje WinGet zawiodą.' -ForegroundColor Yellow
    }

    # --- Sieć ---
    try {
        $null = Test-Connection -ComputerName 'www.microsoft.com' -Count 1 -Quiet -ErrorAction Stop
    }
    catch {
        Write-Host 'OSTRZEŻENIE: brak łączności z internetem.' -ForegroundColor Yellow
    }

    # --- ExecutionPolicy ---
    $ep = Get-ExecutionPolicy -Scope Process
    if ($ep -eq 'Restricted' -or $ep -eq 'AllSigned') {
        Write-Host "OSTRZEŻENIE: ExecutionPolicy ($ep) może blokować kroki." -ForegroundColor Yellow
    }
}

function Select-ActionRange {
    <# Filtruje listę akcji wg -Only / -From / -To #>
    param(
        [Parameter(Mandatory)] [object[]] $Actions,
        [string] $From,
        [string] $To,
        [string[]] $Only
    )

    if ($Only) {
        $set = [System.Collections.Generic.HashSet[string]]::new([string[]] $Only)
        return @($Actions | Where-Object { $set.Contains($_.Id) })
    }

    $ids = @($Actions.Id)
    $startIdx = 0
    $endIdx   = $Actions.Count - 1

    if ($From) {
        $startIdx = [Array]::IndexOf($ids, $From)
        if ($startIdx -lt 0) { throw "Nie znaleziono akcji o Id '$From' (-From)." }
    }
    if ($To) {
        $endIdx = [Array]::IndexOf($ids, $To)
        if ($endIdx -lt 0) { throw "Nie znaleziono akcji o Id '$To' (-To)." }
    }
    if ($endIdx -lt $startIdx) { throw '-To wskazuje na akcję przed -From.' }

    return @($Actions[$startIdx..$endIdx])
}

function Request-Reboot {
    param([Parameter(Mandatory)] [object] $Action)
    Write-Host ''
    Write-Host "Akcja '$($Action.Id)' wymaga restartu systemu." -ForegroundColor Yellow
    Write-Host 'Stan został zapisany. Uruchom ponownie skrypt po restarcie.' -ForegroundColor Yellow
    Wait-ForUser -Message 'Naciśnij Enter, aby zakończyć skrypt...'
}
