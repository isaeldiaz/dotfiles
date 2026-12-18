[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('\Adotfiles-prompt-[a-f0-9]{32}\z')][string]$PipeName,
    [Parameter(Mandatory)][string]$CodexPath
)

$ErrorActionPreference = 'Stop'

# Keep prompt data and output encoding local to this invocation, even with -NoExit.
& {
    $pipe = [IO.Pipes.NamedPipeClientStream]::new('.', $PipeName, [IO.Pipes.PipeDirection]::In)
    $reader = [IO.BinaryReader]::new($pipe)
    try {
        $pipe.Connect(10000)
        $length = $reader.ReadInt32()
        if ($length -le 0) {
            throw 'The launcher did not send a complete prompt.'
        }
        $bytes = $reader.ReadBytes($length)
        if ($bytes.Length -ne $length) {
            throw 'The launcher did not send a complete prompt.'
        }
        $prompt = [Text.Encoding]::UTF8.GetString($bytes)
    }
    finally {
        $reader.Dispose()
    }

    $OutputEncoding = [Text.UTF8Encoding]::new($false)
    $codexArguments = @(
        'exec', '--ephemeral', '--sandbox', 'read-only', '--skip-git-repo-check',
        '--disable', 'hooks',
        '-c', 'skills.include_instructions=false',
        '-c', "skills.config=[{name='noverbose',enabled=false},{name='source-command-noverbose',enabled=false}]",
        '-'
    )
    $prompt | & $CodexPath @codexArguments
    if ($LASTEXITCODE -ne 0) {
        throw "Codex exited with code $LASTEXITCODE. See its output above."
    }
}
