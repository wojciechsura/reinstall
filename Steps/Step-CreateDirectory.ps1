<#
.SYNOPSIS
    Krok instalacji: tworzenie katalogu.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-CreateDirectory')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-CreateDirectory'

function Step-CreateDirectory {
    <#
    .SYNOPSIS
        Tworzy katalog (wraz z brakującymi katalogami nadrzędnymi).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Path
    )

    if (Test-Path -LiteralPath $Path -PathType Container) {
        Write-Host "  - Katalog istnieje: $Path" -ForegroundColor DarkGreen
        if (-not $Force) { return }
        if (-not $Automatic -and -not (Confirm-Step 'Wykonać mimo wszystko?')) { return }
    }
    elseif (Test-Path -LiteralPath $Path) {
        throw "Ścieżka istnieje, ale nie jest katalogiem: $Path"
    }

    Invoke-SideEffect "New-Item -ItemType Directory -Path '$Path' -Force" {
        New-Item -ItemType Directory -Path $Path -Force | Out-Null
    }
}
