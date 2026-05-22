<#
.SYNOPSIS
    Logowanie zdarzeń, nagłówki akcji i podsumowania w konsoli.
.NOTES
    WYMAGA: Assertions.ps1
#>

. "$Script:LibDir\Assertions.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Logging')) { return }
#endregion

function Initialize-Logging {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $LogDir,
        [string] $Tag
    )

    if (-not (Test-Path $LogDir)) {
        New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
    }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $suffix = if ($Tag) { "$Tag-$stamp" } else { $stamp }
    $Script:TranscriptPath = Join-Path $LogDir "transcript-$suffix.log"
    $Script:EventLogPath   = Join-Path $LogDir "events-$suffix.jsonl"

    try { Stop-Transcript | Out-Null } catch { }
    Start-Transcript -Path $Script:TranscriptPath -Append | Out-Null
}

function Stop-Logging {
    try { Stop-Transcript | Out-Null } catch { }
}

function Write-ActionEvent {
    param(
        [Parameter(Mandatory)] [string] $ActionId,
        [Parameter(Mandatory)] [string] $Status,
        [string] $Message,
        [double] $DurationSec
    )
    if (-not $Script:EventLogPath) { return }
    $entry = [ordered] @{
        ts       = (Get-Date).ToString('o')
        actionId = $ActionId
        status   = $Status
        message  = $Message
        duration = $DurationSec
    }
    ($entry | ConvertTo-Json -Compress) | Add-Content -Path $Script:EventLogPath -Encoding UTF8
}

function Write-ActionHeader {
    param(
        [int] $Index,
        [int] $Total,
        [Parameter(Mandatory)] [object] $Action,
        [string] $Tag
    )
    $prefix = "[$Index/$Total] "
    $line = "$prefix$($Action.Id) - $($Action.Description)"
    if ($Tag) { $line += "  ($Tag)" }
    $sepLen = [Math]::Min(80, $line.Length)
    Write-Host ''
    Write-Host ('=' * $sepLen) -ForegroundColor DarkCyan
    Write-Host $line -ForegroundColor Cyan
    Write-Host ('=' * $sepLen) -ForegroundColor DarkCyan
}

function Write-ActionError {
    param(
        [Parameter(Mandatory)] [object] $Action,
        [Parameter(Mandatory)] $ErrorRecord
    )
    Write-Host "BŁĄD w akcji '$($Action.Id)': $($ErrorRecord.Exception.Message)" -ForegroundColor Red
    Write-Host $ErrorRecord.ScriptStackTrace -ForegroundColor DarkRed
    Write-ActionEvent -ActionId $Action.Id -Status 'Failed' -Message $ErrorRecord.Exception.Message
}

function Write-Summary {
    param([hashtable] $Summary, [int] $Total)
    Write-Host ''
    Write-Host 'PODSUMOWANIE' -ForegroundColor Yellow
    Write-Host "  Wykonane:  $($Summary.Done)" -ForegroundColor Green
    Write-Host "  Pominięte: $($Summary.Skipped)" -ForegroundColor DarkYellow
    Write-Host "  Błędy:     $($Summary.Failed)" -ForegroundColor Red
    Write-Host "  Razem:     $Total"
}

function Write-Plan {
    param([object[]] $Actions, [object] $State)
    Write-Host ''
    Write-Host 'PLAN (DryRun):' -ForegroundColor Yellow
    $i = 0
    foreach ($a in $Actions) {
        $i++
        $st = $State.Actions[$a.Id]
        if (-not $st) { $st = '-' }
        '{0,3}. [{1,-8}] {2} - {3}' -f $i, $st, $a.Id, $a.Description | Write-Host
    }
}

function Write-DryRunStep {
    <#
    .SYNOPSIS
        Wypisuje na ekranie podgląd kroków w sekcji 'Plan (DryRun)'.
    #>
    param(
        [Parameter(Mandatory)] [string] $StepName,
        [hashtable] $Parameters,
        [string] $Note
    )
    $line = "  [DRY] $StepName"
    if ($Parameters -and $Parameters.Count -gt 0) {
        $pairs = foreach ($k in $Parameters.Keys) {
            $v = $Parameters[$k]
            if ($null -eq $v) { continue }
            if ($v -is [array]) { $v = '[' + ($v -join ', ') + ']' }
            "$k=$v"
        }
        $line += '  ' + ($pairs -join '  ')
    }
    Write-Host $line -ForegroundColor DarkYellow
    if ($Note) {
        Write-Host "        $Note" -ForegroundColor DarkGray
    }
}
