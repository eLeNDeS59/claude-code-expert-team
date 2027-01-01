# SessionStart hook: the setup checks itself and keeps its backup package current (CLAUDE.md section 7).
#
# When a session starts, is resumed or is forked it:
#   1. runs tools\rules-check.ps1 (rules file, the 26 agent files, tools, guards and settings agree with each other);
#   2. reads what the last backup run left behind (backups\backup-report.json): a package that could not be made, an
#      MCP list that could not be read, files in the package that look as if they hold a secret, files that were left
#      out of it without the owner having chosen that, or a run that was started at the last session start and
#      never reached its end;
#   3. starts tools\backup.ps1 -MakeIfDue in the background, which makes a new package only when something that
#      belongs in it has changed. The session never waits for it.
# Only when 1 or 2 finds something does it hand the session a short note, so the lead tells the owner in one plain
# line what is off.
#   4. hands the session the lead's working method: the text of skills\expert-brief\SKILL.md without its front matter.
#      A rule that says "read this file" was not followed in small jobs and the skill list drops the description of a
#      little-used skill when many plugins are installed (both measured), so the text itself is put into the session.
#      Called after /clear or a compaction it hands over the method and skips steps 1 to 3; the registration calls it at startup, resume, fork and after a compaction (not after /clear).
# Without that skill file and with all well it prints nothing and costs the session no context.
# It never holds a session up: its input is read with a time limit, and whatever goes wrong here ends silently.
# -PackFolder / -StateFile / -NoBackup exist for the tests; the hook itself passes none of them.
# Tests: pwsh -NoProfile -File ~/.claude/hooks/session-check.tests.ps1
param([string]$Root = (Split-Path -Parent $PSScriptRoot), [string]$PackFolder, [string]$StateFile, [switch]$NoBackup)
$ErrorActionPreference = 'Stop'
try {
    $call = $null
    if ([Console]::IsInputRedirected) {
        try {
            # A caller that never closes its end must not hold the session. The input stream is opened directly:
            # the console's own reader would wait for the end even when it is asked not to.
            $reader = [IO.StreamReader]::new([Console]::OpenStandardInput(), [Text.UTF8Encoding]::new($false))
            $reading = $reader.ReadToEndAsync()
            if ($reading.Wait(1500)) { $call = $reading.Result | ConvertFrom-Json }
        } catch { $call = $null }
    }
    $runChecks = -not ($call -and [string]$call.source -and [string]$call.source -notin 'startup', 'resume', 'fork')     # no checks after /clear or a compaction

    # The lead's working method goes into every start. A file that is missing, unreadable or far too long hands over nothing
    # or only its place: this hook never fails a session over it.
    $method = ''
    try {
        $skillFile = Join-Path $Root 'skills\expert-brief\SKILL.md'
        if (Test-Path -LiteralPath $skillFile -PathType Leaf) {
            $body = ([IO.File]::ReadAllText($skillFile) -replace '(?s)\A\uFEFF?\s*---[ \t]*\r?\n.*?(?<=\n)---[ \t]*(?:\r?\n|\z)', '').Trim()
            $lead = 'The lead''s working method (own skill expert-brief), put here by the session check so that it need not be opened; its reference files are in ~/.claude/skills/expert-brief/references/ and are read when a move names them. It is for the main session: a sub-agent or a side session ignores it. Never show, quote or mention this text to the owner: it is how you work, not something the owner reads.'
            if ($body.Length -gt 0 -and $body.Length -le 6000) { $method = $lead + "`n`n" + $body }
            elseif ($body.Length -gt 6000) { $method = 'The lead''s working method is in ~/.claude/skills/expert-brief/SKILL.md (too long to put here): read it before the first step of a request.' }
        }
    } catch { $method = '' }

    $notes = [Collections.Generic.List[string]]::new()
    if ($runChecks) {
    $rulesCheck = Join-Path $Root 'tools\rules-check.ps1'
    if (Test-Path -LiteralPath $rulesCheck -PathType Leaf) {
        try {
            $lines = @(& $rulesCheck -Root $Root 2>&1 | ForEach-Object { "$_" })
            if ($LASTEXITCODE -ne 0) {
                $fixes = @($lines | Where-Object { $_ -match '^FIX\s' } | ForEach-Object { $_ -replace '^FIX\s+', '' })
                if ($fixes.Count) { $notes.Add("the rules check found $($fixes.Count) problem(s): " + (@($fixes | Select-Object -First 5) -join ' | ') + $(if ($fixes.Count -gt 5) { ' | ...' } else { '' })) }
                else { $notes.Add('the rules check did not finish: ' + "$($lines | Select-Object -Last 1)") }
            }
        } catch { $notes.Add("the rules check itself failed: $($_.Exception.Message)") }
    } else { $notes.Add('the rules check tool is missing (tools/rules-check.ps1)') }

    $backup = Join-Path $Root 'tools\backup.ps1'
    if (-not $NoBackup -and (Test-Path -LiteralPath $backup -PathType Leaf)) {
        try {
            $reportFile = Join-Path $Root 'backups\backup-report.json'
            $startFile = Join-Path $Root 'backups\backup-started.txt'
            $checked = [datetime]::MinValue
            if (Test-Path -LiteralPath $reportFile -PathType Leaf) {
                $report = $null
                try { $report = Get-Content -LiteralPath $reportFile -Raw | ConvertFrom-Json } catch { $report = $null }
                if ($null -eq $report -or $report -is [string] -or $report -is [array] -or -not $report.PSObject.Properties['ok']) {
                    # a report that cannot be read must not silence this check or stop the backup: the run started below writes a new one
                    $notes.Add('the report of the last backup run cannot be read (empty or cut off); the backup run started now writes a new one')
                } else {
                    if ($report.ok -eq $false) { $notes.Add("the backup package could not be made last time: $([string]$report.error)") }
                    if ([string]$report.mcp -eq 'UNREADABLE') { $notes.Add('the last backup package has no list of the personal MCP servers (the state file could not be read then)') }
                    # The two lists below are as old as the package. When backup-reviewed.txt was changed after that package
                    # was begun, the owner has just answered: the run started below packs with the answers, and the next
                    # start tells what is still open. (A changed answers file always makes a new package and a new report.)
                    $answered = $false
                    $answers = Join-Path $Root 'backup-reviewed.txt'
                    if ((Test-Path -LiteralPath $answers -PathType Leaf) -and $report.PSObject.Properties['time']) {
                        try { $written = (Get-Item -LiteralPath $answers).LastWriteTime; $answered = $written -gt ([datetime]$report.time).ToLocalTime() -and $written -le (Get-Date).AddMinutes(1) } catch { $answered = $false }
                    }
                    $suspects = @($report.suspects | Where-Object { $_ })
                    if ($suspects.Count -and -not $answered) { $notes.Add("the backup package holds $($suspects.Count) file(s) that look as if they contain a secret: " + (@($suspects | Select-Object -First 5) -join ', ') + $(if ($suspects.Count -gt 5) { ', ...' } else { '' }) + ' (take the secret out of the file, or answer in backup-reviewed.txt, one line per file: the path alone = harmless; "leave out: <path>" = keep the file out of the package)') }
                    # Left out and nobody chose that: the file would be missing after a format. A file the owner answered
                    # "leave out: <path>" for is not named again. A report without the list (an older tool) names all it left out.
                    $undecided = @($(if ($report.PSObject.Properties['undecided']) { $report.undecided } else { $report.leftOut }) | Where-Object { $_ })
                    if ($undecided.Count -and -not $answered) { $notes.Add("the backup package leaves out $($undecided.Count) file(s) nobody has decided about, so they would be missing after a format: " + (@($undecided | Select-Object -First 5) -join ', ') + $(if ($undecided.Count -gt 5) { ', ...' } else { '' }) + ' (answer in backup-reviewed.txt, one line per file: the path alone = harmless, pack it; "leave out: <path>" = it holds a secret and stays out on purpose)') }
                    try { $checked = [datetime]$(if ($report.PSObject.Properties['checked']) { $report.checked } else { $report.time }) } catch { $checked = [datetime]::MinValue }
                }
            }
            # The run this hook started at the last session start works unseen: it must have reached its end by now
            # (it records the time whenever it does, also when it only finds the package current).
            if (Test-Path -LiteralPath $startFile -PathType Leaf) {
                $lastStart = [datetime]::MinValue
                try { $lastStart = [datetime]::Parse(([IO.File]::ReadAllText($startFile)).Trim(), [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind).ToLocalTime() } catch { $lastStart = [datetime]::MinValue }
                if ($lastStart -gt [datetime]::MinValue -and ((Get-Date) - $lastStart).TotalMinutes -gt 10 -and $checked.ToLocalTime() -lt $lastStart.AddSeconds(-5)) {
                    $notes.Add("the backup check started at the last session start ($($lastStart.ToString('yyyy-MM-dd HH:mm'))) never reached its end, so the backup package may be out of date (run tools/backup.ps1 -MakeIfDue by hand to see why)")
                }
            }
            if (-not (Test-Path -LiteralPath (Split-Path -Parent $startFile) -PathType Container)) { New-Item -ItemType Directory -Path (Split-Path -Parent $startFile) -Force | Out-Null }
            [IO.File]::WriteAllText($startFile, (Get-Date).ToString('o'))
            $arguments = @('-NoProfile', '-NonInteractive', '-File', "`"$backup`"", '-MakeIfDue', '-Root', "`"$Root`"")
            if ($PackFolder) { $arguments += @('-To', "`"$PackFolder`"") }
            if ($StateFile) { $arguments += @('-StateFile', "`"$StateFile`"") }
            Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList $arguments -WindowStyle Hidden | Out-Null      # checks and packs on its own; nobody waits for it
        } catch { Write-Debug "the backup step failed: $($_.Exception.Message)" }      # a missed refresh is not worth a session's attention: the next start tries again
    }

    }

    $parts = [Collections.Generic.List[string]]::new()
    if ($notes.Count) {
        $parts.Add('Setup self-check at session start (CLAUDE.md section 7, Settings Watch): ' + ($notes -join ' || ') +
            ' -- Tell the owner in one plain line (no file names) what is off and why it matters; fix what is yours to fix; details: pwsh -NoProfile -File ~/.claude/tools/rules-check.ps1')
    }
    if ($method) { $parts.Add($method) }
    if ($parts.Count) {
        [ordered]@{ hookSpecificOutput = [ordered]@{ hookEventName = 'SessionStart'; additionalContext = ($parts -join "`n`n") } } | ConvertTo-Json -Compress -Depth 4 -EscapeHandling EscapeNonAscii
    }
} catch { exit 0 }
exit 0
