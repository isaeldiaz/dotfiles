[CmdletBinding()]
param(
    [switch]$Uninstall,
    [ValidatePattern('\A(?:[A-Z0-9]|F(?:[1-9]|1[01]))\z')]
    [string]$HotkeyKey = 'F10',
    [string]$Profile = 'general',
    [ValidateSet('Codex', 'Clipboard', 'Url')][string]$Mode = 'Codex'
)

$ErrorActionPreference = 'Stop'
$desktop = [Environment]::GetFolderPath('DesktopDirectory')
if (-not $desktop -or -not (Test-Path -LiteralPath $desktop -PathType Container)) {
    throw 'The Windows desktop folder is unavailable.'
}

$description = 'ChatGPT Prompt Launcher (dotfiles)'
$key = $HotkeyKey.ToUpperInvariant()
$hotkey = if ($key -eq 'F10') { 'Ctrl+F10' } else { "Ctrl+Alt+$key" }
$shortcuts = @(
    @{ Name = 'ChatGPT Prompt Launcher'; Hotkey = $hotkey; Profile = $Profile; Mode = $Mode }
    @{ Name = 'ChatGPT Prompt Launcher - Norsk'; Hotkey = 'Ctrl+Shift+N'; Profile = 'norsk'; Mode = 'Codex' }
)
$shell = New-Object -ComObject WScript.Shell
foreach ($entry in $shortcuts) {
    $entry.Path = Join-Path $desktop ($entry.Name + '.lnk')
    try { $entry.Existing = Get-Item -LiteralPath $entry.Path -Force -ErrorAction Stop }
    catch [System.Management.Automation.ItemNotFoundException] { $entry.Existing = $null }
    if ($entry.Existing -and ($entry.Existing.PSIsContainer -or $entry.Existing.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint))) {
        throw "A different item already exists at '$($entry.Path)'."
    }
    $entry.Link = $shell.CreateShortcut($entry.Path)
    if ($entry.Existing -and $entry.Link.Description -cne $description) {
        throw "A different item already exists at '$($entry.Path)'."
    }
}

if ($Uninstall) {
    foreach ($entry in $shortcuts) {
        if ($entry.Existing) {
            Remove-Item -LiteralPath $entry.Path
            Write-Output "Removed $($entry.Path)"
        }
    }
    return
}

$launcherDir = Join-Path $PSScriptRoot 'powershell\prompt-launcher'
Import-Module (Join-Path $launcherDir 'PromptLauncher.psm1')
$templates = Join-Path $launcherDir 'templates'
foreach ($entry in $shortcuts) {
    $null = Get-PromptTemplate -Directory $templates -Profile $entry.Profile
}

$launcher = Join-Path $launcherDir 'Start-PromptLauncher.ps1'
$powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
foreach ($entry in $shortcuts) {
    $shortcut = $entry.Link
    $arguments = '-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "{0}" -Profile "{1}"' -f $launcher, $entry.Profile
    if ($entry.Mode -ne 'Codex') {
        $arguments += ' -Mode ' + $entry.Mode
    }

    $actualHotkey = ($shortcut.Hotkey -split '\+' | Sort-Object) -join '+'
    $expectedHotkey = ($entry.Hotkey -split '\+' | Sort-Object) -join '+'
    if (-not $entry.Existing -or $shortcut.TargetPath -ne $powershell -or $shortcut.Arguments -cne $arguments -or
            $shortcut.WorkingDirectory -ne $launcherDir -or $actualHotkey -ne $expectedHotkey -or $shortcut.WindowStyle -ne 7) {
        $shortcut.Description = $description
        $shortcut.TargetPath = $powershell
        $shortcut.Arguments = $arguments
        $shortcut.WorkingDirectory = $launcherDir
        $shortcut.Hotkey = $entry.Hotkey
        $shortcut.WindowStyle = 7
        $shortcut.Save()
    }
    Write-Output "$($entry.Hotkey) opens $($entry.Path)"
}
