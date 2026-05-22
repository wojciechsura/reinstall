<#
.SYNOPSIS
    Buduje $Ctx — obiekt kontekstu udostępniany wszystkim krokom.
.NOTES
    WYMAGA: Assertions.ps1
#>

. "$Script:LibDir\Assertions.ps1"

#region include guard
if (-not $Script:_LibsLoaded.Add('Context')) { return }
#endregion

function Initialize-Context {
    <#
    .SYNOPSIS
        Buduje hashtable z katalogami specjalnymi i danymi środowiska,
        udostępnianą wszystkim krokom jako $Ctx.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Root,
        [Parameter(Mandatory)] [string] $ResourceDir,
        [Parameter(Mandatory)] [string] $BackupDir
    )

    $ctx = [ordered] @{
        # Katalogi skryptu
        ScriptRoot     = $Root
        Resources      = $ResourceDir
        Backup         = $BackupDir

        # Profil użytkownika
        UserProfile    = $env:USERPROFILE
        UserName       = $env:USERNAME
        Desktop        = [Environment]::GetFolderPath('Desktop')
        Documents      = [Environment]::GetFolderPath('MyDocuments')
        Downloads      = Join-Path $env:USERPROFILE 'Downloads'
        StartMenu      = [Environment]::GetFolderPath('StartMenu')
        Programs       = [Environment]::GetFolderPath('Programs')   # Start Menu\Programs
        Startup        = [Environment]::GetFolderPath('Startup')
        AppDataRoaming = [Environment]::GetFolderPath('ApplicationData')
        AppDataLocal   = [Environment]::GetFolderPath('LocalApplicationData')

        # Katalogi wspólne
        PublicDesktop  = [Environment]::GetFolderPath('CommonDesktopDirectory')
        CommonStart    = [Environment]::GetFolderPath('CommonStartMenu')
        CommonPrograms = [Environment]::GetFolderPath('CommonPrograms')
        ProgramData    = $env:ProgramData

        # Katalogi systemowe
        ProgramFiles   = $env:ProgramFiles
        ProgramFilesX86 = ${env:ProgramFiles(x86)}
        System32       = [Environment]::GetFolderPath('System')
        Windows        = $env:SystemRoot
        Temp           = [System.IO.Path]::GetTempPath()

        # Środowisko
        IsAdmin        = Test-IsAdmin
        ComputerName   = $env:COMPUTERNAME
        PSVersion      = $PSVersionTable.PSVersion.ToString()
    }

    foreach ($dir in @($ResourceDir, $BackupDir)) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }

    return $ctx
}

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p  = [Security.Principal.WindowsPrincipal] $id
    return $p.IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
}
