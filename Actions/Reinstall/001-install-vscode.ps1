@{
    Id          = 'install-vscode'
    Description = 'Instalacja Visual Studio Code'
    Steps       = {
        Step-WinGetInstall -PackageId 'Microsoft.VisualStudioCode' -AdditionalArgs '--scope machine'

        $target   = Join-Path $Ctx.ProgramFiles 'Microsoft VS Code\Code.exe'
        $shortcut = Join-Path $Ctx.Desktop 'Visual Studio Code.lnk'
        Step-CreateShortcut -TargetPath $target -ShortcutPath $shortcut
    }
}
