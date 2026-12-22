# PreToolUse guard for the Agent tool: only the roster starts (CLAUDE.md section 4, Strict Agent Roster).
#
# It reads the Agent tool call as JSON on stdin and denies a launch whose subagent_type is not one of the agent
# files in ~/.claude/agents: a generic agent (general-purpose, Explore, Plan, claude), a plugin's agent
# (plugin:name), a launch that names no type at all (that starts a generic agent), or a fork of the session.
# The deny reason tells the caller which roster agent to launch instead.
# It prints nothing for a roster agent, and for the app's own utilities that have no roster equivalent:
#   web-fetch (stands in for a missing page-fetch tool), claude-code-guide, statusline-setup.
#
# It is a backstop, not a wall: agents started by a workflow script or by a skill that runs in its own agent
# may not pass through this hook, and the written rule still applies to them.
# It fails open: a call it cannot read, or a roster folder it cannot find, gets no decision.
# Tests: pwsh -NoProfile -File ~/.claude/hooks/agent-guard.tests.ps1   (run them after any change here)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture   # tr-TR would break case-insensitive matching on I/i

function Send-Deny([string]$Reason) {
    [ordered]@{ hookSpecificOutput = [ordered]@{ hookEventName = 'PreToolUse'; permissionDecision = 'deny'; permissionDecisionReason = $Reason } } |
        ConvertTo-Json -Compress -Depth 4 -EscapeHandling EscapeNonAscii
    exit 0
}

$call = $null
try {
    try { [Console]::InputEncoding = [Text.UTF8Encoding]::new($false) } catch { $call = $null }   # a redirected stdin may refuse it; the default still reads ASCII names
    $call = [Console]::In.ReadToEnd() | ConvertFrom-Json -AsHashtable
} catch { exit 0 }
if ($call -isnot [Collections.IDictionary]) { exit 0 }

try {
    if ([string]$call['tool_name'] -cnotin 'Agent', 'Task') { exit 0 }
    $toolInput = $call['tool_input']
    if ($toolInput -isnot [Collections.IDictionary]) { exit 0 }      # not a launch this guard can read
    $agentFolder = Join-Path (Split-Path -Parent $PSScriptRoot) 'agents'
    if (-not (Test-Path -LiteralPath $agentFolder -PathType Container)) { exit 0 }
    $roster = @(Get-ChildItem -LiteralPath $agentFolder -Filter *.md -File | ForEach-Object { $_.BaseName } | Sort-Object)
    if ($roster.Count -lt 5) { exit 0 }                       # not a roster this guard can speak for
    $utilities = 'web-fetch', 'claude-code-guide', 'statusline-setup'

    $type = ([string]$toolInput['subagent_type']).Trim()
    if ($type -and ($type -cin $roster -or $type -cin $utilities)) { exit 0 }

    $what = if (-not $type) { 'no agent type, which starts a generic agent' }
    elseif ($type -ceq 'fork') { 'a fork of this session, which is not a roster agent' }
    else { "'$type'" }
    Send-Deny ("Blocked by the owner's roster guard (CLAUDE.md section 4): this launch names $what. Only the $($roster.Count) roster agents in ~/.claude/agents start (the app's own page-fetch, guide and status-line helpers aside), also when a skill or plugin says otherwise. " +
        'Launch the matching roster agent with an expert brief: implementing -> the platform writer; code review -> code-reviewer; security -> security-auditor; tests -> test-engineer; screens and design review -> ui-ux-architect; ' +
        'docs -> docs-writer; build errors -> the platform writer; performance -> performance-optimizer; planning, searching and small edits -> do them yourself. ' +
        "Roster: $($roster -join ', ').")
} catch {
    [Console]::Error.WriteLine("agent-guard.ps1 could not judge this call and let it through: $($_.Exception.Message)")
}
exit 0
