<#
.SYNOPSIS
    Interaktywne potwierdzenia i obsługa decyzji użytkownika.
.NOTES
    WYMAGA: Assertions.ps1
#>

. "$Script:LibDir\Assertions.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Prompts')) { return }
#endregion

function Confirm-Action {
    <# Pyta użytkownika, czy wykonać akcję. Zwraca $true gdy zgoda. #>
    param([Parameter(Mandatory)] [object] $Action)
    if ($Global:DryRun) { return $true }
    $ans = Read-Host "Wykonać akcję '$($Action.Id)'? [T/n/q]"
    switch -Regex ($ans) {
        '^[qQ]'  { throw [System.OperationCanceledException]::new('Przerwano przez użytkownika.') }
        '^[nN]'  { return $false }
        default  { return $true }
    }
}

function Confirm-Step {
    <# Pyta o pojedynczy krok wewnątrz akcji (gdy test "już zrobione" -> true). #>
    param([Parameter(Mandatory)] [string] $Message)
    if ($Global:DryRun) { return $true }
    $ans = Read-Host "$Message [t/N]"
    return ($ans -match '^[tTyY]')
}

function Wait-ForUser {
    <# Blokująca pauza dla kroków manualnych - ignoruje -Automatic.
       W trybie -DryRun nie blokuje, tylko wypisuje informację. #>
    param([string] $Message = 'Naciśnij Enter, aby kontynuować...')
    if ($Global:DryRun) {
        Write-Host "  [DRY] Oczekiwanie na użytkownika: $Message" -ForegroundColor DarkYellow
        return
    }
    Write-Host $Message -ForegroundColor Yellow
    [void](Read-Host)
}

function Resolve-ErrorDecision {
    <# Zwraca: Retry | Skip | Stop #>
    param(
        [Parameter(Mandatory)] [string] $OnError,
        [Parameter(Mandatory)] $ErrorRecord
    )
    switch ($OnError) {
        'Stop'     { return 'Stop' }
        'Continue' { return 'Skip' }
        default {
            Write-Host 'Wybierz: [R]etry / [S]kip / [Q]uit' -ForegroundColor Yellow
            while ($true) {
                $a = Read-Host '>'
                switch -Regex ($a) {
                    '^[rR]' { return 'Retry' }
                    '^[sS]' { return 'Skip' }
                    '^[qQ]' { return 'Stop' }
                }
            }
        }
    }
}
