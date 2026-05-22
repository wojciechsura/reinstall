<#
.SYNOPSIS
    Skrypt reinstalacji systemu - orkiestruje wykonanie listy akcji.

.DESCRIPTION
    Wczytuje akcje z katalogu .\Actions, śledzi postęp w pliku stanu i wykonuje
    je sekwencyjnie. Obsługuje wznawianie po przerwaniu, tryb automatyczny,
    ograniczenie zakresu i tryb diagnostyczny.

.PARAMETER Reset
    Ignoruje zapisany stan i zaczyna od pierwszej akcji.

.PARAMETER Automatic
    Pomija interaktywne potwierdzenia dla kroków automatycznych.
    Kroki manualne (przeglądarka, komunikat, shell execute) zawsze blokują.

.PARAMETER Force
    Wymusza wykonanie kroku nawet jeżeli test "już zrobione" zwraca prawdę.

.PARAMETER From
    Id akcji, od której zacząć (włącznie).

.PARAMETER To
    Id akcji, na której zakończyć (włącznie).

.PARAMETER Only
    Lista Id akcji do wykonania (ignoruje From/To).

.PARAMETER DryRun
    Wypisuje plan bez wykonywania kroków.

.PARAMETER OnError
    Strategia przy błędzie: Ask (domyślnie), Stop, Continue.

.PARAMETER Mode
    Wybór trybu działania:
        Reinstall (domyślnie) - wykonuje akcje z katalogu Actions\Reinstall,
                                czyli odtwarza system po resecie.
        Backup                - wykonuje akcje z katalogu Actions\Backup,
                                czyli zbiera dane do przechowania przed resetem.
    Oba tryby używają tego samego zestawu funkcji Step-* i tej samej infrastruktury
    (postęp, log, wznawianie); różnią się tylko źródłem listy akcji i plikiem stanu.
