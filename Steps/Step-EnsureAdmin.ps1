<#
.SYNOPSIS
    Krok instalacji: weryfikacja uprawnień administratora.
.NOTES
    WYMAGA: Assertions.ps1
#>

. "$Script:LibDir\Assertions.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Step-EnsureAdmin')) { return }
#endregion

function Step-EnsureAdmin {
    <#
    .SYNOPSIS
        Sprawdza, czy skrypt działa z uprawnieniami administratora.
        W trybie DryRun emituje ostrzeżenie zamiast rzucać błędem.
    #>
    [CmdletBinding()]
    param(
        [string] $Message = 'Ten krok wymaga uruchomienia skryptu jako administrator.'
    )

    if (-not $Global:Ctx.IsAdmin) {
        if ($Global:DryRun) {
            Write-Warning "DryRun: brak uprawnień administratora — $Message"
        } else {
            throw $Message
        }
    }
}
