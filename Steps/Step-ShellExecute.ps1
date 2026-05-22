<#
.SYNOPSIS
    Krok instalacji: uruchomienie programu (shell execute) z oczekiwaniem na użytkownika.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Wait-ForUser)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-ShellExecute')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Wait-ForUser') -From 'Step-ShellExecute'

function Step-ShellExecute {
    <#
    .SYNOPSIS
        Uruchamia program/plik (shell execute) i czeka na potwierdzenie użytkownika.
        Zawsze blokuje, nawet w trybie -Automatic (poza -DryRun).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Path,
        [string[]] $ArgumentList,
        [string] $Message = 'Zakończ działanie programu i wróć tutaj.'
    )

    $argsText = if ($ArgumentList) { ' ' + ($ArgumentList -join ' ') } else { '' }
    Invoke-SideEffect "Start-Process -FilePath '$Path'$argsText" {
        if ($ArgumentList) {
            Start-Process -FilePath $Path -ArgumentList $ArgumentList
        } else {
            Start-Process -FilePath $Path
        }
    }
    Wait-ForUser -Message $Message
}
