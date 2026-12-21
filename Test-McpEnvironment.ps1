# Author: Kaike Costa
# Checks the local environment and MCP configuration on Windows.

[CmdletBinding()]
param(
    [string]$ClaudeConfig,
    [switch]$CheckCodex
)

$failures = 0

Write-Host 'Tools on PATH'
foreach ($tool in 'git', 'node', 'npx') {
    $command = Get-Command -Name $tool -CommandType Application -ErrorAction SilentlyContinue
    if ($command) {
        Write-Host "[OK] Found $tool."
    }
    else {
        Write-Host "[WARNING] $tool is missing from this terminal's PATH."
    }
}

Write-Host "`nClaude Code MCP"
if ($ClaudeConfig -or (Test-Path -LiteralPath '.mcp.json' -PathType Leaf)) {
    if (-not $ClaudeConfig) {
        $ClaudeConfig = '.mcp.json'
    }

    try {
        $content = Get-Content -LiteralPath $ClaudeConfig -Raw -Encoding UTF8 -ErrorAction Stop
        $config = ConvertFrom-Json -InputObject $content -ErrorAction Stop
    }
    catch {
        $config = $null
    }

    if ($content -notmatch '^\s*\{' -or $config -isnot [pscustomobject] -or
        $config.mcpServers -isnot [pscustomobject]) {
        Write-Host '[ERROR] Check that the file exists, contains readable JSON, and defines an mcpServers object.'
        $failures++
    }
    else {
        $servers = @($config.mcpServers.PSObject.Properties)
        if ($servers.Count -eq 0) {
            Write-Host '[INFO] The file defines no MCP servers.'
        }

        $position = 0
        foreach ($server in $servers) {
            $position++
            $settings = $server.Value
            $problem = $null
            if ($settings -isnot [pscustomobject]) {
                $problem = 'the entry must be a JSON object.'
            }
            elseif ($null -ne $settings.PSObject.Properties['type'] -and $settings.type -isnot [string]) {
                $problem = 'type must be a string.'
            }
            elseif ($null -eq $settings.type -or $settings.type -ceq 'stdio') {
                if ($settings.command -isnot [string] -or [string]::IsNullOrWhiteSpace($settings.command)) {
                    $problem = 'set command to the server executable.'
                }
                elseif ($settings.PSObject.Properties['args'] -and ($settings.args -isnot [array] -or
                    @($settings.args | Where-Object { $_ -isnot [string] }).Count -gt 0)) {
                    $problem = 'args must be an array of strings.'
                }
            }
            elseif ($settings.type -ceq 'http' -or $settings.type -ceq 'sse') {
                $address = $null
                if ($settings.url -isnot [string] -or
                    -not [uri]::TryCreate($settings.url, [UriKind]::Absolute, [ref]$address) -or
                    $address.Scheme -notin 'http', 'https' -or -not $address.Host) {
                    $problem = 'set url to a valid HTTP or HTTPS address.'
                }
            }
            else {
                $problem = 'set type to stdio, http, or sse.'
            }

            if ($problem) {
                Write-Host "[ERROR] Server ${position}: $problem"
                $failures++
                continue
            }

            Write-Host "[OK] Server ${position}: required fields look valid."
            if ($settings.command -match '^(npx|npm)(\.cmd)?$') {
                Write-Host '[INFO] If startup fails on Windows, see the Claude Code MCP guidance for cmd /c.'
            }
        }
    }
}
else {
    Write-Host '[INFO] No .mcp.json in the current directory. Use -ClaudeConfig to check another file.'
}

if ($CheckCodex) {
    Write-Host "`nCodex MCP"
    $codex = Get-Command -Name codex -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $codex) {
        Write-Host '[ERROR] The Codex CLI is missing from this terminal''s PATH.'
        $failures++
    }
    else {
        try {
            & $codex.Path mcp list 2>$null | Out-Null
            $listed = $LASTEXITCODE -eq 0
        }
        catch {
            $listed = $false
        }

        if ($listed) {
            Write-Host '[OK] The Codex CLI loaded and listed the MCP configuration.'
        }
        else {
            Write-Host '[ERROR] Codex could not list its MCP configuration. Run codex mcp list locally for details.'
            $failures++
        }
    }
}

if ($failures -gt 0) {
    exit 1
}
exit 0
