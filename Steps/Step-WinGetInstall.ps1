<#
.SYNOPSIS
    Kroki instalacji: instalacja pakietów przez WinGet.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-WinGetInstall')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-WinGetInstall'

function Step-WinGetInstall {
    <#
    .SYNOPSIS
        Instaluje pakiet za pomocą WinGet (jeśli jeszcze nie zainstalowany).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $PackageId,
        [string] $Source = 'winget',
        [string[]] $AdditionalArgs,
        [int[]] $SuccessExitCodes = @(0, 3010)
    )

    $installed = $false
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        $listOutput = winget list --id $PackageId --exact --accept-source-agreements 2>$null
        $installed = ($LASTEXITCODE -eq 0) -and ($listOutput -match [regex]::Escape($PackageId))
    }

    if ($installed -and -not $Force) {
        Write-Host "  - $PackageId jest już zainstalowany." -ForegroundColor DarkGreen
        if ($Automatic) { return }
        if (-not (Confirm-Step "Zainstalować ponownie '$PackageId'?")) { return }
    }

    $wingetArgs = @('install', $PackageId, '--source', $Source)
    if ($AdditionalArgs) { $wingetArgs += $AdditionalArgs }

    $params = $($wingetArgs -join ' ')
    Invoke-SideEffect "winget $params" {
        & winget @wingetArgs
        if ($SuccessExitCodes -notcontains $LASTEXITCODE) {
            throw "WinGet zwrócił kod $LASTEXITCODE dla pakietu '$PackageId'."
        }
    }
}
