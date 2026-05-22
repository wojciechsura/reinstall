<#
.SYNOPSIS
    Krok instalacji: instalacja modułu PowerShell z PSGallery.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-InstallPSModule')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-InstallPSModule'

function Step-InstallPSModule {
    <#
    .SYNOPSIS
        Instaluje moduł PowerShell z galerii (PSGallery).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Name,
        [string] $MinimumVersion,
        [string] $Scope = 'CurrentUser'
    )

    $existing = Get-Module -ListAvailable -Name $Name | Select-Object -First 1
    if ($existing -and -not $Force) {
        Write-Host "  - Moduł '$Name' jest już dostępny ($($existing.Version))." -ForegroundColor DarkGreen
        if ($Automatic) { return }
        if (-not (Confirm-Step 'Zainstalować ponownie?')) { return }
    }

    $params = @{ Name = $Name; Scope = $Scope; Force = $true; AcceptLicense = $true }
    if ($MinimumVersion) { $params.MinimumVersion = $MinimumVersion }
    $extra = if ($MinimumVersion) { " -MinimumVersion $MinimumVersion" } else { '' }
    Invoke-SideEffect "Install-Module -Name $Name -Scope $Scope$extra -Force -AcceptLicense" {
        Install-Module @params
    }
}
