<#
.SYNOPSIS
    Krok instalacji: instalacja pakietu MSI przez msiexec.
.NOTES
    WYMAGA: Execution.ps1 (Invoke-SideEffect)
#>

. "$Script:LibDir\Assertions.ps1"
. "$Script:LibDir\Execution.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-InstallMsi')) { return }
#endregion

Assert-Dependency -Functions @('Invoke-SideEffect') -From 'Step-InstallMsi'

function Step-InstallMsi {
    <#
    .SYNOPSIS
        Instaluje pakiet MSI przez msiexec.exe.
    .PARAMETER Path
        Ścieżka do pliku .msi.
    .PARAMETER Properties
        Opcjonalne właściwości MSI, np. 'INSTALLDIR="C:\App"'.
        Każdy element tablicy jest przekazywany jako osobny argument do msiexec.
    .PARAMETER AdditionalArgs
        Dowolne dodatkowe argumenty dla msiexec (np. '/norestart').
    .PARAMETER SuccessExitCodes
        Kody wyjścia traktowane jako sukces. Domyślnie 0 i 3010 (sukces + wymagany restart).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]    $Path,
        [string[]]                         $Properties,
        [string[]]                         $AdditionalArgs,
        [int[]]                            $SuccessExitCodes = @(0, 3010)
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        if ($Global:DryRun) {
            Write-Warning "DryRun: plik MSI nie istnieje (zostałby pobrany przez poprzedni krok): $Path"
            return
        }
        throw "Plik MSI nie istnieje: $Path"
    }

    $argList = @('/i', "`"$Path`"", '/quiet', '/norestart')
    if ($Properties)     { $argList += $Properties }
    if ($AdditionalArgs) { $argList += $AdditionalArgs }

    $argsText = $argList -join ' '
    Invoke-SideEffect "msiexec.exe $argsText" {
        $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList $argList -Wait -PassThru
        if ($SuccessExitCodes -notcontains $p.ExitCode) {
            throw "msiexec.exe zwrócił kod $($p.ExitCode) dla '$Path'."
        }
    }
}
