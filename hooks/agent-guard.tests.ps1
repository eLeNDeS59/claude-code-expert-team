# Tests for agent-guard.ps1: every case feeds a real tool-call JSON through stdin, the way Claude Code does.
#   pwsh -NoProfile -File ~/.claude/hooks/agent-guard.tests.ps1 [-Guard <a candidate copy next to the real one>]
# Want: none (no decision) | deny.   Why: a word the deny reason must contain.
param([string]$Guard = (Join-Path $PSScriptRoot 'agent-guard.ps1'))
$guard = (Resolve-Path -LiteralPath $Guard).ProviderPath
$cases = @(
    # ---- the roster starts ----
    @{ N = 'a roster reviewer';                   Type = 'code-reviewer';        Want = 'none' }
    @{ N = 'a roster writer';                     Type = 'android-developer';    Want = 'none' }
    @{ N = 'a roster writer with model and copy'; Type = 'backend-developer';    Want = 'none'; Extra = @{ model = 'opus'; isolation = 'worktree'; effort = 'xhigh' } }
    @{ N = 'the lead file itself';                Type = 'project-lead';         Want = 'none' }
    # ---- everything else does not ----
    @{ N = 'the generic agent';                   Type = 'general-purpose';      Want = 'deny'; Why = 'roster' }
    @{ N = 'the search agent';                    Type = 'Explore';              Want = 'deny' }
    @{ N = 'the planning agent';                  Type = 'Plan';                 Want = 'deny' }
    @{ N = 'the catch-all agent';                 Type = 'claude';               Want = 'deny' }
    @{ N = 'a plugin''s reviewer';                Type = 'ecc:code-reviewer';    Want = 'deny'; Why = 'code-reviewer' }
    @{ N = 'a plugin''s agent, other plugin';     Type = 'agent-skills:test-engineer'; Want = 'deny' }
    @{ N = 'no type at all';                      NoType = $true;                Want = 'deny'; Why = 'generic agent' }
    @{ N = 'an empty type';                       Type = '';                     Want = 'deny'; Why = 'generic agent' }
    @{ N = 'a fork of the session';               Type = 'fork';                 Want = 'deny'; Why = 'fork' }
    @{ N = 'a roster name in the wrong case';     Type = 'Code-Reviewer';        Want = 'deny' }
    @{ N = 'a roster name with a suffix';         Type = 'code-reviewer-2';      Want = 'deny' }
    # ---- the app's own utilities pass ----
    @{ N = 'page fetch stand-in';                 Type = 'web-fetch';            Want = 'none' }
    @{ N = 'the product guide';                   Type = 'claude-code-guide';    Want = 'none' }
    @{ N = 'status line set-up';                  Type = 'statusline-setup';     Want = 'none' }
    # ---- other tools, unreadable input, a missing roster: no decision ----
    @{ N = 'the old tool name';                   Tool = 'Task'; Type = 'general-purpose'; Want = 'deny' }
    @{ N = 'another tool';                        Tool = 'Bash'; Type = 'general-purpose'; Want = 'none' }
    @{ N = 'a task-list tool';                    Tool = 'TaskCreate'; Type = 'general-purpose'; Want = 'none' }
    @{ N = 'input that is not JSON';              Raw = 'this is not json';      Want = 'none' }
    @{ N = 'a launch without any input';          Raw = '{"tool_name":"Agent"}'; Want = 'none' }
    @{ N = 'a launch whose input is not an object'; Raw = '{"tool_name":"Agent","tool_input":"general-purpose"}'; Want = 'none' }
    @{ N = 'keys that differ only in case';       Raw = '{"tool_name":"Agent","Tool_Name":"x","tool_input":{"subagent_type":"general-purpose"}}'; Want = 'deny' }
    @{ N = 'empty input';                         Raw = '';                      Want = 'none' }
    @{ N = 'no roster folder next to the guard';  Type = 'general-purpose';      Want = 'none'; Orphan = $true }
)

$pwsh = (Get-Process -Id $PID).Path
$orphanFolder = Join-Path ([IO.Path]::GetTempPath()) ("agent-guard-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory (Join-Path $orphanFolder 'hooks') | Out-Null
$orphan = Join-Path $orphanFolder 'hooks\agent-guard.ps1'
Copy-Item -LiteralPath $guard -Destination $orphan
$results = foreach ($c in $cases) {
    $json = if ($c.ContainsKey('Raw')) { $c.Raw } else {
        $toolInput = [ordered]@{ description = 'test launch'; prompt = 'do nothing' }
        if (-not $c.NoType) { $toolInput.subagent_type = $c.Type }
        if ($c.Extra) { foreach ($key in $c.Extra.Keys) { $toolInput[$key] = $c.Extra[$key] } }
        [ordered]@{ session_id = 'test'; hook_event_name = 'PreToolUse'; tool_name = $(if ($c.Tool) { $c.Tool } else { 'Agent' }); tool_input = $toolInput } | ConvertTo-Json -Depth 5 -Compress
    }
    $target = if ($c.Orphan) { $orphan } else { $guard }
    $all = @($json | & $pwsh -NoProfile -File $target 2>&1)
    $code = $LASTEXITCODE
    $complaint = ($all | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | Out-String).Trim()     # the guard writes here when it could not judge a call
    $out = ($all | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] } | Out-String).Trim()
    $got = 'none'; $reason = ''
    if ($out) { try { $d = ($out | ConvertFrom-Json).hookSpecificOutput; $got = $d.permissionDecision; $reason = $d.permissionDecisionReason } catch { $got = "unparsable: $out" } }
    if ($complaint -and -not $c.ContainsKey('Raw')) { $got = "error: $complaint" }
    $ok = ($got -eq $c.Want) -and ($code -eq 0) -and (-not $c.Why -or $reason -match $c.Why)
    [pscustomobject]@{ Ok = $ok; Name = $c.N; Want = $c.Want; Got = $got; Code = $code }
}
Remove-Item -LiteralPath $orphanFolder -Recurse -Force -ErrorAction SilentlyContinue
$failed = @($results | Where-Object { -not $_.Ok })
foreach ($f in $failed) { "FAIL  $($f.Name): want $($f.Want), got $($f.Got) (exit $($f.Code))" }
"$($results.Count - $failed.Count) of $($results.Count) roster guard cases passed"
if ($failed.Count) { exit 1 }
exit 0
