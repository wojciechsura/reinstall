<#
.SYNOPSIS
    Krok instalacji: wyszukiwanie pliku binarnego zainstalowanej aplikacji.
.NOTES
    WYMAGA: Assertions.ps1
#>

. "$Script:LibDir\Assertions.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-FindBinary')) { return }
#endregion

function Step-FindBinary {
    <#
    .SYNOPSIS
        Wyszukuje plik binarny aplikacji w podanym katalogu (z opcjonalnym
        przeszukiwaniem podkatalogu wersji) i zwraca pełną ścieżkę.
        W trybie DryRun emituje ostrzeżenie i zwraca ścieżkę zastępczą zamiast rzucać błędem.
    .PARAMETER Root
        Katalog bazowy przeszukiwania (np. $Ctx.ProgramFiles).
    .PARAMETER Filter
        Filtr nazwy katalogu aplikacji (np. 'GIMP *', 'KiCad').
    .PARAMETER Binary
        Ścieżka relatywna od znalezionego katalogu do pliku binarnego (np. 'bin\gimp.exe').
    .PARAMETER SubFilter
        Opcjonalny filtr nazwy podkatalogu (np. '*' dla najnowszej wersji).
        Gdy podany, wyszukiwanie wchodzi o jeden poziom głębiej.
    .PARAMETER Latest
        Gdy ustawiony, spośród pasujących katalogów bierze ostatni po sortowaniu nazwy
        (czyli najnowszą wersję). Bez flagi bierze pierwszy.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Root,
        [Parameter(Mandatory)] [string] $Binary,
        [string] $Filter    = '*',
        [string] $SubFilter,
        [switch] $Latest
    )

    $dirs = @(Get-ChildItem -Path $Root -Filter $Filter -Directory -ErrorAction SilentlyContinue | Sort-Object Name)
    $dir  = if ($Latest) { $dirs | Select-Object -Last 1 } else { $dirs | Select-Object -First 1 }

    if (-not $dir) {
        if ($Global:DryRun) {
            Write-Warning "DryRun: nie znaleziono katalogu '$Filter' w '$Root' (program zostałby zainstalowany przez poprzedni krok)."
            return "[DryRun]$Binary"
        }
        throw "Nie znaleziono katalogu '$Filter' w '$Root'."
    }

    $searchRoot = $dir.FullName

    if ($SubFilter) {
        $subDirs = @(Get-ChildItem -Path $searchRoot -Filter $SubFilter -Directory -ErrorAction SilentlyContinue | Sort-Object Name)
        $subDir  = if ($Latest) { $subDirs | Select-Object -Last 1 } else { $subDirs | Select-Object -First 1 }

        if (-not $subDir) {
            if ($Global:DryRun) {
                Write-Warning "DryRun: nie znaleziono podkatalogu '$SubFilter' w '$searchRoot' (program zostałby zainstalowany przez poprzedni krok)."
                return "[DryRun]$Binary"
            }
            throw "Nie znaleziono podkatalogu '$SubFilter' w '$searchRoot'."
        }

        $searchRoot = $subDir.FullName
    }

    return Join-Path $searchRoot $Binary
}
