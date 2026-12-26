# Tests for rules-check.ps1: is a guard that looks registered really started? Made-up setup folders in the temp folder
# only (the rules, agent files, tools and guards are copied there); the real settings are never read.
#   pwsh -NoProfile -File ~/.claude/tools/rules-check.tests.ps1
$real = Split-Path -Parent $PSScriptRoot
$pwsh = (Get-Process -Id $PID).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ('rules-check-test-' + [guid]::NewGuid().ToString('N'))
$script:fails = 0
function Check([string]$What, [bool]$Ok) { if ($Ok) { "ok    $What" } else { "FAIL  $What"; $script:fails++ } }
try {
    $root = Join-Path $work 'home\.claude'
    New-Item -ItemType Directory -Path $root -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $real 'CLAUDE.md') -Destination $root
    foreach ($name in 'agents', 'tools', 'hooks') { Copy-Item -LiteralPath (Join-Path $real $name) -Destination (Join-Path $root $name) -Recurse }
    if (Test-Path -LiteralPath (Join-Path $real 'rules')) { Copy-Item -LiteralPath (Join-Path $real 'rules') -Destination (Join-Path $root 'rules') -Recurse }      # a folder newer setups have
    $tool = Join-Path $root 'tools\rules-check.ps1'
    $forward = $root -replace '\\', '/'
    $elsewhere = Join-Path $work 'draft\hooks'
    New-Item -ItemType Directory -Path $elsewhere -Force | Out-Null
    foreach ($name in @(Get-ChildItem -LiteralPath (Join-Path $root 'hooks') -Filter *.ps1 -File | Where-Object { $_.Name -notlike '*.tests.ps1' } | ForEach-Object { $_.Name })) { Set-Content -LiteralPath (Join-Path $elsewhere $name) -Value 'exit 0' }
    $blockText = (& $pwsh -NoProfile -File $tool -Root $root -ExpectedHooks | Out-String)
    function Get-Block { $blockText | ConvertFrom-Json -AsHashtable }
    $limit = [int](Get-Block).PreToolUse[1].hooks[0].timeout      # the time limit the table asks for today; hand-written handlers below carry the same
    function Invoke-Check($Settings, $Local) {
        [IO.File]::WriteAllText((Join-Path $root 'settings.json'), ($Settings | ConvertTo-Json -Depth 12))
        $localFile = Join-Path $root 'settings.local.json'
        if ($null -ne $Local) { [IO.File]::WriteAllText($localFile, ($Local | ConvertTo-Json -Depth 12)) } elseif (Test-Path -LiteralPath $localFile) { Remove-Item -LiteralPath $localFile -Force }
        $lines = @(& $pwsh -NoProfile -File $tool -Root $root 2>&1 | ForEach-Object { "$_" })
        [pscustomobject]@{ Code = $LASTEXITCODE; Fix = (@($lines | Where-Object { $_ -match '^FIX' }) -join "`n"); Text = ($lines -join "`n") }
    }
    function Get-GuardHandler([string]$Filter) {
        $handler = [ordered]@{ type = 'command' }
        if ($Filter) { $handler['if'] = $Filter }
        $handler.command = 'pwsh.exe'; $handler.args = @('-NoProfile', '-NonInteractive', '-File', "$forward/hooks/guard.ps1"); $handler.timeout = 30; $handler.onFailure = 'block'
        $handler
    }
    # For the cases "forms that look right and do not start the guard" further down: they run the check with a made-up
    # home folder (the variable, and the environment names a shell would expand), so that home spellings such as $HOME
    # point into the made-up setup and never at the real one. A made-up bash.exe stands for an installed Git Bash (the
    # documentation: the file CLAUDE_CODE_GIT_BASH_PATH names only has to exist and be called bash.exe). No case counts
    # guards or lists their names: both come from the block the tool prints, so they hold for any number of table rows.
    $fakeHome = Split-Path -Parent $root
    $pwshForward = $pwsh -replace '\\', '/'
    $runner = Join-Path $work 'runner.ps1'
    Set-Content -LiteralPath $runner -Value @'
