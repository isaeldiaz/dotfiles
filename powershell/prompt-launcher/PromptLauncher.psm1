$profilePattern = '\A[A-Za-z0-9][A-Za-z0-9_-]*\z'

function Get-PromptProfile {
    param([Parameter(Mandatory)][string]$Directory)

    Get-ChildItem -LiteralPath $Directory -File -Filter '*.md' -ErrorAction Stop |
        Where-Object { $_.Extension -eq '.md' -and $_.BaseName -match $profilePattern } |
        Select-Object -ExpandProperty BaseName | Sort-Object
}

function Get-PromptTemplate {
    param(
        [Parameter(Mandatory)][string]$Directory,
        [Parameter(Mandatory)][string]$Profile
    )

    if ($Profile -notmatch $profilePattern) {
        throw 'Use a profile name with letters, digits, hyphens or underscores, without .md.'
    }

    $path = Join-Path $Directory "$Profile.md"
    try { $file = Get-Item -LiteralPath $path -ErrorAction Stop }
    catch [System.Management.Automation.ItemNotFoundException] { $file = $null }
    if (-not $file -or $file.PSIsContainer) {
        throw "Prompt template '$Profile.md' was not found."
    }

    $utf8 = [Text.UTF8Encoding]::new($false, $true)
    try {
        $instructions = $utf8.GetString([IO.File]::ReadAllBytes($file.FullName)).TrimStart([char]0xFEFF)
    }
    catch [System.Text.DecoderFallbackException] {
        throw "Save '$Profile.md' as UTF-8."
    }

    if ($instructions.Contains([string][char]0)) {
        throw "Save '$Profile.md' as UTF-8 plain text."
    }
    if ([string]::IsNullOrWhiteSpace($instructions)) {
        throw "Prompt template '$Profile.md' is empty."
    }

    return $instructions
}

function New-ChatGptPrompt {
    param(
        [Parameter(Mandatory)][string]$Instructions,
        [AllowEmptyString()][string]$InputText
    )

    if (-not [string]::IsNullOrWhiteSpace($InputText)) {
        return $Instructions.TrimEnd() + "`r`n`r`n" + $InputText
    }
}

function Get-ChatGptTemporaryUrl {
    param([string]$Prompt)

    $url = 'https://chatgpt.com/?temporary-chat=true'
    if ($Prompt) {
        try { $url += '&prompt=' + [uri]::EscapeDataString($Prompt) }
        catch [UriFormatException] { throw 'This prompt is too long for URL mode. Use clipboard mode.' }
    }

    return $url
}

function Start-CodexPrompt {
    param([Parameter(Mandatory)][string]$Prompt)

    $codex = Get-Command -Name codex.exe, codex.cmd -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty Source
    if (-not $codex) {
        $local = [Environment]::GetFolderPath('LocalApplicationData')
        $codex = Join-Path $local 'Programs\OpenAI\Codex\bin\codex.exe'
        if (-not (Test-Path -LiteralPath $codex -PathType Leaf)) {
            throw 'Codex CLI was not found. Install it or select Use browser.'
        }
    }

    $pipeName = 'dotfiles-prompt-' + [guid]::NewGuid().ToString('N')
    $direction = [IO.Pipes.PipeDirection]::Out
    $transmission = [IO.Pipes.PipeTransmissionMode]::Byte
    $options = [IO.Pipes.PipeOptions]::Asynchronous
    if ($PSVersionTable.PSEdition -eq 'Desktop') {
        # Windows PowerShell's .NET Framework lacks PipeOptions.CurrentUserOnly.
        $security = New-Object IO.Pipes.PipeSecurity
        $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User
        $security.SetAccessRule([IO.Pipes.PipeAccessRule]::new($sid, 'FullControl', 'Allow'))
        $pipe = [IO.Pipes.NamedPipeServerStream]::new($pipeName, $direction, 1, $transmission, $options, 0, 0, $security)
    }
    else {
        $options = $options -bor [IO.Pipes.PipeOptions]::CurrentUserOnly
        $pipe = [IO.Pipes.NamedPipeServerStream]::new($pipeName, $direction, 1, $transmission, $options)
    }

    try {
        $runner = Join-Path $PSScriptRoot 'Invoke-CodexPrompt.ps1'
        $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $homeDirectory = [Environment]::GetFolderPath('UserProfile')
        $arguments = '-NoLogo -NoProfile -NoExit -ExecutionPolicy RemoteSigned -File "{0}" -PipeName {1} -CodexPath "{2}"' -f $runner, $pipeName, $codex
        $connection = $pipe.WaitForConnectionAsync()
        Start-Process -FilePath $powershell -ArgumentList $arguments -WorkingDirectory $homeDirectory -WindowStyle Normal -ErrorAction Stop
        if (-not $connection.Wait(10000)) {
            throw 'The Codex terminal did not connect. Check the terminal for errors or select Use browser.'
        }

        # Frame the UTF-8 payload so an interrupted transfer cannot send a partial prompt.
        $utf8 = [Text.Encoding]::UTF8.GetBytes($Prompt)
        $message = [byte[]]::new(4 + $utf8.Length)
        [BitConverter]::GetBytes($utf8.Length).CopyTo($message, 0)
        $utf8.CopyTo($message, 4)
        $write = $pipe.WriteAsync($message, 0, $message.Length)
        if (-not $write.Wait(10000)) {
            throw 'The Codex terminal did not receive the full prompt.'
        }
    }
    finally {
        $pipe.Dispose()
    }
}

function Open-RunningChatGptApp {
    $sessionId = [Diagnostics.Process]::GetCurrentProcess().SessionId
    $running = @(Get-Process -Name ChatGPT -ErrorAction SilentlyContinue | Where-Object SessionId -eq $sessionId)
    if (-not $running) { return $false }

    try {
        $window = $running | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | Select-Object -First 1
        if ($window) {
            if (-not ('PromptLauncher.WindowActivation' -as [type])) {
                Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace PromptLauncher
{
    public static class WindowActivation
    {
        private const int RestoreWindow = 9;

        [DllImport("user32.dll")]
        private static extern bool IsIconic(IntPtr window);

        [DllImport("user32.dll")]
        private static extern bool ShowWindowAsync(IntPtr window, int showCommand);

        [DllImport("user32.dll")]
        private static extern bool SetForegroundWindow(IntPtr window);

        public static bool TryActivate(IntPtr window)
        {
            if (IsIconic(window))
            {
                ShowWindowAsync(window, RestoreWindow);
            }
            return SetForegroundWindow(window);
        }
    }
}
'@
            }
            return [PromptLauncher.WindowActivation]::TryActivate($window.MainWindowHandle)
        }

        $app = Get-StartApps -ErrorAction Stop | Where-Object {
            $_.Name -in @('ChatGPT', 'ChatGPT Classic') -and $_.AppID -like 'OpenAI.*!*'
        } | Sort-Object Name | Select-Object -First 1
        if (-not $app) { return $false }

        $shell = New-Object -ComObject Shell.Application -ErrorAction Stop
        $item = $shell.NameSpace('shell:AppsFolder').ParseName($app.AppID)
        if (-not $item) { return $false }

        $null = $item.InvokeVerb()
        return $true
    }
    catch {
        return $false
    }
}

Export-ModuleMember -Function Get-PromptProfile, Get-PromptTemplate, New-ChatGptPrompt, Get-ChatGptTemporaryUrl, Start-CodexPrompt, Open-RunningChatGptApp
