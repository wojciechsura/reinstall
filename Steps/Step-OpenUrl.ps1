<#
.SYNOPSIS
    Krok instalacji: otwarcie URL w przeglądarce z oczekiwaniem na użytkownika.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Wait-ForUser)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-OpenUrl')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Wait-ForUser') -From 'Step-OpenUrl'

function Step-OpenUrl {
    <#
    .SYNOPSIS
        Otwiera URL w domyślnej przeglądarce i czeka na użytkownika.
        Zawsze blokuje, nawet w trybie -Automatic (poza -DryRun).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Url,
        [string] $Message = 'Wykonaj akcję w przeglądarce, a następnie wróć tutaj.'
    )

    Invoke-SideEffect "Start-Process '$Url'  (otwarcie URL w przeglądarce)" {
        Start-Process $Url
    }
    Wait-ForUser -Message $Message
}
