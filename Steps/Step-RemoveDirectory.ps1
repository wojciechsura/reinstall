<#
.SYNOPSIS
    Krok instalacji: usuwanie katalogu.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-RemoveDirectory')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-RemoveDirectory'

function Step-RemoveDirectory {
    <#
    .SYNOPSIS
        Usuwa katalog. Domyślnie rekurencyjnie wraz z zawartością.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Path,
        [switch] $NonRecursive
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Host "  - Katalog już nie istnieje: $Path" -ForegroundColor DarkGreen
        return
    }
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        throw "Ścieżka nie jest katalogiem: $Path"
    }

    if (-not $Automatic -and -not $Force) {
        if (-not (Confirm-Step "Na pewno usunąć katalog '$Path' z całą zawartością?")) {
            return
        }
    }

    $recArg = if ($NonRecursive) { '' } else { ' -Recurse' }
    Invoke-SideEffect "Remove-Item -LiteralPath '$Path'$recArg -Force" {
        Remove-Item -LiteralPath $Path -Recurse:(-not $NonRecursive) -Force
    }
}
