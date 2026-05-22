# Skrypt reinstalacji systemu

Szkielet skryptu PowerShell do automatyzacji ponownej instalacji systemu.

## Struktura

```
Reinstall.ps1                       # Główny skrypt (entry point)
lib\                                # Funkcje pomocnicze
  Assertions.ps1                    #   include guard i weryfikacja zależności
  Context.ps1                       #   katalogi specjalne, $Ctx
  Environment.ps1                   #   sprawdzenie wymagań, filtrowanie zakresu
  Execution.ps1                     #   Invoke-SideEffect (obsługa DryRun)
  Logging.ps1                       #   transcript + log strukturalny
  Prompts.ps1                       #   interakcja z użytkownikiem
  State.ps1                         #   persystencja postępu
Steps\                              # Implementacje typów kroków (wspólne dla obu trybów)
  Step-CopyFiles.ps1
  Step-CreateDirectory.ps1
  Step-CreateShortcut.ps1
  Step-DownloadFile.ps1
  Step-EnsureAdmin.ps1
  Step-FindBinary.ps1
  Step-InstallMsi.ps1
  Step-InstallPSModule.ps1
  Step-ManualAction.ps1
  Step-OpenUrl.ps1
  Step-RemoveDirectory.ps1
  Step-RemoveFile.ps1
  Step-RunCommand.ps1
  Step-SetEnvVariable.ps1
  Step-ShellExecute.ps1
  Step-WinGetInstall.ps1
  Step-WriteTextFile.ps1
Actions\
  Reinstall\                        # Akcje trybu reinstalacji (domyślny)
    001-install-vscode.ps1
    002-restore-vscode-settings.ps1
  Backup\                           # Akcje trybu backupu (przed resetem systemu)
    001-backup-vscode-settings.ps1
Resources\                          # Pliki kopiowane przez akcje (i miejsce na backup)
Logs\                               # Tworzony automatycznie
Reinstall.state.reinstall.json      # Stan trybu Reinstall (tworzony automatycznie)
Reinstall.state.backup.json         # Stan trybu Backup (tworzony automatycznie)
```

## Użycie

```powershell
# Domyślny tryb: reinstalacja (Actions\Reinstall)
.\Reinstall.ps1

# Tryb backupu (Actions\Backup) - uruchom PRZED resetem systemu
.\Reinstall.ps1 -Mode Backup

# Bez potwierdzeń (kroki manualne i tak czekają)
.\Reinstall.ps1 -Automatic
.\Reinstall.ps1 -Mode Backup -Automatic

# Reset stanu, zacznij od początku (osobno dla każdego trybu)
.\Reinstall.ps1 -Reset

# Tylko wybrane akcje
.\Reinstall.ps1 -Only install-firefox,setup-google

# Zakres
.\Reinstall.ps1 -From install-firefox -To copy-vscode-settings

# Plan bez wykonywania
.\Reinstall.ps1 -DryRun
.\Reinstall.ps1 -Mode Backup -DryRun

# Wymuś ponowne wykonanie (ignoruj testy "już zrobione")
.\Reinstall.ps1 -Force
```

## Tryby

- **Reinstall** (domyślny) - odtwarza system po resecie: instalacje, kopiowanie
  konfiguracji, logowania w usługach itd. Korzysta z `Actions\Reinstall`.
