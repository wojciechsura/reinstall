<#
.SYNOPSIS
    Kontrola wykonania kroków — Invoke-SideEffect obsługuje tryb DryRun.
.NOTES
    WYMAGA: Assertions.ps1
#>

. "$Script:LibDir\Assertions.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Execution')) { return }
#endregion

function Invoke-SideEffect {
    <#
    .SYNOPSIS
        Wykonuje operację z efektem ubocznym albo - w trybie DryRun - tylko
        wypisuje jej opis na ekran.
    .PARAMETER Description
        Zrozumiały dla człowieka opis polecenia (najlepiej zbliżony do wywołania,
        np. "Copy-Item 'A' -> 'B' (Recurse)").
    .PARAMETER Action
        Scriptblock z faktyczną operacją, uruchamiany tylko poza DryRun.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]      $Description,
        [Parameter(Mandatory)] [scriptblock] $Action
    )
    if ($Global:DryRun) {
        Write-Host "  [DRY] $Description" -ForegroundColor DarkYellow
    } else {
        & $Action
    }
}
