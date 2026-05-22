@{
    Id          = 'restore-vscode-settings'
    Description = 'Przywracanie ustawień VS Code'
    Steps       = {
        $src = Join-Path $Ctx.Backup 'vscode\settings.json'
        $dst = Join-Path $Ctx.AppDataRoaming 'Code\User\settings.json'

        if (-not (Test-Path $src)) {
            throw "Brak kopii zapasowej ustawień VS Code: $src. Upewnij się, że akcja backupu została wykonana przed reinstalacją."
        }

        Step-CopyFiles -Source $src -Destination $dst -Overwrite
    }
}
