# Tests for session-check.ps1: made-up setup folders in the temp folder. The real settings are never copied and the
# real backup folder is never touched: the made-up settings hold only the hook block rules-check itself expects.
#   pwsh -NoProfile -File ~/.claude/hooks/session-check.tests.ps1
$hook = Join-Path $PSScriptRoot 'session-check.ps1'
$real = Split-Path -Parent $PSScriptRoot
$pwsh = (Get-Process -Id $PID).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ('session-check-test-' + [guid]::NewGuid().ToString('N'))
$script:fails = 0
function Check([string]$What, [bool]$Ok) { if ($Ok) { "ok    $What" } else { "FAIL  $What"; $script:fails++ } }
function Invoke-Hook([string]$Json, [string[]]$A) {
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $all = @($Json | & $pwsh -NoProfile -NonInteractive -File $hook @A 2>&1)
    [pscustomobject]@{ Code = $LASTEXITCODE; Out = ($all | Out-String).Trim(); Seconds = $watch.Elapsed.TotalSeconds }
}
function Get-Context([string]$Out) { try { ($Out | ConvertFrom-Json).hookSpecificOutput } catch { $null } }
function Get-Zip([string]$Folder) { @(Get-ChildItem -LiteralPath $Folder -File -Filter 'claude-backup-*.zip' -ErrorAction SilentlyContinue) }
function Wait-Zip([string]$Folder, [int]$Count) {
    for ($n = 0; $n -lt 160; $n++) { if ((Get-Zip $Folder).Count -ge $Count -and -not (Test-Path -LiteralPath (Join-Path $Folder 'making.flag'))) { return $true }; Start-Sleep -Milliseconds 500 }
    $false
}
$start = '{"session_id":"t","hook_event_name":"SessionStart","source":"startup"}'
try {
    # a consistent setup: the rules, agent files, tools and guards as they are, with made-up settings that register them
    $good = Join-Path $work 'good'
    New-Item -ItemType Directory -Path $good -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $real 'CLAUDE.md') -Destination $good
    foreach ($name in @('agents', 'tools', 'hooks') + @('rules' | Where-Object { Test-Path -LiteralPath (Join-Path $real $_) -PathType Container })) { Copy-Item -LiteralPath (Join-Path $real $name) -Destination (Join-Path $good $name) -Recurse }
    $block = (& $pwsh -NoProfile -File (Join-Path $good 'tools\rules-check.ps1') -Root $good -ExpectedHooks | Out-String)
    Set-Content -LiteralPath (Join-Path $good 'settings.json') -Value ('{ "hooks": ' + $block + ' }') -Encoding utf8
    $state = Join-Path $work 'state.json'; Set-Content -LiteralPath $state -Value '{"mcpServers":{}}'
    $a = Invoke-Hook $start @('-Root', $good, '-NoBackup')
    Check "a consistent setup: no output, exit 0 (it printed: $($a.Out))" ($a.Code -eq 0 -and -not $a.Out)
    $a2 = Invoke-Hook $start @('-Root', $good, '-NoBackup')
    Check "the very first call on freshly copied files stays inside the hook's ten seconds ($([math]::Round($a.Seconds, 1)) s); every later call answers within three ($([math]::Round($a2.Seconds, 1)) s)" ($a.Seconds -lt 10 -and $a2.Seconds -lt 3 -and -not $a2.Out)

    # the backup package: made in the background when it is due, left alone when it is current; nothing is printed either way
    $packs = Join-Path $work 'packs'
    $b = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs, '-StateFile', $state)
    Check 'a due backup package is made in the background: the session gets no output and does not wait' ($b.Code -eq 0 -and -not $b.Out -and $b.Seconds -lt 5 -and (Wait-Zip $packs 1))
    $b2 = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs, '-StateFile', $state)
    Start-Sleep -Seconds 6
    Check 'a current package is left alone, still without output' ($b2.Code -eq 0 -and -not $b2.Out -and (Get-Zip $packs).Count -eq 1)

    # what the last backup run left behind is told to the session
    $reportFile = Join-Path $good 'backups\backup-report.json'
    Set-Content -LiteralPath $reportFile -Value '{"ok":false,"error":"the folder could not be made","suspects":[],"mcp":"ok"}'
    $sinceC = Get-Date
    $c = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs, '-StateFile', $state)
    Check 'a backup that failed last time is told to the session' ("$((Get-Context $c.Out).additionalContext)" -match 'could not be made last time')
    # the backup run that call started writes its report at its very end: wait for that, or it overwrites the made-up report below
    $null = Wait-Zip $packs 1; for ($n = 0; $n -lt 160; $n++) { try { $r0 = Get-Content -LiteralPath $reportFile -Raw | ConvertFrom-Json; if ($r0.checked -and ([datetime]$r0.checked).ToLocalTime() -gt $sinceC) { break } } catch { Write-Debug 'the report is being written' }; Start-Sleep -Milliseconds 500 }; Start-Sleep -Seconds 1
    Set-Content -LiteralPath $reportFile -Value '{"ok":true,"error":"","suspects":["lessons.md"],"mcp":"UNREADABLE"}'
    $c2 = Invoke-Hook $start @('-Root', $good, '-NoBackup')
    $c3 = Invoke-Hook $start @('-Root', $good, '-PackFolder', (Join-Path $work 'packs 2'), '-StateFile', $state)
    Check 'files that look like a secret and an unreadable MCP list are told too (not when the backup part is off)' (-not $c2.Out -and "$((Get-Context $c3.Out).additionalContext)" -match 'lessons\.md' -and "$((Get-Context $c3.Out).additionalContext)" -match 'MCP')
    $null = Wait-Zip (Join-Path $work 'packs 2') 1; Start-Sleep -Seconds 4

    # the unseen backup run: one that was started at the last session start and never reached its end is told; a finished one is not
    $startFile = Join-Path $good 'backups\backup-started.txt'
    [IO.File]::WriteAllText($startFile, (Get-Date).AddHours(-1).ToString('o'))
    Set-Content -LiteralPath $reportFile -Value ('{"ok":true,"error":"","suspects":[],"mcp":"ok","time":"' + (Get-Date).AddHours(-3).ToString('o') + '","checked":"' + (Get-Date).AddHours(-2).ToString('o') + '"}')
    $c4 = Invoke-Hook $start @('-Root', $good, '-PackFolder', (Join-Path $work 'packs 2'), '-StateFile', $state)
    Start-Sleep -Seconds 6
    $restarted = try { [datetime]::Parse(([IO.File]::ReadAllText($startFile)).Trim(), [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind) } catch { [datetime]::MinValue }
    [IO.File]::WriteAllText($startFile, (Get-Date).AddHours(-1).ToString('o'))
    Set-Content -LiteralPath $reportFile -Value ('{"ok":true,"error":"","suspects":[],"mcp":"ok","time":"' + (Get-Date).AddHours(-3).ToString('o') + '","checked":"' + (Get-Date).AddMinutes(-59).ToString('o') + '"}')
    $c5 = Invoke-Hook $start @('-Root', $good, '-PackFolder', (Join-Path $work 'packs 2'), '-StateFile', $state)
    Check 'a backup run that never reached its end is told at the next start; one that finished is not; every start records when it began' ("$((Get-Context $c4.Out).additionalContext)" -match 'never reached its end' -and -not $c5.Out -and ((Get-Date) - $restarted).TotalMinutes -lt 2)
    Start-Sleep -Seconds 6

    # a report that cannot be read neither silences the check nor stops the backup run, which writes a new report
    function Wait-Report { for ($n = 0; $n -lt 40; $n++) { try { $r = Get-Content -LiteralPath $reportFile -Raw | ConvertFrom-Json; if ($null -ne $r.ok) { return $r.ok } } catch { Write-Debug 'not written yet' }; Start-Sleep -Milliseconds 500 }; $null }
    Set-Content -LiteralPath $reportFile -Value '{"ok":tr'
    [IO.File]::WriteAllText($startFile, (Get-Date).AddMinutes(-1).ToString('o'))
    $c6 = Invoke-Hook $start @('-Root', $good, '-PackFolder', (Join-Path $work 'packs 2'), '-StateFile', $state)
    $healed = Wait-Report
    Start-Sleep -Seconds 3
    Set-Content -LiteralPath $reportFile -Value ''
    $c7 = Invoke-Hook $start @('-Root', $good, '-PackFolder', (Join-Path $work 'packs 2'), '-StateFile', $state)
    $healed2 = Wait-Report
    Check 'a report that is cut off or empty is told, never read as a list of secret files; the backup run still starts and writes a new report' ("$((Get-Context $c6.Out).additionalContext)" -match 'cannot be read' -and $healed -eq $true -and
        "$((Get-Context $c7.Out).additionalContext)" -match 'cannot be read' -and "$((Get-Context $c7.Out).additionalContext)" -notmatch 'look as if' -and $healed2 -eq $true)
    Start-Sleep -Seconds 4

    # files the package leaves out: one that nobody decided about is told at every start, by name; one the owner answered
    # for in backup-reviewed.txt is not. Each start also begins a backup run that writes the report anew: it is waited for.
    function Wait-Run([datetime]$Since) { for ($n = 0; $n -lt 160; $n++) { try { $r = Get-Content -LiteralPath $reportFile -Raw | ConvertFrom-Json; if ($r.checked -and ([datetime]$r.checked).ToLocalTime() -gt $Since) { return $true } } catch { Write-Debug 'not written yet' }; Start-Sleep -Milliseconds 500 }; $false }
    $packs2 = Join-Path $work 'packs 2'
    Set-Content -LiteralPath $reportFile -Value '{"ok":true,"error":"","suspects":[],"leftOut":["skills/x/.env","tools/id.pem","skills/x/note.txt (it holds a private key)"],"undecided":["tools/id.pem","skills/x/note.txt (it holds a private key)"],"mcp":"ok"}'
    $since = Get-Date; $u = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs2, '-StateFile', $state); $ranU = Wait-Run $since
    Set-Content -LiteralPath $reportFile -Value '{"ok":true,"error":"","suspects":[],"leftOut":["skills/x/.env"],"undecided":[],"mcp":"ok"}'
    $since = Get-Date; $u2 = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs2, '-StateFile', $state); $ranU2 = Wait-Run $since
    Set-Content -LiteralPath $reportFile -Value '{"ok":true,"error":"","suspects":[],"leftOut":["skills/x/.env"],"mcp":"ok"}'
    $since = Get-Date; $u3 = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs2, '-StateFile', $state); $ranU3 = Wait-Run $since
    $told = "$((Get-Context $u.Out).additionalContext)"
    Check 'a file the package leaves out without anybody having chosen that is told in one note that names it; a file the owner answered for is not told; a report without that list (an older tool) names all it left out' ($ranU -and $ranU2 -and $ranU3 -and
        [regex]::Matches($told, 'leaves out').Count -eq 1 -and $told -match 'leaves out 2 file\(s\)' -and $told -match 'tools/id\.pem' -and $told -match 'skills/x/note\.txt' -and $told -notmatch 'skills/x/\.env' -and $told -match 'leave out: <path>' -and
        -not $u2.Out -and "$((Get-Context $u3.Out).additionalContext)" -match 'leaves out 1 file\(s\)[^|]*skills/x/\.env')
    # the same from end to end, with the backup tool itself writing the report
    $packs3 = Join-Path $work 'packs 3'
    New-Item -ItemType Directory -Path (Join-Path $good 'skills\x') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $good 'skills\x\prod.env') -Value 'NOTHING=here'
    $since = Get-Date; $null = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs3, '-StateFile', $state); $ranV = Wait-Run $since          # this run makes the package without that file
    $since = Get-Date; $v = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs3, '-StateFile', $state); $ranV2 = Wait-Run $since
    Set-Content -LiteralPath (Join-Path $good 'backup-reviewed.txt') -Value 'leave out: skills/x/prod.env'
    $since = Get-Date; $v2 = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs3, '-StateFile', $state); $ranV3 = Wait-Run $since          # the report is older than the answer: nothing is told, and this run packs with the answer
    $since = Get-Date; $v3 = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs3, '-StateFile', $state); $ranV4 = Wait-Run $since
    Set-Content -LiteralPath (Join-Path $good 'skills\x\other.env') -Value 'NOTHING=here'                                                           # a second file, after the answers were written
    $since = Get-Date; $null = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs3, '-StateFile', $state); $ranV5 = Wait-Run $since
    $since = Get-Date; $v4 = Invoke-Hook $start @('-Root', $good, '-PackFolder', $packs3, '-StateFile', $state); $ranV6 = Wait-Run $since
    $toldLater = "$((Get-Context $v4.Out).additionalContext)"
    Check 'end to end: a file the backup tool leaves out by its name is named at the next start; from the moment backup-reviewed.txt says "leave out: <path>" for it nothing is told any more; a file left out later is named although answers exist' ($ranV -and $ranV2 -and $ranV3 -and $ranV4 -and $ranV5 -and $ranV6 -and
        "$((Get-Context $v.Out).additionalContext)" -match 'leaves out 1 file\(s\)[^|]*skills/x/prod\.env' -and $v.Out -notmatch 'NOTHING' -and -not $v2.Out -and -not $v3.Out -and
        $toldLater -match 'leaves out 1 file\(s\)[^|]*skills/x/other\.env' -and $toldLater -notmatch 'prod\.env' -and (Get-Zip $packs3).Count -eq 3)

    # a setup with a problem: one agent file is gone
    $broken = Join-Path $work 'broken'
    New-Item -ItemType Directory -Path $broken | Out-Null
    foreach ($name in 'CLAUDE.md', 'settings.json') { Copy-Item -LiteralPath (Join-Path $good $name) -Destination $broken }
    foreach ($name in @('agents', 'tools', 'hooks') + @('rules' | Where-Object { Test-Path -LiteralPath (Join-Path $real $_) -PathType Container })) { Copy-Item -LiteralPath (Join-Path $good $name) -Destination (Join-Path $broken $name) -Recurse }
    Remove-Item -LiteralPath (Join-Path $broken 'agents\docs-writer.md') -Force
    $d = Invoke-Hook $start @('-Root', $broken, '-NoBackup')
    $context = Get-Context $d.Out
    Check 'a problem is handed to the session as a note that says what to do' ($d.Code -eq 0 -and $context.hookEventName -eq 'SessionStart' -and "$($context.additionalContext)" -match 'problem' -and "$($context.additionalContext)" -match 'one plain line')
    $e = Invoke-Hook '{"session_id":"t","hook_event_name":"SessionStart","source":"compact"}' @('-Root', $broken, '-NoBackup')
    $e2 = Invoke-Hook '{"session_id":"t","hook_event_name":"SessionStart","source":"clear"}' @('-Root', $broken, '-NoBackup')
    Check 'after a compaction or /clear it stays silent' ($e.Code -eq 0 -and -not $e.Out -and $e2.Code -eq 0 -and -not $e2.Out)
    $f = Invoke-Hook '{"session_id":"t","hook_event_name":"SessionStart","source":"resume"}' @('-Root', $broken, '-NoBackup')
    $f2 = Invoke-Hook '{"session_id":"t","hook_event_name":"SessionStart","source":"fork"}' @('-Root', $broken, '-NoBackup')
    Check 'a resumed and a forked session are checked too' ((Get-Context $f.Out).hookEventName -eq 'SessionStart' -and (Get-Context $f2.Out).hookEventName -eq 'SessionStart')
    $g = Invoke-Hook 'this is not json' @('-Root', $broken, '-NoBackup')
    Check 'input it cannot read does not stop the check' ($g.Code -eq 0 -and "$((Get-Context $g.Out).additionalContext)" -match 'problem')

    # a caller that never closes its end: the hook answers anyway
    $psi = [Diagnostics.ProcessStartInfo]::new($pwsh)
    foreach ($argument in '-NoProfile', '-NonInteractive', '-File', $hook, '-Root', $broken, '-NoBackup') { $psi.ArgumentList.Add($argument) }
    $psi.UseShellExecute = $false; $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.CreateNoWindow = $true
    $open = [Diagnostics.Process]::Start($psi)
    $reading = $open.StandardOutput.ReadToEndAsync()
    $done = $open.WaitForExit(12000)
    if (-not $done) { $open.Kill() }
    Check 'an input that is never closed does not hold the session: it answers within twelve seconds' ($done -and $reading.Wait(3000) -and "$((Get-Context $reading.Result.Trim()).additionalContext)" -match 'problem')

    # the lead's working method: its text is handed to every start, also after /clear and a compaction
    $compact = '{"session_id":"t","hook_event_name":"SessionStart","source":"compact"}'
    $clear = '{"session_id":"t","hook_event_name":"SessionStart","source":"clear"}'
    $skillDir = Join-Path $good 'skills\expert-brief'
    $skillFile = Join-Path $skillDir 'SKILL.md'
    New-Item -ItemType Directory -Path $skillDir -Force | Out-Null
    $front = "---`nname: expert-brief`ndescription: made-up`nuser-invocable: false`n---`n`n"
    Set-Content -LiteralPath $skillFile -Value ($front + "# Made-up method`n`nLINE-ONE of the method.`n") -Encoding utf8
    $m = Invoke-Hook $start @('-Root', $good, '-NoBackup')
    $mc = "$((Get-Context $m.Out).additionalContext)"
    Check 'with the skill file present a consistent setup hands over the method text, without its front matter and without a problem note' ($m.Code -eq 0 -and (Get-Context $m.Out).hookEventName -eq 'SessionStart' -and $mc -match 'LINE-ONE of the method' -and $mc -match 'working method' -and $mc -match 'Never show, quote or mention' -and $mc -notmatch 'user-invocable' -and $mc -notmatch 'Setup self-check')
    $m2 = Invoke-Hook $compact @('-Root', $good, '-NoBackup')
    $m3 = Invoke-Hook $clear @('-Root', $good, '-NoBackup')
    Check 'after a compaction and after /clear the method is handed over again' ("$((Get-Context $m2.Out).additionalContext)" -match 'LINE-ONE' -and "$((Get-Context $m3.Out).additionalContext)" -match 'LINE-ONE')
    Set-Content -LiteralPath $skillFile -Value ($front + ('LONGTEXT ' * 800)) -Encoding utf8
    $m4 = Invoke-Hook $start @('-Root', $good, '-NoBackup')
    $m4c = "$((Get-Context $m4.Out).additionalContext)"
    Check 'a skill file that is far too long hands over only its place, not its text' ($m4.Code -eq 0 -and $m4c -match 'too long' -and $m4c -notmatch 'LONGTEXT')
    Set-Content -LiteralPath $skillFile -Value $front -Encoding utf8
    $m5 = Invoke-Hook $start @('-Root', $good, '-NoBackup')
    Check 'a skill file that holds nothing but front matter hands over nothing' ($m5.Code -eq 0 -and -not $m5.Out)
    Remove-Item -LiteralPath (Join-Path $good 'skills') -Recurse -Force

    # the check tool itself is missing
    $bare = Join-Path $work 'bare'
    New-Item -ItemType Directory -Path (Join-Path $bare 'hooks') -Force | Out-Null
    $h = Invoke-Hook $start @('-Root', $bare, '-NoBackup')
    Check 'a missing check tool is reported, not ignored' ($h.Code -eq 0 -and "$((Get-Context $h.Out).additionalContext)" -match 'missing')

    # a problem and the method together; after a compaction only the method, because the checks do not run then
    New-Item -ItemType Directory -Path (Join-Path $bare 'skills\expert-brief') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $bare 'skills\expert-brief\SKILL.md') -Value ($front + "LINE-ONE of the method.`n") -Encoding utf8
    $h2 = Invoke-Hook $start @('-Root', $bare, '-NoBackup')
    $h2c = "$((Get-Context $h2.Out).additionalContext)"
    $h3 = Invoke-Hook $compact @('-Root', $bare, '-NoBackup')
    $h3c = "$((Get-Context $h3.Out).additionalContext)"
    Check 'a problem note and the method arrive in one answer; after a compaction the method arrives alone' ($h2c -match 'missing' -and $h2c -match 'LINE-ONE' -and $h3c -match 'LINE-ONE' -and $h3c -notmatch 'missing')
} finally { Start-Sleep -Seconds 2; Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
if ($script:fails) { "SESSION CHECK TESTS FAILED: $($script:fails)"; exit 1 }
'SESSION CHECK TESTS PASSED'
exit 0
