<#
.SYNOPSIS
    Krok instalacji: pobieranie pliku z URL.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-DownloadFile')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-DownloadFile'

function Step-DownloadFile {
    <#
    .SYNOPSIS
        Pobiera plik z URL do wskazanej lokalizacji.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Url,
        [Parameter(Mandatory)] [string] $Destination
    )

    if ((Test-Path -LiteralPath $Destination) -and -not $Force) {
        Write-Host "  - Plik istnieje: $Destination" -ForegroundColor DarkGreen
        if ($Automatic) { return }
        if (-not (Confirm-Step 'Pobrać ponownie?')) { return }
    }

    $dir = Split-Path -Parent $Destination
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        Invoke-SideEffect "New-Item -ItemType Directory -Path '$dir' -Force" {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }

    Invoke-SideEffect "Invoke-WebRequest -Uri '$Url' -OutFile '$Destination'" {
        Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
    }
}
