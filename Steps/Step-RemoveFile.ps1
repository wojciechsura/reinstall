<#
.SYNOPSIS
    Krok instalacji: usuwanie pliku.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-RemoveFile')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-RemoveFile'

function Step-RemoveFile {
    <#
    .SYNOPSIS
        Usuwa pojedynczy plik lub pliki pasujące do wzorca (wildcard).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Path
    )

    if ($Path -match '\*|\?') {
        $files = Get-ChildItem -Path $Path -ErrorAction SilentlyContinue
        if (-not $files) {
            Write-Host "  - Brak plików pasujących do wzorca: $Path" -ForegroundColor DarkGreen
            return
        }
        foreach ($file in $files) {
            Step-RemoveFile -Path $file.FullName
        }
        return
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Host "  - Plik już nie istnieje: $Path" -ForegroundColor DarkGreen
        return
    }
    if (Test-Path -LiteralPath $Path -PathType Container) {
        throw "Ścieżka jest katalogiem, nie plikiem: $Path"
    }

    if (-not $Automatic -and -not $Force) {
        if (-not (Confirm-Step "Na pewno usunąć plik '$Path'?")) { return }
    }

    Invoke-SideEffect "Remove-Item -LiteralPath '$Path' -Force" {
        Remove-Item -LiteralPath $Path -Force
    }
}
