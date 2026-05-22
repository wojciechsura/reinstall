<#
.SYNOPSIS
    Krok instalacji: ustawienie zmiennej środowiskowej.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-SetEnvVariable')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-SetEnvVariable'

function Step-SetEnvVariable {
    <#
    .SYNOPSIS
        Ustawia zmienną środowiskową na poziomie User lub Machine.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string] $Value,
        [ValidateSet('User', 'Machine')] [string] $Scope = 'User'
    )

    $current = [Environment]::GetEnvironmentVariable($Name, $Scope)
    if ($current -eq $Value -and -not $Force) {
        Write-Host "  - $Name już ustawiona." -ForegroundColor DarkGreen
        if ($Automatic) { return }
        if (-not (Confirm-Step 'Ustawić ponownie?')) { return }
    }

    Invoke-SideEffect "[Environment]::SetEnvironmentVariable('$Name','$Value','$Scope')" {
        [Environment]::SetEnvironmentVariable($Name, $Value, $Scope)
    }
}
