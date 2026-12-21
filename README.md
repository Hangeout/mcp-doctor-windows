# MCP Doctor for Windows

A PowerShell tool by [Hangeout (Kaike)](https://github.com/Hangeout) for checking the local MCP configuration used by Claude Code and Codex.

The script looks for `git`, `node`, and `npx` on your terminal's PATH. It checks the basic fields of `stdio`, `http`, and `sse` entries in Claude Code's `.mcp.json`. It can also ask the installed Codex CLI to load and list the MCP configuration for the current directory. The checks do not verify whether servers respond.

## Quick start

Open the tool's folder in Windows PowerShell 5.1 or PowerShell 7.

```powershell
.\Test-McpEnvironment.ps1 -ClaudeConfig .\examples\valid-mcp.json
$LASTEXITCODE  # Expected: 0

.\Test-McpEnvironment.ps1 -ClaudeConfig .\examples\invalid-mcp.json
$LASTEXITCODE  # Expected: 1
```

The invalid example leaves out `command` for a `stdio` server and uses a relative URL for an `http` server. Missing tools on PATH produce warnings. Failed configuration checks produce exit code `1`.

## Check a project

Run the script from the project directory so it can find that project's `.mcp.json` and the Codex CLI can load the settings that apply there. Replace the script path with the location where you saved it.

```powershell
& 'C:\path\to\Test-McpEnvironment.ps1' -CheckCodex
```

Use `-ClaudeConfig` to specify a different JSON file containing an `mcpServers` object. The Claude Code check is skipped when the current directory has no `.mcp.json` and no file is specified. `-CheckCodex` requires the `codex` CLI on PATH.

Claude Code diagnostics identify each server by its position in `mcpServers`. The script does not edit settings or print configured arguments, URLs, headers, or credentials.

[Claude Code MCP documentation](https://code.claude.com/docs/en/mcp) · [Codex MCP documentation](https://developers.openai.com/learn/docs-mcp)
