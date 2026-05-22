<#
.SYNOPSIS
    Krok instalacji: uruchomienie komendy i oczekiwanie na jej zakończenie.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-RunCommand')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect') -From 'Step-RunCommand'

function Step-RunCommand {
    <#
    .SYNOPSIS
        Uruchamia komendę i czeka na jej zakończenie (bez interakcji).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $FilePath,
        [string[]] $ArgumentList,
        [int[]] $SuccessExitCodes = @(0)
    )
    $argsText = if ($ArgumentList) { ' ' + ($ArgumentList -join ' ') } else { '' }
    Invoke-SideEffect "Start-Process -FilePath '$FilePath'$argsText -Wait" {
        $p = Start-Process -FilePath $FilePath -ArgumentList $ArgumentList -Wait -PassThru -NoNewWindow
        if ($SuccessExitCodes -notcontains $p.ExitCode) {
            throw "$FilePath zwrócił kod $($p.ExitCode)."
        }
    }
}
