<#
.SYNOPSIS
    Bootstrap mechanizmu include guard oraz funkcja Assert-Dependency.
.NOTES
    WYMAGA: (żaden plik nie musi być wcześniej załadowany)
    Ładowany jako PIERWSZY spośród lib/*, ponieważ 'A' < 'C' < 'E' < 'L' < 'P' < 'S'.
    Inicjalizuje $Script:_LibsLoaded używany przez wszystkie pozostałe pliki lib.
#>

#region include guard
if (-not (Get-Variable -Name '_LibsLoaded' -Scope Script -ErrorAction SilentlyContinue)) {
    $Script:_LibsLoaded = [System.Collections.Generic.HashSet[string]]::new(
        [System.StringComparer]::OrdinalIgnoreCase
    )
}
if (-not $Script:_LibsLoaded.Add('Assertions')) { return }
#endregion

function Assert-Dependency {
    <#
    .SYNOPSIS
        Weryfikuje, czy wymagane funkcje są dostępne w bieżącej sesji.
    .DESCRIPTION
        Analogicznie do asercji w C — rzuca błąd natychmiast, jeśli
        zależność nie jest spełniona. Przydatna jako dodatkowe
        zabezpieczenie w skryptach akcji, które nie mogą korzystać
        z mechanizmu include guard.
    .PARAMETER Functions
        Nazwy wymaganych funkcji.
    .PARAMETER From
        Nazwa wywołującego pliku (pojawia się w komunikacie błędu).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string[]] $Functions,
        [Parameter(Mandatory)] [string]   $From
    )
    foreach ($fn in $Functions) {
        if (-not (Get-Command $fn -ErrorAction SilentlyContinue)) {
            throw "[$From] Niezaspokojona zależność: funkcja '$fn' nie jest załadowana. " +
                  "Sprawdź, czy odpowiedni plik lib jest dot-source'owany przed '$From'."
        }
    }
}