- **Backup** - uruchamiany **przed** resetem systemu; zbiera dane do zachowania
  (eksporty ustawień, kopie plików użytkownika do `Resources\`, listy zainstalowanych
  pakietów itd.), z których korzystają potem akcje reinstalacyjne. Korzysta z
  `Actions\Backup`.

Oba tryby:
- używają tego samego zestawu funkcji `Step-*`,
- mają **osobny** plik stanu (`Reinstall.state.reinstall.json` /
  `Reinstall.state.backup.json`), więc przebieg jednego nie miesza się z drugim,
- mają osobne pliki logów (`transcript-reinstall-*.log` / `transcript-backup-*.log`).

Wewnątrz scriptblocku akcji dostępna jest zmienna `$Mode` (`'Reinstall'` /
`'Backup'`), jeśli kiedyś zajdzie potrzeba warunkowego zachowania.

## Definiowanie nowej akcji

Utwórz plik `Actions\<Tryb>\NNN-nazwa.ps1` (gdzie `<Tryb>` to `Reinstall`
lub `Backup`) zwracający hashtable:

```powershell
@{
    Id            = 'unikalny-id'
    Description   = 'Krótki opis pokazywany użytkownikowi'
    RequiresAdmin = $false           # opcjonalne
    RequiresReboot = $false          # opcjonalne
    Steps         = {
        # Wewnątrz scriptblocku dostępne są: $Ctx, $Automatic, $Force, $DryRun, $Mode
        # oraz wszystkie funkcje Step-*.
        Step-WinGetInstall -PackageId 'Vendor.App'
    }
}
```

> **Ważne:** scriptblock `Steps` powinien zawierać **wyłącznie wywołania funkcji
> `Step-*`**. Nie wstawiaj do niego dodatkowych operacji wykonywanych „ręcznie”
> (np. `Copy-Item`, `Remove-Item`, `Invoke-WebRequest`, `Start-Process`, edycji
> rejestru, własnych `Write-Host` z efektami ubocznymi itp.), ponieważ tryb
> `-DryRun` respektują wyłącznie funkcje `Step-*` (poprzez wewnętrzne wywołania
> `Invoke-SideEffect`). Wszystko, co znajdzie się w scriptblocku poza nimi,
> zostanie wykonane także podczas `-DryRun`, mimo że użytkownik prosi tylko
> o podgląd. Drobne wyrażenia pomocnicze (przypisanie do zmiennej, `Join-Path`,
> użycie `$Ctx`) są bezpieczne - chodzi o unikanie operacji z efektem ubocznym.
> Jeśli brakuje Ci jakiegoś typu kroku - dodaj nową funkcję `Step-*`
> w katalogu `Steps\`.

## Dostępne typy kroków

Wszystkie kroki:
- nie zwracają wartości (są wywoływane dla efektu ubocznego); o powodzeniu
  świadczy brak wyjątku,
- honorują `$Global:Force` (wymuszenie ponownego wykonania) i `$Global:Automatic`
  (pominięcie pytań przy krokach, które normalnie by pytały),
- honorują `$Global:DryRun` - wykonują pełną logikę funkcji (testy „czy już
  zrobione”, obliczenia ścieżek, walidacje), natomiast **każde rzeczywiste
  działanie z efektem ubocznym** (kopiowanie, zapis, pobieranie, uruchamianie
  procesów, modyfikacja zmiennych środowiskowych itd.) jest opakowane
  w `Invoke-SideEffect`, które w `-DryRun` wypisuje na ekran podgląd komendy
  w formacie `  [DRY] <komenda>` zamiast ją wykonać. Pytania interaktywne
  (`Confirm-Action`, `Confirm-Step`) w `-DryRun` automatycznie przyjmują „tak”,
  a `Wait-ForUser` (oczekiwanie na użytkownika) jest pomijane,
- kroki manualne (`Step-OpenUrl`, `Step-ManualAction`, `Step-ShellExecute`)
  **zawsze** blokują na `Read-Host`, niezależnie od `-Automatic` (poza `-DryRun`).

### Instalacja i konfiguracja

#### `Step-WinGetInstall`
Instaluje pakiet z WinGet, jeśli nie jest jeszcze zainstalowany.
- `-PackageId <string>` *(obowiązkowy)* - identyfikator pakietu (np. `Mozilla.Firefox`).
- `-Source <string>` - źródło WinGet (domyślnie `winget`).
- `-AdditionalArgs <string[]>` - dodatkowe argumenty do `winget install`.
- `-SuccessExitCodes <int[]>` - akceptowalne kody wyjścia (domyślnie `@(0, 3010)`).

Rzuca wyjątek, jeśli `winget` zakończy się kodem spoza `SuccessExitCodes`.

#### `Step-InstallMsi`
Instaluje pakiet MSI przez `msiexec.exe` (cicho, bez restartu).
- `-Path <string>` *(obowiązkowy)* - ścieżka do pliku `.msi`.
- `-Properties <string[]>` - właściwości MSI przekazywane do `msiexec` (np. `'INSTALLDIR="C:\App"'`).
- `-AdditionalArgs <string[]>` - dodatkowe argumenty dla `msiexec`.
- `-SuccessExitCodes <int[]>` - akceptowalne kody wyjścia (domyślnie `@(0, 3010)`).

Rzuca wyjątek, jeśli `msiexec.exe` zakończy się kodem spoza `SuccessExitCodes`.

#### `Step-InstallPSModule`
Instaluje moduł PowerShell przez `Install-Module`.
- `-Name <string>` *(obowiązkowy)* - nazwa modułu.
- `-MinimumVersion <string>` - minimalna wersja.
- `-Scope <CurrentUser|AllUsers>` - zakres instalacji (domyślnie `CurrentUser`).

#### `Step-SetEnvVariable`
Ustawia zmienną środowiskową.
- `-Name <string>` *(obowiązkowy)* - nazwa zmiennej.
- `-Value <string>` *(obowiązkowy)* - wartość.
- `-Scope <User|Machine>` - zakres (domyślnie `User`; `Machine` wymaga admina).

### System plików

#### `Step-CopyFiles`
Kopiuje plik lub katalog.
- `-Source <string>` *(obowiązkowy)* - ścieżka źródłowa.
- `-Destination <string>` *(obowiązkowy)* - ścieżka docelowa.
- `-Overwrite` - nadpisuje istniejący cel bez pytania.
- `-Recurse` - kopiowanie rekurencyjne (dla katalogów).

#### `Step-WriteTextFile`
Tworzy plik tekstowy o zadanej zawartości. Jeżeli plik już ma oczekiwaną treść,
krok jest pomijany.
- `-Path <string>` *(obowiązkowy)* - ścieżka docelowa.
- `-Content <string>` *(obowiązkowy)* - zawartość.
- `-Encoding <string>` - kodowanie (domyślnie `UTF8`).

#### `Step-DownloadFile`
Pobiera plik z URL.
- `-Url <string>` *(obowiązkowy)*.
- `-Destination <string>` *(obowiązkowy)* - ścieżka docelowa (katalogi tworzone w razie potrzeby).

#### `Step-CreateDirectory`
Tworzy katalog wraz z brakującymi katalogami nadrzędnymi.
- `-Path <string>` *(obowiązkowy)*.

Rzuca wyjątek, jeśli `Path` istnieje i nie jest katalogiem.

#### `Step-RemoveDirectory`
Usuwa katalog. Domyślnie rekurencyjnie wraz z zawartością. Operacja jest
destrukcyjna - w trybie interaktywnym wymaga jawnego potwierdzenia
(`-Automatic` lub `-Force` znoszą pytanie).
- `-Path <string>` *(obowiązkowy)*.
- `-NonRecursive` - usuwa tylko, jeśli katalog jest pusty.

Rzuca wyjątek, jeśli `Path` istnieje i nie jest katalogiem.

#### `Step-RemoveFile`
Usuwa plik lub pliki pasujące do wzorca z `*`/`?` (wildcard).
- `-Path <string>` *(obowiązkowy)* - ścieżka pliku lub wzorzec.

Rzuca wyjątek, jeśli `Path` (bez wildcard) jest katalogiem.

### Skróty

#### `Step-CreateShortcut`
Tworzy skrót `.lnk`.
- `-ShortcutPath <string>` *(obowiązkowy)* - pełna ścieżka pliku `.lnk`.
- `-TargetPath <string>` *(obowiązkowy)* - cel skrótu.
- `-Arguments <string>` - argumenty wiersza poleceń.
- `-WorkingDirectory <string>` - katalog roboczy.
- `-IconLocation <string>` - ścieżka ikony (opcjonalnie z `,<index>`).

### Uruchamianie programów

#### `Step-RunCommand`
Uruchamia komendę i czeka na jej zakończenie (bez interakcji użytkownika).
- `-FilePath <string>` *(obowiązkowy)* - ścieżka programu.
- `-ArgumentList <string[]>` - argumenty.
- `-SuccessExitCodes <int[]>` - akceptowalne kody wyjścia (domyślnie `@(0)`).

Rzuca wyjątek, jeśli kod wyjścia nie jest na liście.

#### `Step-ShellExecute` *(manualny - zawsze blokuje)*
Uruchamia program/plik przez shell execute i czeka na powrót użytkownika
do konsoli.
- `-Path <string>` *(obowiązkowy)*.
- `-ArgumentList <string[]>`.
- `-Message <string>` - tekst zachęty (domyślnie *"Zakończ działanie programu i wróć tutaj."*).

#### `Step-OpenUrl` *(manualny - zawsze blokuje)*
Otwiera URL w domyślnej przeglądarce i czeka na użytkownika.
- `-Url <string>` *(obowiązkowy)*.
- `-Message <string>` - tekst zachęty.

#### `Step-ManualAction` *(manualny - zawsze blokuje)*
Wyświetla komunikat o konieczności wykonania akcji ręcznej i czeka.
- `-Message <string>` *(obowiązkowy)*.

### Narzędzia pomocnicze

#### `Step-EnsureAdmin`
Sprawdza, czy skrypt działa z uprawnieniami administratora. W trybie `-DryRun` emituje ostrzeżenie zamiast rzucać błędem.
- `-Message <string>` - komunikat błędu (domyślnie *„Ten krok wymaga uruchomienia skryptu jako administrator.”*).

#### `Step-FindBinary`
Wyszukuje plik binarny zainstalowanej aplikacji i **zwraca pełną ścieżkę** (jedyny krok zwracający wartość).
W trybie `-DryRun` zwraca ścieżkę zastępczą zamiast rzucać błędem.
- `-Root <string>` *(obowiązkowy)* - katalog bazowy przeszukiwania (np. `$Ctx.ProgramFiles`).
- `-Binary <string>` *(obowiązkowy)* - ścieżka relatywna od znalezionego katalogu aplikacji do pliku (np. `'bin\gimp.exe'`).
- `-Filter <string>` - filtr nazwy katalogu aplikacji (domyślnie `'*'`; np. `'GIMP *'`).
- `-SubFilter <string>` - opcjonalny filtr nazwy podkatalogu (np. dla wersjonowanych podkatalogów).
- `-Latest` - spośród pasujących katalogów bierze ostatni po sortowaniu nazwy (najnowsza wersja).

## Kontekst (`$Ctx`)

`$Ctx` to hashtable (`[ordered]`) tworzona przy starcie skryptu i wystawiona
globalnie, dzięki czemu jest dostępna w każdym scriptblocku akcji. Pola
odczytujemy notacją kropkową: `$Ctx.Desktop`, `$Ctx.AppDataRoaming` itd.,
i zwykle łączymy z `Join-Path`, aby zbudować docelową ścieżkę.

Przykład - umieszczenie skrótu do Notepada na pulpicie bieżącego użytkownika:

```powershell
@{
    Id          = 'shortcut-notepad'
    Description = 'Skrót do Notepada na pulpicie'
    Steps       = {
        Step-CreateShortcut `
            -ShortcutPath (Join-Path $Ctx.Desktop 'Notepad.lnk') `
            -TargetPath   (Join-Path $Ctx.System32 'notepad.exe')
    }
}
```

Dostępne pola:

| Pole              | Opis                                                       |
|-------------------|------------------------------------------------------------|
| `ScriptRoot`      | Katalog skryptu (`$PSScriptRoot`).                         |
| `Resources`       | Katalog `Resources\` (pliki współdzielone między trybami). |
| `UserProfile`     | `C:\Users\<user>`.                                         |
| `UserName`        | Nazwa bieżącego użytkownika.                               |
| `Desktop`         | Pulpit bieżącego użytkownika.                              |
| `Documents`       | `Dokumenty` bieżącego użytkownika.                         |
| `Downloads`       | `Pobrane` bieżącego użytkownika.                           |
| `StartMenu`       | Menu Start użytkownika.                                    |
| `Programs`        | `Start Menu\Programs` użytkownika.                         |
| `Startup`         | Katalog autostartu użytkownika.                            |
| `AppDataRoaming`  | `%APPDATA%`.                                               |
| `AppDataLocal`    | `%LOCALAPPDATA%`.                                          |
| `PublicDesktop`   | Pulpit publiczny (wszyscy użytkownicy).                    |
| `CommonStart`     | Menu Start dla wszystkich użytkowników.                    |
| `CommonPrograms`  | `Common Start Menu\Programs`.                              |
| `ProgramData`     | `%ProgramData%`.                                           |
| `ProgramFiles`    | `C:\Program Files`.                                        |
| `ProgramFilesX86` | `C:\Program Files (x86)`.                                  |
| `System32`        | `C:\Windows\System32`.                                     |
| `Windows`         | `C:\Windows`.                                              |
| `Temp`            | Katalog tymczasowy.                                        |
| `IsAdmin`         | `$true`, jeśli skrypt uruchomiono jako administrator.      |
| `ComputerName`    | Nazwa komputera.                                           |
| `PSVersion`       | Wersja PowerShell.                                         |
