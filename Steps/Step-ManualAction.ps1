<#
.SYNOPSIS
    Krok instalacji: akcja manualna z komunikatem i oczekiwaniem na użytkownika.
.NOTES
    WYMAGA: Prompts.ps1 (Wait-ForUser)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-ManualAction')) { return }
#endregion

Assert-Dependency -Functions @('Wait-ForUser') -From 'Step-ManualAction'

function Step-ManualAction {
    <#
    .SYNOPSIS
        Wyświetla komunikat o konieczności wykonania akcji manualnej i czeka.
        Zawsze blokuje, nawet w trybie -Automatic (poza -DryRun).
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] [string] $Message)

    Write-Host ''
    Write-Host '*** AKCJA MANUALNA ***' -ForegroundColor Magenta
    Write-Host $Message -ForegroundColor Magenta
    Wait-ForUser
}
