<#
.SYNOPSIS
    Krok instalacji: tworzenie skrótu .lnk.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect), Prompts.ps1 (Confirm-Step)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"
. "$Script:LibDir\Prompts.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-CreateShortcut')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect', 'Confirm-Step') -From 'Step-CreateShortcut'

function Step-CreateShortcut {
    <#
    .SYNOPSIS
        Tworzy skrót .lnk we wskazanej lokalizacji.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $ShortcutPath,
        [Parameter(Mandatory)] [string] $TargetPath,
        [string] $Arguments,
        [string] $WorkingDirectory,
        [string] $IconLocation
    )

    if ((Test-Path -LiteralPath $ShortcutPath) -and -not $Force) {
        Write-Host "  - Skrót istnieje: $ShortcutPath" -ForegroundColor DarkGreen
        if ($Automatic) { return }
        if (-not (Confirm-Step 'Nadpisać?')) { return }
    }

    $dir = Split-Path -Parent $ShortcutPath
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        Invoke-SideEffect "New-Item -ItemType Directory -Path '$dir' -Force" {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }

    Invoke-SideEffect "Create shortcut '$ShortcutPath' -> '$TargetPath'" {
        $sh = New-Object -ComObject WScript.Shell
        $lnk = $sh.CreateShortcut($ShortcutPath)
        $lnk.TargetPath = $TargetPath
        if ($Arguments)        { $lnk.Arguments = $Arguments }
        if ($WorkingDirectory) { $lnk.WorkingDirectory = $WorkingDirectory }
        if ($IconLocation)     { $lnk.IconLocation = $IconLocation }
        $lnk.Save()
        [Runtime.InteropServices.Marshal]::ReleaseComObject($lnk) | Out-Null
        [Runtime.InteropServices.Marshal]::ReleaseComObject($sh)  | Out-Null
    }
}
