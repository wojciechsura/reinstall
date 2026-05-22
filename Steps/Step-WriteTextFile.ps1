<#
.SYNOPSIS
    Kroki instalacji: tworzenie plików tekstowych.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-WriteTextFile')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-WriteTextFile'

function Step-WriteTextFile {
    <#
    .SYNOPSIS
        Tworzy plik tekstowy o zadanej zawartości.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Path,
        [Parameter(Mandatory)] [string] $Content,
        [string] $Encoding = 'UTF8'
    )

    if ((Test-Path $Path) -and -not $Force) {
        $existing = Get-Content -Path $Path -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($existing -eq $Content) {
            Write-Host "  - Plik $Path ma już oczekiwaną treść." -ForegroundColor DarkGreen
            if ($Automatic) { return }
            if (-not (Confirm-Step 'Nadpisać mimo wszystko?')) { return }
        }
    }

    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path $dir)) {
        Invoke-SideEffect "New-Item -ItemType Directory -Path '$dir' -Force" {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }

    Invoke-SideEffect "Set-Content -Path '$Path' -Encoding $Encoding (length=$($Content.Length))" {
        Set-Content -Path $Path -Value $Content -Encoding $Encoding -Force
    }
}