#>
[CmdletBinding()]
param(
    [ValidateSet('Reinstall', 'Backup')]
    [string] $Mode = 'Reinstall',
    [switch] $Reset,
    [switch] $Automatic,
    [switch] $Force,
    [string] $From,
    [string] $To,
    [string[]] $Only,
    [switch] $DryRun,
    [ValidateSet('Ask', 'Stop', 'Continue')]
    [string] $OnError = 'Ask'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ============================================================================
# SEKCJA 1: STAŁE I ŚCIEŻKI
# ============================================================================

$Root               = $PSScriptRoot
$Script:LibDir      = Join-Path $Root 'lib'
$Script:StepsDir    = Join-Path $Root 'Steps'
$Script:ResourceDir = Join-Path $Root 'Resources'
$Script:BackupDir   = Join-Path $Root 'Backup'
$Script:LogDir      = Join-Path $Root 'Logs'

# Katalog akcji i plik stanu zależne od trybu.
$Script:ActionsDir = Join-Path $Root (Join-Path 'Actions' $Mode)
$Script:StateFile  = Join-Path $Root "$($Mode).state.json"

if (-not (Test-Path $Script:ActionsDir)) {
    throw "Katalog akcji dla trybu '$Mode' nie istnieje: $Script:ActionsDir"
}
if (-not (Test-Path $Script:StepsDir)) {
    throw "Katalog kroków nie istnieje: $Script:StepsDir"
}

# ============================================================================
# SEKCJA 2: WCZYTANIE BIBLIOTEK I IMPLEMENTACJI KROKÓW
# ============================================================================

# Dot-source bibliotek pomocniczych (kontekst, log, stan, prompts, env).
Get-ChildItem -Path $Script:LibDir -Filter '*.ps1' -ErrorAction Stop |
    Sort-Object Name |
    ForEach-Object { . $_.FullName }

# Dot-source implementacji typów kroków (Step-WinGetInstall itd.).
Get-ChildItem -Path $Script:StepsDir -Filter '*.ps1' -ErrorAction Stop |
    Sort-Object Name |
    ForEach-Object { . $_.FullName }

# ============================================================================
# SEKCJA 3: INICJALIZACJA KONTEKSTU
# ============================================================================

$Script:Ctx = Initialize-Context -Root $Root -ResourceDir $Script:ResourceDir -BackupDir $Script:BackupDir
Initialize-Logging -LogDir $Script:LogDir -Tag $Mode.ToLower()

Write-Host ''
Write-Host ("=== Tryb: $Mode ===") -ForegroundColor Magenta
Write-Host ("Katalog akcji: $Script:ActionsDir") -ForegroundColor DarkGray
Write-Host ("Plik stanu:    $Script:StateFile") -ForegroundColor DarkGray

# Udostępnienie kontekstu i flag jako zmiennych globalnych, by były widoczne
# wewnątrz scriptblocków akcji (akcje są ładowane w osobnym zakresie).
$Global:Ctx       = $Script:Ctx
$Global:Mode      = $Mode
$Global:Automatic = [bool] $Automatic
$Global:Force     = [bool] $Force
$Global:DryRun    = [bool] $DryRun

# ============================================================================
# SEKCJA 4: WCZYTANIE LISTY AKCJI
# ============================================================================

function Get-ActionList {
    <#
    .SYNOPSIS
        Wczytuje wszystkie akcje z katalogu Actions w kolejności nazw plików.
    .DESCRIPTION
        Każdy plik .ps1 w Actions powinien zwracać hashtable o polach:
            Id          - unikalny identyfikator (string)
            Description - krótki opis akcji
            Steps       - scriptblock wykonujący kroki akcji
            RequiresAdmin (opcjonalnie) - bool
            RequiresReboot (opcjonalnie) - bool
            File (wstrzykiwane) - nazwa pliku źródłowego
    #>
    $files = Get-ChildItem -Path $Script:ActionsDir -Filter '*.ps1' | Sort-Object Name
    $list = @(foreach ($f in $files) {
        $action = & $f.FullName
        if (-not $action -or -not $action.Id) {
            throw "Plik akcji '$($f.Name)' nie zwrócił poprawnej definicji (brak Id)."
        }
        $action.File = $f.Name
        [pscustomobject] $action
    })

    # Walidacja unikalności Id
    $dup = $list | Group-Object Id | Where-Object Count -gt 1
    if ($dup) {
        throw "Zduplikowane Id akcji: $($dup.Name -join ', ')"
    }
    return $list
}

# ============================================================================
# SEKCJA 5: ORKIESTRACJA
# ============================================================================

function Invoke-Reinstall {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object[]] $Actions,
        [Parameter(Mandatory)] [string]   $StateFile,
        [ValidateSet('Ask', 'Stop', 'Continue')]
        [string]   $OnError   = 'Ask',
        [string]   $From,
        [string]   $To,
        [string[]] $Only,
        [switch]   $Reset,
        [switch]   $Force,
        [switch]   $DryRun,
        [switch]   $Automatic
    )

    # --- Hash listy akcji (wykrywanie zmian między uruchomieniami) ---
    $listHash = Get-ActionListHash -Actions $Actions

    # --- Wczytanie / reset stanu ---
    if ($Reset) {
        Reset-State -StateFile $StateFile
    }
    $state = Read-State -StateFile $StateFile -ExpectedHash $listHash
    if ($state.HashMismatch) {
        $ans = Read-Host 'Kontynuować ze starym stanem? [t/N]'
        if ($ans -notmatch '^[tTyY]') {
            throw [System.OperationCanceledException]::new('Przerwano przez użytkownika (zmieniona lista akcji).')
        }
    }

    # --- Filtrowanie zakresu (-Only / -From / -To) ---
    $plan = @(Select-ActionRange -Actions $Actions -From $From -To $To -Only $Only)

    # --- DryRun: nagłówek planu ---
    if ($DryRun) {
        Write-Plan -Actions $plan -State $state
        Write-Host ''
        Write-Host '--- Wykonanie kroków (DryRun: efekty uboczne zostaną pominięte) ---' -ForegroundColor Yellow
    }

    # --- Sprawdzenie wymagań środowiskowych ---
    Assert-Environment -Actions $plan

    # --- Główna pętla ---
    $total = $plan.Count
    $summary = @{ Done = 0; Skipped = 0; Failed = 0 }

    $idx = 0
    while ($idx -lt $plan.Count) {
        $i = $idx + 1
        $action = $plan[$idx]
        $status = $state.Actions[$action.Id]

        if ($status -eq 'Done' -and -not $Force) {
            Write-ActionHeader -Index $i -Total $total -Action $action -Tag 'POMIŃ (już wykonane)'
            $summary.Skipped++
            $idx++
            continue
        }

        Write-ActionHeader -Index $i -Total $total -Action $action

        if (-not $Automatic) {
            if (-not (Confirm-Action -Action $action)) {
                Set-ActionStatus -State $state -Id $action.Id -Status 'Deferred'
                Save-State -StateFile $StateFile -State $state -Hash $listHash
                $summary.Skipped++
                $idx++
                continue
            }
        }

        $retry = $false
        $stop  = $false
        try {
            # Scriptblock akcji ma dostęp do $Ctx, $Automatic, $Force, $DryRun
            # oraz funkcji Step-*. Funkcje Step-* wykonują pełną logikę,
            # ale każde wywołanie o efekcie ubocznym jest opakowane w
            # Invoke-SideEffect, które w trybie -DryRun tylko wypisuje
            # podgląd komendy zamiast ją wykonać.
            & $action.Steps
            Set-ActionStatus -State $state -Id $action.Id -Status 'Done'
            $summary.Done++
        }
        catch {
            Write-ActionError -Action $action -ErrorRecord $_
            Set-ActionStatus -State $state -Id $action.Id -Status 'Failed'
            # Celowy zapis przed Resolve-ErrorDecision — blokuje na Read-Host;
            # utrwalamy 'Failed' na wypadek zamknięcia sesji w trakcie oczekiwania.
            Save-State -StateFile $StateFile -State $state -Hash $listHash
            $decision = Resolve-ErrorDecision -OnError $OnError -ErrorRecord $_
            switch ($decision) {
                'Stop'  { $summary.Failed++; $stop  = $true }
                'Skip'  { $summary.Failed++ }
                'Retry' { $retry = $true }
            }
        }
        finally {
            Save-State -StateFile $StateFile -State $state -Hash $listHash
        }

        if ($stop)  { break }
        if ($retry) { continue }   # nie inkrementujemy $idx — ponowienie tej samej akcji

        if ($action.PSObject.Properties['RequiresReboot'] -and $action.RequiresReboot) {
            Request-Reboot -Action $action
            break
        }

        $idx++
    }

    Write-Summary -Summary $summary -Total $total
}

# ============================================================================
# SEKCJA 6: PUNKT WEJŚCIA
# ============================================================================

try {
    $actions = @(Get-ActionList)
    Invoke-Reinstall -Actions $actions `
        -StateFile  $Script:StateFile `
        -OnError    $OnError `
        -From       $From `
        -To         $To `
        -Only       $Only `
        -Reset:     $Reset `
        -Force:     $Force `
        -DryRun:    $DryRun `
        -Automatic: $Automatic
}
catch [System.OperationCanceledException] {
    Write-Host "✘ $($_.Exception.Message)" -ForegroundColor Yellow
}
catch {
    Write-Host "BŁĄD: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor DarkRed
}
finally {
    Stop-Logging
    Remove-Variable -Name Ctx, Mode, Automatic, Force, DryRun -Scope Global -ErrorAction SilentlyContinue
}