param([string]$FakeHome, [string]$Tool, [string]$Root, [string]$Cwd)
Set-Variable -Name HOME -Value $FakeHome -Force
if ($Cwd) { Set-Location -LiteralPath $Cwd; [Environment]::CurrentDirectory = $Cwd }
& $Tool -Root $Root
exit $LASTEXITCODE
'@
    $gitBash = Join-Path $work 'git\bin\bash.exe'
    New-Item -ItemType Directory -Path (Split-Path -Parent $gitBash) -Force | Out-Null
    Set-Content -LiteralPath $gitBash -Value 'made-up'
    $savedGitBash = $env:CLAUDE_CODE_GIT_BASH_PATH
    $env:CLAUDE_CODE_GIT_BASH_PATH = $gitBash
    $pwshFolder = Split-Path -Parent $pwsh
    $homeEnv = @{ HOME = $fakeHome; USERPROFILE = $fakeHome; HOMEDRIVE = $fakeHome.Substring(0, 2); HOMEPATH = $fakeHome.Substring(2); PATH = $pwshFolder + [IO.Path]::PathSeparator + $env:PATH }
    $noGitBash = @{ CLAUDE_CODE_GIT_BASH_PATH = $null; PATH = $pwshFolder + [IO.Path]::PathSeparator + (Join-Path $env:SystemRoot 'System32') }
    function Get-GuardName($Block) { @(foreach ($name in $Block.Keys) { foreach ($group in $Block[$name]) { foreach ($handler in $group.hooks) { Split-Path -Leaf $handler.args[-1] } } }) | Sort-Object -Unique }
    function Get-SwitchedOn([string]$Text) { if ($Text -match 'guards switched on: ([^;]*);') { @($Matches[1] -split ',\s*' | Sort-Object) } else { @() } }
    function Invoke-HomeCheck($Settings, $Local, [hashtable]$With, [string]$Cwd, [string]$CheckTool) {
        [IO.File]::WriteAllText((Join-Path $root 'settings.json'), $(if ($Settings -is [string]) { $Settings } else { $Settings | ConvertTo-Json -Depth 12 }))
        $localFile = Join-Path $root 'settings.local.json'
        if ($null -ne $Local) { [IO.File]::WriteAllText($localFile, ($Local | ConvertTo-Json -Depth 12)) } elseif (Test-Path -LiteralPath $localFile) { Remove-Item -LiteralPath $localFile -Force }
        $names = @{} + $homeEnv
        if ($With) { foreach ($name in $With.Keys) { $names[$name] = $With[$name] } }
        $before = @{}
        foreach ($name in $names.Keys) { $before[$name] = [Environment]::GetEnvironmentVariable($name); [Environment]::SetEnvironmentVariable($name, $names[$name]) }
        try {
            $watch = [Diagnostics.Stopwatch]::StartNew()
            $lines = @(& $pwsh -NoProfile -File $runner -FakeHome $fakeHome -Tool $(if ($CheckTool) { $CheckTool } else { $tool }) -Root $root -Cwd $Cwd 2>&1 | ForEach-Object { "$_" })
            $code = $LASTEXITCODE; $seconds = $watch.Elapsed.TotalSeconds
        } finally { foreach ($name in $before.Keys) { [Environment]::SetEnvironmentVariable($name, $before[$name]) } }
        [pscustomobject]@{ Code = $code; Fix = (@($lines | Where-Object { $_ -match '^FIX' }) -join "`n"); Text = ($lines -join "`n"); Seconds = $seconds }
    }
    # One handler for the roster guard (the second PreToolUse group of the printed block), in the args form (no shell)
    # or as one line (a shell reads it).
    $rosterName = Split-Path -Leaf (Get-Block).PreToolUse[1].hooks[0].args[-1]
    $rosterPath = "$forward/hooks/$rosterName"
    $rosterBack = Join-Path $root "hooks\$rosterName"
    $rosterHome = ".claude/hooks/$rosterName"
    $rosterPlace = 'hooks\.PreToolUse\[1\]\.hooks\[0\]'
    function Get-ArgsForm([string[]]$Arguments, [string]$Program = 'pwsh.exe') { [ordered]@{ type = 'command'; command = $Program; args = $Arguments; timeout = $limit; onFailure = 'block' } }
    function Get-LineForm([string]$Line, [string]$Shell) {
        $handler = [ordered]@{ type = 'command'; command = $Line; timeout = $limit; onFailure = 'block' }
        if ($Shell) { $handler['shell'] = $Shell }
        $handler
    }
    function Invoke-RosterCheck($Handler, [hashtable]$With, [string]$Cwd) {
        $b = Get-Block; $b.PreToolUse[1].hooks = @($Handler)
        Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -With $With -Cwd $Cwd
    }
    # Refused = the check fails, names the handler and the guard, says why, and does not count the guard as switched on.
    function Test-Refused([string]$What, $Handler, [string]$Because, [hashtable]$With, [string]$Cwd) {
        $r = Invoke-RosterCheck -Handler $Handler -With $With -Cwd $Cwd
        $named = $r.Fix -match $rosterPlace -and $r.Fix -match [regex]::Escape($rosterName) -and $r.Fix -match $Because
        Check "refused: $What" ($r.Code -eq 1 -and $named -and (Get-SwitchedOn $r.Text) -notcontains $rosterName)
    }
    function Test-Accepted([string]$What, $Handler, [hashtable]$With) {
        $r = Invoke-RosterCheck -Handler $Handler -With $With
        Check "accepted: $What ($($r.Fix))" ($r.Code -eq 0 -and ((Get-SwitchedOn $r.Text) -join ',') -eq ((Get-GuardName (Get-Block)) -join ','))
    }
    # The matcher of the first PreToolUse group of the printed block, replaced by another spelling.
    function Test-MatcherForm([string]$What, $Matcher, [bool]$Accept) {
        $b = Get-Block; $first = $b.PreToolUse[0]; $want = [regex]::Escape($first.matcher); $name = [regex]::Escape((Split-Path -Leaf $first.hooks[0].args[-1]))
        $first.matcher = $Matcher
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null
        if ($Accept) { Check "matcher accepted: $What ($($r.Fix))" ($r.Code -eq 0) }
        else { Check "matcher refused: $What" ($r.Code -eq 1 -and $r.Fix -match 'the matcher of hooks\.PreToolUse\[0\]' -and $r.Fix -match "write ""$want""" -and $r.Fix -match "$name is not registered for") }
    }

    # the block the tool itself prints
    $block = Get-Block
    Check 'the printed block holds a list under every "hooks", also for a single handler' ($blockText -notmatch '"hooks":\s*\{' -and $block.PreToolUse[1].hooks -is [array] -and $block.SessionStart[0].hooks -is [array] -and $block.PreToolUse[0].hooks -is [array])
    # one handler for each guard and no "if" anywhere: an "if" is best-effort, and a command Claude Code cannot split
    # into subcommands starts every filtered handler of its tool at once (the two guards had 66, none answering in time on a busy PC)
    $allHandlers = @($block.Values | ForEach-Object { $_ } | ForEach-Object { $_.hooks } | ForEach-Object { $_ })
    $shellStarts = @($block.PreToolUse | Where-Object { $_.matcher -match 'Bash' } | ForEach-Object { $_.hooks } | ForEach-Object { $_ })
    Check 'the printed block starts each guard through one handler, without an "if", and at most two for a shell command' ($allHandlers.Count -eq 4 -and @($allHandlers | Where-Object { $_.ContainsKey('if') }).Count -eq 0 -and $shellStarts.Count -eq 2)
    $r = Invoke-Check ([ordered]@{ hooks = (Get-Block) }) $null
    Check "the printed block is accepted and switches all four guards on ($($r.Fix))" ($r.Code -eq 0 -and $r.Text -match 'guards switched on: guard\.ps1, agent-guard\.ps1, session-check\.ps1, delete-guard\.ps1')
    $b = Get-Block; $b.PreToolUse[1].hooks[0].command = $pwshForward; $b.SessionStart[0].matcher = ''
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a full path to pwsh and an empty matcher (every start) are accepted' ($r.Code -eq 0)
    $b = Get-Block; $b.PreToolUse[1].hooks = @([ordered]@{ type = 'command'; command = "`"$pwshForward`" -NoProfile -ExecutionPolicy RemoteSigned -File `"$forward/hooks/agent-guard.ps1`""; timeout = $limit; onFailure = 'block' })
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check "a plain call written as one line is accepted ($($r.Fix))" ($r.Code -eq 0)

    # the tiering line and an agent's own file must agree on effort, every level the line names (xhigh too)
    $tierLine = "$(Get-Content -LiteralPath (Join-Path $root 'rules\lead-team.md') | Where-Object { $_ -match '^\s*- \*\*Defaults:\*\*' } | Select-Object -First 1)"
    $xhighAgent = if (($tierLine -split 'Effort is')[1] -match '`xhigh` for `([a-z\-]+)`') { $Matches[1] } else { '' }
    Check 'the tiering line names an agent that runs at xhigh' ([bool]$xhighAgent)
    foreach ($case in @(@{ Agent = $xhighAgent; Wrong = 'high'; Says = 'xhigh' }, @{ Agent = 'docs-writer'; Wrong = 'xhigh'; Says = 'medium' }, @{ Agent = 'code-reviewer'; Wrong = 'medium'; Says = 'high' })) {
        if (-not $case.Agent) { continue }
        $agentFile = Join-Path $root "agents\$($case.Agent).md"; $agentText = [IO.File]::ReadAllText($agentFile)
        [IO.File]::WriteAllText($agentFile, ($agentText -replace '(?m)^effort:.*$', "effort: $($case.Wrong)"))
        $r = Invoke-Check ([ordered]@{ hooks = (Get-Block) }) $null
        Check "an agent file at effort $($case.Wrong) where the tiering line says $($case.Says) is reported" ($r.Code -eq 1 -and $r.Fix -match "gives $($case.Agent) effort $($case.Says), its frontmatter says $($case.Wrong)")
        [IO.File]::WriteAllText($agentFile, $agentText)
    }
    $r = Invoke-Check ([ordered]@{ hooks = (Get-Block) }) $null
    Check "with the agent files put back the check passes again ($($r.Fix))" ($r.Code -eq 0)

    # registrations that look right and do not run
    $b = Get-Block; $b.PreToolUse[1].hooks = $b.PreToolUse[1].hooks[0]
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a single handler written without its list is reported' ($r.Code -eq 1 -and $r.Fix -match 'must hold a list')
    $b = Get-Block; $b.PreToolUse[0].matcher = 'Bash'; $b.PreToolUse += [ordered]@{ matcher = 'PowerShell'; hooks = @((Get-GuardHandler 'PowerShell(*adb*)')) }
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a PowerShell handler that carries a filter does not count for PowerShell: the guard must see every command' ($r.Code -eq 1 -and $r.Fix -match 'guard\.ps1 is narrowed by a filter')
    $b = Get-Block; $b.PreToolUse[0] = [ordered]@{ matcher = 'Bash'; hooks = @((Get-GuardHandler '')) }; $b.PreToolUse += [ordered]@{ matcher = 'PowerShell'; hooks = @((Get-GuardHandler 'PowerShell(zzz-never)')) }
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a handler without a filter covers only the tool its matcher lets through' ($r.Code -eq 1 -and $r.Fix -match 'guard\.ps1 is narrowed by a filter')
    $b = Get-Block; $b.PreToolUse[0].hooks = @($b.PreToolUse[0].hooks[0], (Get-GuardHandler 'Bash(*adb*)'), (Get-GuardHandler 'PowerShell(*adb*)'))
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'old filtered handlers left next to the new one are reported: they would all start again for a long command' ($r.Code -eq 1 -and $r.Fix -match '(?<!agent-|delete-)guard\.ps1 is also started by 2 handler\(s\) that carry an "if"' -and $r.Fix -match 'hooks\.PreToolUse\[0\]\.hooks\[1\] and 1 more' -and $r.Text -notmatch 'guards switched on: guard\.ps1')
    $b = Get-Block; $b.PreToolUse[0].matcher = 'Bash'
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'the device guard registered for Bash alone is reported for PowerShell' ($r.Code -eq 1 -and $r.Fix -match 'guard\.ps1 is not registered for PowerShell')
    $b = Get-Block; $b.PreToolUse[1].hooks = @([ordered]@{ type = 'command'; command = "pwsh.exe -NoProfile -Command exit 0 # -File $forward/hooks/agent-guard.ps1"; timeout = 30 })
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a line that runs something else and only mentions the guard is not a registration' ($r.Code -eq 1 -and $r.Fix -match 'agent-guard\.ps1 exists but no PreToolUse hook runs it')
    $b = Get-Block; $b.PreToolUse[1].hooks = @([ordered]@{ type = 'command'; command = 'pwsh.exe'; args = @('-NoProfile', '-Command', 'exit 0', '-File', "$forward/hooks/agent-guard.ps1"); timeout = 30 })
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check '-Command in front of -File is not a registration' ($r.Code -eq 1 -and $r.Fix -match 'agent-guard\.ps1 exists but no PreToolUse hook runs it')
    $b = Get-Block; $b.PreToolUse[1].hooks = @([ordered]@{ type = 'command'; command = "pwsh.exe -NoProfile -File `"$forward/hooks/agent-guard.ps1`" || true"; timeout = 30 })
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'text after the script (|| true) is not a registration' ($r.Code -eq 1 -and $r.Fix -match 'agent-guard\.ps1 exists but no PreToolUse hook runs it')
    $b = Get-Block; foreach ($group in $b.PreToolUse) { foreach ($handler in $group.hooks) { $handler.timeout = 1 } }; $b.SessionStart[0].hooks[0].Remove('timeout')
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a time limit that is missing or too short is reported for each guard' ($r.Code -eq 1 -and @([regex]::Matches($r.Fix, 'needs a "timeout"')).Count -eq ($b.PreToolUse.Count + 1))
    $b = Get-Block; $b.PreToolUse[1].hooks[0].Remove('onFailure')
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a guard without "onFailure": "block" is reported: unable to start or cut off, it would let the call through' ($r.Code -eq 1 -and $r.Fix -match 'agent-guard\.ps1 needs "onFailure": "block"')
    $r = Invoke-Check ([ordered]@{ hooks = (Get-Block) }) ([ordered]@{ disableAllHooks = $true })
    Check 'disableAllHooks in settings.local.json is seen' ($r.Code -eq 1 -and $r.Fix -match 'settings\.local\.json: disableAllHooks')
    $r = Invoke-Check ([ordered]@{ disableAllHooks = $true; hooks = (Get-Block) }) $null
    Check 'disableAllHooks in settings.json is seen' ($r.Code -eq 1 -and $r.Fix -match 'settings\.json: disableAllHooks')
    $b = Get-Block; $b.PreToolUse[0].matcher = 'bash|powershell'; $b.PreToolUse[1].matcher = 'agent'
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a matcher in the wrong case is reported' ($r.Code -eq 1 -and $r.Fix -match 'guard\.ps1 is not registered for Bash and PowerShell' -and $r.Fix -match 'agent-guard\.ps1 is not registered for Agent')
    $r = Invoke-Check ([ordered]@{ hooks = ($blockText.Replace("$forward/hooks/", (($elsewhere -replace '\\', '/') + '/')) | ConvertFrom-Json -AsHashtable) }) $null
    Check 'a block that points at another folder registers nothing here' ($r.Code -eq 1 -and @([regex]::Matches($r.Fix, 'exists but no \w+ hook runs it')).Count -eq @((Get-Block).Values | ForEach-Object { $_ }).Count)
    $b = Get-Block; foreach ($handler in $b.PreToolUse[1].hooks) { $handler['async'] = $true }
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a guard marked async is reported' ($r.Code -eq 1 -and $r.Fix -match 'agent-guard\.ps1 is marked async')
    $b = Get-Block; $b.PreToolUse[0].hooks[0]['if'] = 'PowerShell(*adb*)'
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a filter on the device guard is reported: it must see every command' ($r.Code -eq 1 -and $r.Fix -match '(?<!agent-|delete-)guard\.ps1 is narrowed by a filter')
    $b = Get-Block; $deleteAt = @($b.PreToolUse | ForEach-Object { Split-Path -Leaf $_.hooks[0].args[-1] }).IndexOf('delete-guard.ps1'); $b.PreToolUse[$deleteAt].hooks[0]['if'] = 'Bash(*rm*)'
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a filter on the delete guard is reported: it must see every command' ($deleteAt -ge 0 -and $r.Code -eq 1 -and $r.Fix -match 'delete-guard\.ps1 is narrowed by a filter')
    $b = Get-Block; $b.PreToolUse[1].hooks[0]['if'] = 'Agent(zzz)'
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a filter on the roster guard is reported' ($r.Code -eq 1 -and $r.Fix -match 'agent-guard\.ps1 is narrowed by a filter')
    $b = Get-Block; $b.SessionStart[0].matcher = 'startup|resume'
    $r = Invoke-Check ([ordered]@{ hooks = $b }) $null
    Check 'a session check that is not started for forked sessions is reported' ($r.Code -eq 1 -and $r.Fix -match 'session-check\.ps1 is not registered for fork')

    # M9 (a): a home spelling in the args form, where no shell expands it
    Test-Refused 'M9a $HOME as the script path in the args form' (Get-ArgsForm @('-NoProfile', '-NonInteractive', '-File', "`$HOME/$rosterHome")) -Because 'nothing expands'
    Test-Refused 'M9a %USERPROFILE% as the script path in the args form' (Get-ArgsForm @('-NoProfile', '-File', "%USERPROFILE%\.claude\hooks\$rosterName")) -Because 'nothing expands'
    Test-Refused 'M9a ~ as the script path in the args form' (Get-ArgsForm @('-NoProfile', '-File', "~/$rosterHome")) -Because 'nothing expands'
    # M9 (b): one line with unquoted backslashes, which Git Bash removes
    Test-Refused 'M9b one line with an unquoted backslash path' (Get-LineForm "pwsh.exe -NoProfile -File $rosterBack") -Because 'unquoted backslash'
    # M9 (c): a PowerShell spelling in a line Git Bash reads
    Test-Refused 'M9c $env:USERPROFILE in a line for bash' (Get-LineForm "pwsh.exe -NoProfile -File `$env:USERPROFILE/$rosterHome" 'bash') -Because 'no variable counts'
    # M9 (d): asyncRewake runs the guard in the background
    $handler = Get-ArgsForm @('-NoProfile', '-NonInteractive', '-File', $rosterPath); $handler['asyncRewake'] = $true
    $r = Invoke-RosterCheck -Handler $handler
    Check 'refused: M9d a guard marked asyncRewake' ($r.Code -eq 1 -and $r.Fix -match ([regex]::Escape($rosterName) + ' is marked async') -and $r.Fix -match 'asyncRewake' -and (Get-SwitchedOn $r.Text) -notcontains $rosterName)
    # M9 (e): a relative script path, with the check started inside the setup folder
    Test-Refused 'M9e a relative script path' (Get-ArgsForm @('-NoProfile', '-File', "hooks/$rosterName")) -Because 'not a full path' -Cwd $root
    # M9 (f): a matcher only .NET understands
    Test-MatcherForm 'M9f (?i)bash|powershell' '(?i)bash|powershell' -Accept $false

    # siblings of M9: home spellings, one shell at a time
    Test-Refused '%USERPROFILE% in a line for bash' (Get-LineForm "pwsh.exe -NoProfile -File `"%USERPROFILE%/$rosterHome`"" 'bash') -Because 'nothing expands'
    Test-Refused '%USERPROFILE% in a line for PowerShell' (Get-LineForm "pwsh.exe -NoProfile -File %USERPROFILE%\.claude\hooks\$rosterName" 'powershell') -Because 'nothing expands'
    Test-Refused '$HOME inside single quotes in a line for bash' (Get-LineForm "pwsh.exe -NoProfile -File '`$HOME/$rosterHome'" 'bash') -Because 'nothing expands'
    Test-Refused '~ inside double quotes in a line for bash' (Get-LineForm "pwsh.exe -NoProfile -File `"~/$rosterHome`"" 'bash') -Because 'nothing expands'
    Test-Refused '~ in a line for PowerShell (Windows PowerShell leaves it as written)' (Get-LineForm "pwsh.exe -NoProfile -File ~/$rosterHome" 'powershell') -Because 'no home spelling counts'
    Test-Refused 'a ${CLAUDE_PROJECT_DIR} placeholder in the script path' (Get-ArgsForm @('-NoProfile', '-File', ('${CLAUDE_PROJECT_DIR}/hooks/' + $rosterName))) -Because 'nothing expands'
    Test-Refused '$HOME in a line for bash (what Git Bash puts there cannot be proven)' (Get-LineForm "pwsh.exe -NoProfile -File `$HOME/$rosterHome" 'bash') -Because 'no variable counts'
    Test-Refused '"$HOME/..." in a line for bash' (Get-LineForm "pwsh.exe -NoProfile -File `"`$HOME/$rosterHome`"" 'bash') -Because 'no variable counts'
    Test-Refused '"${HOME}"/... in a line without "shell"' (Get-LineForm "pwsh.exe -NoProfile -File `"`${HOME}`"/$rosterHome") -Because 'no variable counts'
    Test-Refused '~/ at the start of a word in a line for bash' (Get-LineForm "pwsh.exe -NoProfile -File ~/$rosterHome" 'bash') -Because 'no home spelling counts'
    $b = Get-Block; $b.PreToolUse[1].hooks = @((Get-LineForm "pwsh.exe -NoProfile -File `"`$HOME/$rosterHome`"" 'bash'))
    $r = Invoke-HomeCheck -Settings ([ordered]@{ env = [ordered]@{ MSYS_NO_PATHCONV = '1' }; hooks = $b }) -Local $null
    Check 'refused: "$HOME/..." in a line for bash while the settings switch the path conversion of Git Bash off' ($r.Code -eq 1 -and $r.Fix -match $rosterPlace -and $r.Fix -match 'no variable counts' -and $r.Fix -match [regex]::Escape("write ""$rosterPath"""))
    Test-Accepted 'a backslash path inside double quotes in a line for bash' (Get-LineForm "pwsh.exe -NoProfile -File `"$rosterBack`"" 'bash')
    Test-Refused '$env:USERPROFILE in a line for PowerShell' (Get-LineForm "pwsh.exe -NoProfile -File `$env:USERPROFILE/$rosterHome" 'powershell') -Because 'no variable counts'
    Test-Refused '$HOME inside double quotes in a line for PowerShell' (Get-LineForm "pwsh.exe -NoProfile -File `"`$HOME/$rosterHome`"" 'powershell') -Because 'no variable counts'
    Test-Accepted 'an unquoted backslash path in a line for PowerShell' (Get-LineForm "pwsh.exe -NoProfile -File $rosterBack" 'powershell')
    $handler = Get-LineForm "pwsh -NoProfile -File '$rosterPath'" 'powershell'; $handler.timeout = 30
    Test-Accepted 'one line in single quotes for PowerShell, time limit 30' $handler
    Test-Accepted 'a quoted program after & in a line for PowerShell' (Get-LineForm "& `"$pwshForward`" -NoProfile -File `"$rosterPath`"" 'powershell')

    # siblings of M9: which shell reads a line
    Test-Refused 'a quoted program without & in a line for PowerShell (PowerShell prints it instead of running it)' (Get-LineForm "`"$pwshForward`" -NoProfile -File `"$rosterPath`"" 'powershell') -Because 'prints instead of running'
    Test-Refused 'a line only Git Bash can run, without "shell", when Git Bash is not found' (Get-LineForm "`"$pwshForward`" -NoProfile -File `"$rosterPath`"") -Because 'Git Bash' -With $noGitBash
    Test-Refused 'a line for bash when Git Bash is not found' (Get-LineForm "pwsh.exe -NoProfile -File `"$rosterPath`"" 'bash') -Because 'Git Bash' -With $noGitBash
    Test-Accepted 'a line both shells run the same way, without "shell", when Git Bash is not found' (Get-LineForm "pwsh.exe -NoProfile -File `"$rosterPath`"") -With $noGitBash
    Test-Refused 'a "shell" the documentation does not name' (Get-LineForm "pwsh.exe -NoProfile -File `"$rosterPath`"" 'cmd') -Because '"shell"'
    Test-Refused 'a line break in a line' (Get-LineForm "pwsh.exe -NoProfile`n-File `"$rosterPath`"" 'powershell') -Because 'line break'
    $handler = Get-ArgsForm @('-NoProfile', '-File', $rosterPath); $handler['args'] = $null
    $r = Invoke-RosterCheck -Handler $handler
    Check 'refused: an "args" that is null (the handler then names no script at all)' ($r.Code -eq 1 -and $r.Fix -match ([regex]::Escape($rosterName) + ' exists but no PreToolUse hook runs it') -and (Get-SwitchedOn $r.Text) -notcontains $rosterName)
    $handler = Get-ArgsForm @('-NoProfile', '-File', $rosterPath); $handler['args'] = @('-NoProfile', 7, '-File', $rosterPath)
    Test-Refused 'an "args" that holds something that is not a text' $handler -Because '"args"'

    # siblings of M9: the program and what stands before the script
    Test-Refused 'Windows PowerShell without -ExecutionPolicy (it may refuse every script)' (Get-ArgsForm @('-NoProfile', '-File', $rosterPath) 'powershell.exe') -Because 'ExecutionPolicy'
    Test-Accepted 'Windows PowerShell with -ExecutionPolicy Bypass' (Get-ArgsForm @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $rosterPath) 'powershell.exe')
    Test-Refused '-ExecutionPolicy Restricted' (Get-ArgsForm @('-NoProfile', '-ExecutionPolicy', 'Restricted', '-File', $rosterPath)) -Because 'ExecutionPolicy'
    Test-Refused '-ExecutionPolicy AllSigned' (Get-ArgsForm @('-NoProfile', '-ep', 'AllSigned', '-File', $rosterPath)) -Because 'ExecutionPolicy'
    Test-Refused 'a full path to a pwsh that does not exist' (Get-ArgsForm @('-NoProfile', '-File', $rosterPath) (($work -replace '\\', '/') + '/none/pwsh.exe')) -Because 'does not exist'
    Test-Refused 'a relative path to pwsh' (Get-ArgsForm @('-NoProfile', '-File', $rosterPath) 'bin/pwsh.exe') -Because 'full path'
    Test-Refused '-Command that calls the script instead of -File' (Get-ArgsForm @('-NoProfile', '-Command', "& '$rosterPath'")) -Because '-File'
    Test-Refused 'an argument after the script' (Get-ArgsForm @('-NoProfile', '-File', $rosterPath, '-Skip')) -Because '-File'
    Test-Refused '-NoExit in front of -File' (Get-ArgsForm @('-NoProfile', '-NoExit', '-File', $rosterPath)) -Because '-File'
    Test-Refused 'another program in front of pwsh' (Get-ArgsForm @('pwsh', '-File', $rosterPath) 'wsl') -Because 'neither pwsh nor powershell'
    Test-Accepted 'short switches and a backslash path in the args form' (Get-ArgsForm @('-nop', '-noni', '-ep', 'Bypass', '-file', $rosterBack))
    Test-Accepted 'a full path to pwsh in the args form' (Get-ArgsForm @('-NoProfile', '-File', $rosterPath) $pwshForward)
    if ($IsWindows) { Test-Accepted 'another upper/lower case of the names (Windows finds the same files)' (Get-ArgsForm @('-NoProfile', '-File', "$forward/hooks/$($rosterName.ToUpperInvariant())") 'PWSH.EXE') }

    # siblings of M9: other spellings of the same file
    $roundabout = (& $pwsh -NoProfile -File $tool -Root (Join-Path $root '..\.claude') -ExpectedHooks | Out-String)
    Check 'the printed block names the same full paths when the folder is given in a roundabout way' ($roundabout -eq $blockText -and $blockText -notmatch '\.\.')
    Test-Refused 'a network spelling of the path (//localhost/C$/...)' (Get-ArgsForm @('-NoProfile', '-File', (($forward -replace '^([A-Za-z]):', '//localhost/$1$$') + "/hooks/$rosterName"))) -Because 'not a full path'
    Test-Refused 'a path that goes round (hooks/../hooks)' (Get-ArgsForm @('-NoProfile', '-File', "$forward/hooks/../hooks/$rosterName")) -Because 'another spelling'
    Test-Refused 'a path with a dot behind the file name' (Get-ArgsForm @('-NoProfile', '-File', "$rosterPath.")) -Because 'another spelling'

    # siblings of M9: a handler another field switches off or changes
    $handler = Get-ArgsForm @('-NoProfile', '-File', $rosterPath); $handler['type'] = 'Command'
    Test-Refused 'a type in the wrong case' $handler -Because '"type"'
    $handler = Get-ArgsForm @('-NoProfile', '-File', $rosterPath); $handler['type'] = 'prompt'
    Test-Refused 'a type that is not command' $handler -Because '"type"'
    $handler = Get-ArgsForm @('-NoProfile', '-File', $rosterPath); $handler['once'] = $true
    $r = Invoke-RosterCheck -Handler $handler
    Check 'refused: once on a guard, without the claim that it does nothing' ($r.Code -eq 1 -and $r.Fix -match $rosterPlace -and $r.Fix -match [regex]::Escape($rosterName) -and $r.Fix -match '"once"' -and $r.Fix -notmatch 'does nothing' -and @($r.Fix -split "`n").Count -eq 1 -and (Get-SwitchedOn $r.Text) -notcontains $rosterName)
    $handler = Get-ArgsForm @('-NoProfile', '-File', $rosterPath); $handler['if'] = ''
    $r = Invoke-RosterCheck -Handler $handler
    Check 'refused: an empty "if" on the roster guard' ($r.Code -eq 1 -and $r.Fix -match ([regex]::Escape($rosterName) + ' is narrowed by a filter'))
    $b = Get-Block; $startName = Split-Path -Leaf $b.SessionStart[0].hooks[0].args[-1]; $b.SessionStart[0].hooks[0]['if'] = 'Bash(*)'
    $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null
    Check 'refused: an "if" on the session check (on that event a handler with "if" never runs)' ($r.Code -eq 1 -and $r.Fix -match ([regex]::Escape($startName) + ' is narrowed by a filter'))
    $b = Get-Block; $onlyLocal = [ordered]@{ PreToolUse = @($b.PreToolUse[1]) }; $b.PreToolUse = @($b.PreToolUse | Where-Object { $_ -ne $b.PreToolUse[1] })
    $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local ([ordered]@{ hooks = $onlyLocal })
    Check 'refused: a guard that is registered only in settings.local.json' ($r.Code -eq 1 -and $r.Fix -match ([regex]::Escape($rosterName) + ' exists but no PreToolUse hook runs it'))

    # siblings of M9: matchers
    $firstMatcher = (Get-Block).PreToolUse[0].matcher
    Test-MatcherForm 'the names joined by commas (a list with commas depends on the version)' ($firstMatcher -replace '\|', ',') -Accept $false
    Test-MatcherForm 'an empty name at the end' "$firstMatcher|" -Accept $false
    Test-MatcherForm 'a pattern beyond the simple ones ([Bb]ash)' ('[Bb]ash|' + $firstMatcher) -Accept $false
    Test-MatcherForm '(?i:...) around the names' "(?i:$firstMatcher)" -Accept $false
    Test-MatcherForm 'a number' 7 -Accept $false
    Test-MatcherForm 'more names than needed' "$firstMatcher|Read" -Accept $true
    Test-MatcherForm 'an anchored pattern ^(...)$' "^($firstMatcher)`$" -Accept $true
    Test-MatcherForm 'a pattern that is searched anywhere in the name (.*)' "$firstMatcher|Zzz.*" -Accept $true
    $b = Get-Block; $b.PreToolUse[1].matcher = '*'; $b.SessionStart[0].Remove('matcher')
    $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null
    Check "matcher accepted: * and a group without a matcher ($($r.Fix))" ($r.Code -eq 0)

    # no FIX line repeats what a handler holds: a made-up secret in a refused line stays out of the output
    $r = Invoke-RosterCheck -Handler (Get-LineForm "TOKEN=zzSECRETzz pwsh.exe -NoProfile -File C:\x\hooks\$rosterName")
    Check 'a refused line is named by its place, never repeated' ($r.Code -eq 1 -and $r.Fix -match $rosterPlace -and $r.Text -notmatch 'zzSECRETzz')

    # a made-up extra row with several filters, put into a copy of the tool: the check holds for any number of rows
    $toolText = [IO.File]::ReadAllText($tool)
    $tableEnd = [regex]::Match($toolText, '(?ms)^\$hookTable = @\(\r?\n.*?^(?=\)\r?$)')
    $moreTool = Join-Path $root 'tools\rules-check-more.ps1'
    $moreRow = "    @{ File = 'made-up-guard.ps1'; Event = 'PreToolUse'; Matcher = 'Bash|PowerShell'; Covers = @('Bash', 'PowerShell'); Timeout = 10; Filters = @('Bash(*zzz*)', 'PowerShell(*zzz*)', 'PowerShell(*yyy*)') }`n" +
        "    @{ File = 'made-up-dual.ps1'; Event = 'SessionStart'; Timeout = 10 }`n    @{ File = 'made-up-dual.ps1'; Event = 'Stop'; Timeout = 10 }`n"
    Check 'the table of the tool was found, to add a made-up row' $tableEnd.Success
    if ($tableEnd.Success) {
        [IO.File]::WriteAllText($moreTool, $toolText.Insert($tableEnd.Index + $tableEnd.Length, $moreRow))
        Set-Content -LiteralPath (Join-Path $root 'hooks\made-up-guard.ps1') -Value 'exit 0'
        Set-Content -LiteralPath (Join-Path $root 'hooks\made-up-dual.ps1') -Value 'exit 0'
        $moreText = (& $pwsh -NoProfile -File $moreTool -Root $root -ExpectedHooks | Out-String)
        $more = $moreText | ConvertFrom-Json -AsHashtable
        $moreAt = @($more.PreToolUse | ForEach-Object { Split-Path -Leaf $_.hooks[0].args[-1] }).IndexOf('made-up-guard.ps1')
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $more }) -Local $null -CheckTool $moreTool
        Check "with a made-up extra row the printed block is accepted and every guard is on ($($r.Fix))" ($moreAt -ge 0 -and $r.Code -eq 0 -and ((Get-SwitchedOn $r.Text) -join ',') -eq ((Get-GuardName $more) -join ',') -and (Get-SwitchedOn $r.Text) -contains 'made-up-guard.ps1')
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.PreToolUse[$moreAt].hooks = @($b.PreToolUse[$moreAt].hooks | Where-Object { $_['if'] -cne 'PowerShell(*yyy*)' })
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'with a made-up extra row one missing filter of that row is reported, and only that row' ($r.Code -eq 1 -and $r.Fix -match 'made-up-guard\.ps1 is not started for 1 kind' -and @($r.Fix -split "`n").Count -eq 1)
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.PreToolUse[$moreAt].hooks[1]['if'] = ''
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'with a made-up extra row an empty "if" does not count as "sees every call"' ($r.Code -eq 1 -and $r.Fix -match 'made-up-guard\.ps1 is not started for \d+ kind' -and @($r.Fix -split "`n").Count -eq 1)
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.PreToolUse[$moreAt].hooks[0]['if'] = $b.PreToolUse[$moreAt].hooks[0]['if'] -replace '\(', ([string][char]0x200B + '(')
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'with a made-up extra row a filter that differs by one invisible character does not count as that filter' ($r.Code -eq 1 -and $r.Fix -match 'made-up-guard\.ps1 is not started for 1 kind' -and @($r.Fix -split "`n").Count -eq 1)
        $b = $moreText | ConvertFrom-Json -AsHashtable; foreach ($handler in $b.PreToolUse[$moreAt].hooks) { $handler.args = @('-NoProfile', '-File', '$HOME/.claude/hooks/made-up-guard.ps1') }
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        $lines = @($r.Fix -split "`n")
        Check 'with a made-up extra row a refused form is reported once for its handlers, for that guard only' ($r.Code -eq 1 -and $lines.Count -eq 2 -and $lines[0] -match "hooks\.PreToolUse\[$moreAt\]\.hooks\[0\] \(and 2 more\) names hooks/made-up-guard\.ps1" -and $lines[0] -match 'nothing expands' -and $lines[1] -match 'made-up-guard\.ps1 exists but no PreToolUse hook runs it')
        $b.PreToolUse = @($b.PreToolUse | Where-Object { $_ -ne $b.PreToolUse[0] })
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'with a made-up extra row a refused form is never put down to another guard whose name ends the same way' ($r.Code -eq 1 -and @($r.Fix -split "`n").Count -eq 3 -and $r.Fix -notmatch 'names hooks/(?!made-up-guard\.ps1)')
        # one script in two rows, for two events that name no kind of call (review M4, M5)
        $dualAt = @($more.SessionStart | ForEach-Object { Split-Path -Leaf $_.hooks[0].args[-1] }).IndexOf('made-up-dual.ps1')
        $dualStop = @($more.Stop | ForEach-Object { Split-Path -Leaf $_.hooks[0].args[-1] }).IndexOf('made-up-dual.ps1')
        Check 'a row without a matcher is printed without the "matcher" key' ($dualAt -ge 0 -and $dualStop -ge 0 -and $moreText -notmatch '"matcher":\s*null' -and -not $more.Stop[$dualStop].ContainsKey('matcher') -and -not $more.SessionStart[$dualAt].ContainsKey('matcher'))
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $more }) -Local $null -CheckTool $moreTool
        Check "a script with two rows is named once when both rows hold ($($r.Fix))" ($r.Code -eq 0 -and @([regex]::Matches($r.Text, 'made-up-dual\.ps1')).Count -eq 1)
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.Stop = @($b.Stop | Where-Object { $_ -ne $b.Stop[$dualStop] })
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'a script with two rows is not switched on when only one of them is registered' ($r.Code -eq 1 -and $r.Fix -match 'made-up-dual\.ps1 exists but no Stop hook runs it' -and @($r.Fix -split "`n").Count -eq 1 -and (Get-SwitchedOn $r.Text) -notcontains 'made-up-dual.ps1')
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.Stop[$dualStop].hooks[0]['if'] = 'Bash(*)'
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'an "if" on a Stop handler is refused (on that event a handler with "if" never runs)' ($r.Code -eq 1 -and $r.Fix -match "the Stop hook for hooks/made-up-dual\.ps1" -and $r.Fix -match '"if"' -and (Get-SwitchedOn $r.Text) -notcontains 'made-up-dual.ps1')
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.SessionStart[$dualAt].hooks[0]['if'] = 'Bash(*)'
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'an "if" on a SessionStart handler of a row that names no kind of start is refused' ($r.Code -eq 1 -and $r.Fix -match "the SessionStart hook for hooks/made-up-dual\.ps1" -and $r.Fix -match '"if"')
        foreach ($odd in 'compact', 5, '*') {
            $b = $moreText | ConvertFrom-Json -AsHashtable; $b.SessionStart[$dualAt]['matcher'] = $odd
            $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
            Check "a matcher ($odd) on a row that names none is refused" ($r.Code -eq 1 -and $r.Fix -match "the SessionStart hook for hooks/made-up-dual\.ps1" -and $r.Fix -match '"matcher"' -and (Get-SwitchedOn $r.Text) -notcontains 'made-up-dual.ps1')
        }
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.SessionStart[$dualAt]['matcher'] = ''
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check "an empty matcher on a row that names none is accepted ($($r.Fix))" ($r.Code -eq 0)
        $b = $moreText | ConvertFrom-Json -AsHashtable; $b.SessionStart[$dualAt].hooks[0].Remove('timeout'); $b.Stop[$dualStop].hooks[0]['async'] = $true
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null -CheckTool $moreTool
        Check 'the time-limit and async lines name the event, so two rows of one script give two different lines' ($r.Code -eq 1 -and @($r.Fix -split "`n").Count -eq 2 -and $r.Fix -match 'the SessionStart hook for hooks/made-up-dual\.ps1 needs a "timeout"' -and $r.Fix -match 'the Stop hook for hooks/made-up-dual\.ps1 is marked async')
    }

    # review M1: text from the settings is compared exactly; an invisible character or a line end at the end is another text
    $zw = [string][char]0x200B; $shy = [string][char]0xAD; $bom = [string][char]0xFEFF
    function Test-NotOn([string]$What, $Hooks, [string[]]$Guard) {
        $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $Hooks }) -Local $null
        Check "exact text: $What" ($r.Code -eq 1 -and -not @($Guard | Where-Object { (Get-SwitchedOn $r.Text) -contains $_ }).Count)
    }
    foreach ($case in @(
            @{ What = 'a soft hyphen inside -File'; Args = @('-NoProfile', "-Fi${shy}le", $rosterPath) }
            @{ What = 'an invisible character behind -File'; Args = @('-NoProfile', "-File$zw", $rosterPath) }
            @{ What = 'a line end behind the policy word'; Args = @('-NoProfile', '-ExecutionPolicy', "Bypass`n", '-File', $rosterPath) }
            @{ What = 'a line end behind -NoProfile'; Args = @("-NoProfile`n", '-File', $rosterPath) }
            @{ What = 'an invisible character behind the script path'; Args = @('-NoProfile', '-File', "$rosterPath$zw") }
            @{ What = 'a line end behind the program name'; Args = @('-NoProfile', '-File', $rosterPath); Program = "pwsh.exe`n" }
            @{ What = 'a long s in the program name'; Args = @('-NoProfile', '-File', $rosterPath); Program = ('pw' + [char]0x17F + 'h.exe') }
            @{ What = 'a dotless i in -File'; Args = @('-NoProfile', ('-F' + [char]0x131 + 'le'), $rosterPath) }
        )) {
        $b = Get-Block; $b.PreToolUse[1].hooks = @((Get-ArgsForm $case.Args $(if ($case.Program) { $case.Program } else { 'pwsh.exe' })))
        Test-NotOn $case.What $b -Guard $rosterName
    }
    $b = Get-Block; $b.PreToolUse[1].hooks[0]['type'] = "command$zw"
    Test-NotOn 'an invisible character in "type"' $b -Guard $rosterName
    $b = Get-Block; $b.PreToolUse[1].hooks = @((Get-LineForm "pwsh.exe -NoProfile -File '$rosterPath'" "powershell$zw"))
    Test-NotOn 'an invisible character in "shell"' $b -Guard $rosterName
    foreach ($odd in $zw, "*$bom", $shy, "$((Get-Block).PreToolUse[1].matcher)`n") {
        $b = Get-Block; $b.PreToolUse[1].matcher = $odd
        Test-NotOn "a matcher that only looks empty, like * or like the name ($([int]$odd[0]), $($odd.Length) long)" $b -Guard $rosterName
    }
    $b = Get-Block; $startName = Split-Path -Leaf $b.SessionStart[0].hooks[0].args[-1]; $b.SessionStart[0].matcher = $shy
    Test-NotOn 'a session-start matcher that only looks empty' $b -Guard $startName
    $b = Get-Block; $moved = [ordered]@{}; foreach ($name in $b.Keys) { $moved[$(if ($name -ceq 'PreToolUse') { "Pre${zw}ToolUse" } else { $name })] = $b[$name] }
    Test-NotOn 'an invisible character in the name of the event' $moved -Guard (Get-GuardName ([ordered]@{ PreToolUse = $b.PreToolUse }))
    $b = Get-Block; $firstName = Split-Path -Leaf $b.PreToolUse[0].hooks[0].args[-1]; foreach ($handler in $b.PreToolUse[0].hooks) { $handler['if'] = "Bash$zw(*adb*)" }
    Test-NotOn 'a filter with an invisible character on a guard that must see every command' $b -Guard $firstName

    # review M3: no line of the output repeats a value from the settings
    $b = Get-Block
    $b.PreToolUse[1].hooks = @((Get-LineForm "C:/tools/x.exe --token zzSECRETzz -File C:/x/hooks/$rosterName"))
    $b.PreToolUse[0].hooks[0]['if'] = 'Bash(zzSECRETzz *)'
    $b.PreToolUse += [ordered]@{ matcher = 'zzSECRETzz' }
    $b['Stop'] = @([ordered]@{ hooks = @([ordered]@{ type = 'command'; command = 'curl -s https://user:zzSECRETzz@example.invalid/notify.sh' }, [ordered]@{ type = 'command'; command = 'pwsh.exe'; args = @('-File', 'C:/zzSECRETzz/none.ps1') }) })
    $b['zzSECRETzz'] = 'not a list'
    $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $b }) -Local $null
    Check 'a made-up secret in a command, an address, a path, a matcher, an "if" and an event name never reaches the output' ($r.Code -eq 1 -and $r.Text -notmatch 'zzSECRET' -and $r.Fix -match 'hooks\.Stop\[0\]\.hooks\[1\] points to' -and $r.Fix -match 'hooks\.PreToolUse\[\d+\] must hold a list')

    # review minor 1: nothing from the settings can keep the check busy; what is too long or too slow is refused
    function Test-Quick([string]$What, $Hooks, [string]$Because) {
        $took = 99.0; $r = $null
        for ($try = 0; $try -lt 3 -and $took -ge 2; $try++) { $r = Invoke-HomeCheck -Settings ([ordered]@{ hooks = $Hooks }) -Local $null; $took = [math]::Min($took, $r.Seconds) }      # the run of the check itself, best of up to three on a busy PC
        Check "in time: $What (under 2 s, refused)" ($took -lt 2 -and $r.Code -eq 1 -and $r.Fix -match $Because -and (Get-SwitchedOn $r.Text) -notcontains $rosterName)
    }
    $b = Get-Block; $b.PreToolUse[1].matcher = '((((((((.*)*)*)*)*)*)*)*)*z'
    Test-Quick 'a matcher with counts inside counts' $b -Because 'the matcher of hooks\.PreToolUse\[1\]'
    $b = Get-Block; $b.PreToolUse[1].matcher = 'A' * 5000
    Test-Quick 'a matcher of 5000 characters' $b -Because 'the matcher of hooks\.PreToolUse\[1\]'
    $b = Get-Block; $b.PreToolUse[1].hooks = @((Get-LineForm ('pwsh.exe -NoProfile -File ' + ('$HOME' * 40000) + "/$rosterHome") 'bash'))
    Test-Quick '200 000 characters of $HOME in a line for bash' $b -Because 'too long'
    $b = Get-Block; $b.PreToolUse[1].hooks = @((Get-LineForm ("pwsh.exe -NoProfile -File '" + ('C:/a' + ('/b' * 100000)) + "/$rosterName'") 'powershell'))
    Test-Quick 'a path of 200 000 characters in a line for PowerShell' $b -Because 'too long'
    $b = Get-Block; $b.PreToolUse[1].hooks = @((Get-ArgsForm @('-NoProfile', '-File', ('C:/a' + ('/b' * 100000) + "/$rosterName"))))
    Test-Quick 'a path of 200 000 characters in the args form' $b -Because 'too long'

    # review minor 3, 7 and 8: the root of the file, and keys with a capital letter
    $r = Invoke-HomeCheck -Settings ('[' + ([ordered]@{ hooks = (Get-Block) } | ConvertTo-Json -Depth 12) + ']') -Local $null
    Check 'a settings file whose root is a list is refused' ($r.Code -eq 1 -and $r.Fix -match 'settings\.json must hold one JSON object' -and $r.Text -notmatch 'guards switched on')
    $r = Invoke-HomeCheck -Settings ' ' -Local $null
    Check 'an empty settings file is named as that, not as a parse error' ($r.Code -eq 1 -and $r.Fix -match 'settings\.json must hold one JSON object' -and $r.Fix -notmatch 'parse')
    $r = Invoke-HomeCheck -Settings '{ "hooks": { "PreToolUse": [ { "hooks": [ {' -Local $null
    Check 'a settings file that is cut off is a parse error' ($r.Code -eq 1 -and $r.Fix -match 'settings\.json does not parse as JSON')
    foreach ($key in 'Type', 'Command', 'Args') {
        $handler = [ordered]@{}; foreach ($name in 'type', 'command', 'args', 'timeout', 'onFailure') { $handler[$(if ($name -eq $key) { $key } else { $name })] = (Get-ArgsForm @('-NoProfile', '-File', $rosterPath))[$name] }
        Test-Refused "the key ""$key"" with a capital letter" $handler -Because 'upper/lower case'
    }

    # a guard that cannot start at all
    Set-Content -LiteralPath (Join-Path $root 'hooks\agent-guard.ps1') -Value 'if ($true) { "never closed"'
    $r = Invoke-Check ([ordered]@{ hooks = (Get-Block) }) $null
    Check 'a guard with a syntax error is reported' ($r.Code -eq 1 -and $r.Fix -match 'hooks/agent-guard\.ps1 does not parse')
    $script:finished = $true      # reached only when no line above stopped the run
} finally { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
$env:CLAUDE_CODE_GIT_BASH_PATH = $savedGitBash      # the made-up Git Bash was named for this run only
if (-not $script:finished) { 'FAIL  the test run stopped before its end (an error above), so the cases after it never ran'; $script:fails++ }
if ($script:fails) { "RULES CHECK TESTS FAILED: $($script:fails)"; exit 1 }
'RULES CHECK TESTS PASSED'
exit 0
