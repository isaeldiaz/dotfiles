$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'PromptLauncher.psm1') -Force

function Assert-Throws {
    param([scriptblock]$Action, [string]$Message)

    try { & $Action }
    catch {
        if ($_.Exception.Message -like $Message) { return }
        throw
    }

    throw "Expected error matching '$Message'."
}

$directory = Join-Path ([IO.Path]::GetTempPath()) ('prompt-launcher-test-' + [guid]::NewGuid())
$null = New-Item -ItemType Directory -Path $directory
$template = Join-Path $directory 'custom-test.md'
try {
    $unicode = 'caf' + [char]0x00E9 + ' ' + [char]::ConvertFromUtf32(0x1F680)
    $instructions = "# $unicode`nPreserve the formatting."
    $inputText = "  $unicode`r`n`r`nSecond line  "
    $expected = $instructions + "`r`n`r`n" + $inputText

    $temporaryUrl = 'https://chatgpt.com/?temporary-chat=true'
    if ((Get-ChatGptTemporaryUrl) -cne $temporaryUrl) { throw 'Unexpected clipboard mode URL.' }
    $testPrompt = "$inputText&temporary-chat=false#test"
    $prefix = $temporaryUrl + '&prompt='
    $url = Get-ChatGptTemporaryUrl -Prompt $testPrompt
    if (-not $url.StartsWith($prefix) -or ([uri]$url).Fragment -or
            [uri]::UnescapeDataString($url.Substring($prefix.Length)) -cne $testPrompt -or
            $url -match 'temporary-chat=false') {
        throw 'URL mode changed the prompt or its destination.'
    }

    foreach ($bom in @($false, $true)) {
        $encoding = New-Object System.Text.UTF8Encoding($bom)
        [IO.File]::WriteAllText($template, ($instructions + "`n"), $encoding)
        $loaded = Get-PromptTemplate $directory 'custom-test'
        $actual = New-ChatGptPrompt -Instructions $loaded -InputText $inputText
        if ($actual -cne $expected) { throw 'Unicode or multiline prompt changed.' }
    }

    if ((Get-PromptProfile $directory) -cne 'custom-test') { throw 'Profile discovery failed.' }
    foreach ($empty in @('', " `r`n`t")) {
        if ($null -ne (New-ChatGptPrompt -Instructions $instructions -InputText $empty)) {
            throw 'Empty input produced a prompt.'
        }
    }

    Assert-Throws { Get-PromptTemplate $directory 'missing' } '*was not found*'
    Assert-Throws { Get-PromptTemplate $directory '../custom-test' } '*without .md*'
    [IO.File]::WriteAllText($template, "`t`n")
    Assert-Throws { Get-PromptTemplate $directory 'custom-test' } '*is empty*'
    [IO.File]::WriteAllBytes($template, [byte[]]@(0xC3, 0x28))
    Assert-Throws { Get-PromptTemplate $directory 'custom-test' } '*UTF-8*'
    [IO.File]::WriteAllBytes($template, [byte[]]@(0x61, 0x00))
    Assert-Throws { Get-PromptTemplate $directory 'custom-test' } '*UTF-8 plain text*'

    $templates = Join-Path $PSScriptRoot 'templates'
    foreach ($profile in @('general', 'english', 'norsk', 'translate', 'code-review', 'research')) {
        $null = Get-PromptTemplate $templates $profile
    }

    Write-Output "Prompt launcher tests passed on PowerShell $($PSVersionTable.PSVersion)."
}
finally {
    if (Test-Path -LiteralPath $template) { Remove-Item -LiteralPath $template }
    Remove-Item -LiteralPath $directory
}
