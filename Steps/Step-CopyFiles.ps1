<#
.SYNOPSIS
    Kroki instalacji: kopiowanie plików.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-CopyFiles')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-CopyFiles'

function Step-CopyFiles {
    <#
    .SYNOPSIS
        Kopiuje pliki / katalogi do lokalizacji docelowej.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Source,
        [Parameter(Mandatory)] [string] $Destination,
        [switch] $Overwrite,
        [switch] $Recurse
    )

    if (-not (Test-Path $Source)) {
        if ($Global:DryRun) {
            Write-Warning "DryRun: źródło nie istnieje (zostałoby utworzone przez poprzedni krok): $Source"
            return
        }
        throw "Źródło nie istnieje: $Source"
    }

    # Ustal, czy cel jest katalogiem (źródło jest kontenerem albo ścieżka
    # docelowa kończy się separatorem albo już istnieje jako katalog).
    $destIsDirectory =
        (Test-Path -LiteralPath $Source -PathType Container) -or
        ($Destination -match '[\\/]$') -or
        (Test-Path -LiteralPath $Destination -PathType Container)

    # Wyznacz rzeczywistą ścieżkę docelową, by poprawnie wykryć kolizję.
    $effectiveDestination = if ($destIsDirectory) {
        Join-Path $Destination.TrimEnd('\', '/') (Split-Path $Source -Leaf)
    } else {
        $Destination
    }

    if ((Test-Path -LiteralPath $effectiveDestination) -and -not $Overwrite -and -not $Force) {
        Write-Host "  - Cel istnieje: $effectiveDestination (pomijam)." -ForegroundColor DarkGreen
        if ($Automatic) { return }
        if (-not (Confirm-Step 'Nadpisać?')) { return }
    }

    $dirToEnsure = if ($destIsDirectory) {
        $Destination.TrimEnd('\','/')
    } else {
        Split-Path -Parent $Destination
    }

    if ($dirToEnsure -and -not (Test-Path -LiteralPath $dirToEnsure)) {
        Invoke-SideEffect "New-Item -ItemType Directory -Path '$dirToEnsure' -Force" {
            New-Item -ItemType Directory -Path $dirToEnsure -Force | Out-Null
        }
    }

    $recArg = if ($Recurse) { ' -Recurse' } else { '' }
    Invoke-SideEffect "Copy-Item -Path '$Source' -Destination '$Destination'$recArg -Force" {
        Copy-Item -Path $Source -Destination $Destination -Recurse:$Recurse -Force
    }
}
