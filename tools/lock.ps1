<#
.SYNOPSIS
  One shared, tested lock tool for every agent and session (~/.claude/rules/builds-and-locks.md).
  Never write a lock script of your own: use this.

.DESCRIPTION
  A lock is the file <name>.lock in the project's shared lock folder (named in the project CLAUDE.md).
    device lock  -Name <exact adb serial>      e.g. emulator-5554
    build lock   -Name <project>-build
  A task claim is <name>.claim in the same folder: -Name task-<short-name> (a name starting with task- is a claim).

  Run a job under a lock (preferred: take, run, release in one step):
    pwsh -NoProfile -File ~/.claude/tools/lock.ps1 -Run -Folder <folder> -Name <name> -Task "<what you do>" `
         -WaitMinutes 30 -TimeoutMinutes 15 [-Shell bash] -Command '<command line>'
  Hold a lock across several steps (short holds only; release it the moment the work ends, also when it failed):
    ... -Acquire -Folder <folder> -Name <name> -Task "<what you do>" [-WaitMinutes 30]   prints TOKEN=<id>
    ... -Release -Folder <folder> -Name <name> -Token <id>
  See what is held:        ... -Status -Folder <folder>
  Lead only, stale lock:   ... -Clear -Folder <folder> -Name <name> -Reason "<how you confirmed the holder stopped>"
  Self-test:               ... -SelfTest

  What it guarantees:
    - the file is created in one atomic step, only if absent (works with any script that does the same);
    - a busy lock is waited for inside this one command (no polling calls); when the wait runs out
      the job is NOT run, nothing is deleted, and the exit code is 3;
    - only the token that took a lock releases it; a lock without that token is left in place (exit 4);
    - -Run keeps the lock's time fresh while the job runs and releases it when the job ends or fails;
    - at -TimeoutMinutes the job and everything it started is stopped (exit 124); the same happens when this
      tool itself is killed, so no job keeps running without its lock (a build daemon the job started is
      left alive only when the job ended normally);
    - if project-lead clears the lock while the job runs, the job is stopped (exit 5) and the new holder's
      lock is left untouched;
    - a lock file that another program holds open for a moment (a backup or sync tool) is read again; "could not
      be read" is never taken for "gone", so the job goes on and the lock is still released at the end;
    - the job's exit code comes back, and it is the LAST step's: for pwsh the code of the last program that ran
      (or 1 when the last statement failed), for bash the last command's, where any failing stage of a pipeline
      counts (pipefail). An earlier failing step is hidden by a later one that succeeds ("lint; test" reports
      only test): chain the steps with && so the first failure stops the line and comes back.

  How to call it:
    - never pipe this tool's output (| tail, | Select-Object): the pipe's exit code replaces the tool's. Put the
      pipe inside -Command; under -Shell bash end it with tail, not head ("producer | head" can come back as 141);
    - give the tool call a timeout longer than WaitMinutes + TimeoutMinutes, or run it in the background;
    - keep the work in the foreground: the lock is released when the command line returns, so a job that hands its
      work to the background (a trailing &, Start-Process without -Wait, Start-Job) goes on without the lock;
    - a time limit, a cleared lock or the death of this tool stops everything the job started, also an adb server
      or a build daemon that this job happened to start first: start what others share (adb start-server) before
      the first locked job.

  Exit codes: 0 ok | 1 wrong use | 3 lock busy, job not run | 4 not your lock | 5 lock was cleared, job stopped |
              6 the lock file is held open by another program and was not changed: run the same call again |
              124 job timed out | other: the job's own code. -Run ends with a line "lock.ps1: state=<...> exit=<n>".
#>
param(
    [switch]$Run, [switch]$Acquire, [switch]$Release, [switch]$Status, [switch]$Clear, [switch]$SelfTest,
    [string]$Folder, [string]$Name, [string]$Task, [string]$Token, [string]$Reason,
    [ValidateSet('lock', 'claim')][string]$Kind = 'lock',
    [double]$WaitMinutes = 0, [double]$TimeoutMinutes = 15,
    [ValidateSet('pwsh', 'bash')][string]$Shell = 'pwsh',
    [string]$Command,
    [int]$RetrySeconds = 20, [int]$HeartbeatSeconds = 15
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
$StaleMinutes = 45

if ($Name) {
    # The kind follows the name: an explicit extension wins, a task-* name is a claim, anything else is a lock.
    $Name = $Name.Trim()
    $ext = if ($Name -match '\.(lock|claim)$') { $Matches[1] } else { $null }
    $isTask = ($Name -replace '\.(lock|claim)$', '') -like 'task-*'
    if ($PSBoundParameters.ContainsKey('Kind')) {
        if ($ext -and $ext -ne $Kind) { throw "-Name ends in .$ext but -Kind is ${Kind}: make them agree, or leave -Kind out." }
    } elseif ($ext) { $Kind = $ext }
    elseif ($isTask) { $Kind = 'claim' }
    # One name, one file: a task claim can never also exist as a lock, and a lock never as a claim.
    if ($isTask -and $Kind -ne 'claim') { throw "'$Name' starts with task-, so it is a task claim: leave -Kind and the extension out." }
    if (-not $isTask -and $Kind -eq 'claim') { throw "A task claim is named task-<short-name>; '$Name' is not." }
}

function Get-LockPath {
    if (-not $Folder) { throw 'Give -Folder: the shared lock folder named in the project CLAUDE.md (absolute path).' }
    if (-not $Name) { throw 'Give -Name: the exact adb serial for a device, <project>-build for builds, task-<name> for a claim.' }
    if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
        throw "Lock folder not found: $Folder. It is named in the project CLAUDE.md; this tool never creates it, so a mistyped path cannot split the locks."
    }
    # Characters a file name cannot hold (a network serial such as 10.0.0.5:5555) become '_' the same way for everyone.
    $leaf = (($Name -replace '\.(lock|claim)$', '') -replace '[\\/:*?"<>|]', '_')
    Join-Path (Resolve-Path -LiteralPath $Folder).ProviderPath "$leaf.$Kind"
}

function Request-Lock([string]$Path, [string]$Label, [string]$Mode) {
    $id = [guid]::NewGuid().ToString('N')
    $started = (Get-Process -Id $PID).StartTime.ToUniversalTime().Ticks
    $text = "$($Label -replace '[\r\n]+', ' ')`nowner=$id`nmode=$Mode`nsince=$([DateTime]::UtcNow.ToString('o'))`nhost=$env:COMPUTERNAME`ntoolpid=$PID`ntoolstart=$started`n"
    try { $fs = [IO.File]::Open($Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::Read) }
    catch [IO.IOException] {
        if (Test-Path -LiteralPath $Path) { return $null }   # it exists: somebody else holds it
        throw                                                # anything else (name too long, folder gone) is a real error
    }
    try { $bytes = [Text.UTF8Encoding]::new($false).GetBytes($text); $fs.Write($bytes, 0, $bytes.Length) } finally { $fs.Dispose() }
    $id
}

function Read-Lock([string]$Path) {
    # $null = the file is absent. A file that exists but cannot be read (another program holds it open) is read
    # again for a moment and then reported as Unreadable: "cannot read" must never be taken for "gone".
    $lines = $null; $file = $null
    for ($attempt = 0; $attempt -lt 6; $attempt++) {
        try { $lines = @([IO.File]::ReadAllLines($Path)); $file = Get-Item -LiteralPath $Path; break }
        catch {
            $lines = $null
            if (-not (Test-Path -LiteralPath $Path)) { return $null }
            Start-Sleep -Milliseconds 250
        }
    }
    if ($null -eq $lines) {
        return [pscustomobject]@{ Task = '(held open by another program, could not be read)'; Owner = $null; Mode = 'unknown'; Host = $null; ToolPid = 0; ToolStart = 0; IdleMinutes = 0; ToolGone = $false; Unreadable = $true }
    }
    $info = [ordered]@{ Task = "$($lines | Select-Object -First 1)"; Owner = $null; Mode = 'legacy'; Host = $null; ToolPid = 0; ToolStart = 0
        IdleMinutes = [math]::Round(((Get-Date) - $file.LastWriteTime).TotalMinutes, 1); ToolGone = $false; Unreadable = $false }
    foreach ($line in $lines) {
        if ($line -match '^owner=(.+)$') { $info.Owner = $Matches[1] } elseif ($line -match '^mode=(.+)$') { $info.Mode = $Matches[1] }
        elseif ($line -match '^host=(.+)$') { $info.Host = $Matches[1] } elseif ($line -match '^toolpid=(\d+)$') { $info.ToolPid = [int]$Matches[1] }
        elseif ($line -match '^toolstart=(\d+)$') { $info.ToolStart = [long]$Matches[1] }
    }
    if ($info.Mode -eq 'run' -and $info.Host -eq $env:COMPUTERNAME -and $info.ToolPid) {
        # A -Run lock lives exactly as long as the tool process that wrote it: same PID and same start time, or it is gone.
        # A PID that now belongs to a process whose start time this user may not read (a system process) is not ours either.
        $tool = Get-Process -Id $info.ToolPid -ErrorAction SilentlyContinue
        $start = $null
        if ($tool) { try { $start = $tool.StartTime.ToUniversalTime().Ticks } catch { Write-Debug "start time of PID $($info.ToolPid) cannot be read: $($_.Exception.Message)" } }
        $info.ToolGone = -not ($null -ne $start -and $start -eq $info.ToolStart)
    }
    [pscustomobject]$info
}

function Get-HolderNote($Holder) {
    if (-not $Holder) { return '' }
    if ($Holder.ToolGone) { return ' Its tool process is gone and its job was stopped with it: only project-lead clears it (-Clear).' }
    if ($Holder.IdleMinutes -gt $StaleMinutes) { return " It looks stale (idle over $StaleMinutes min): only project-lead clears it, after confirming the holder stopped." }
    ''
}

function Wait-Lock([string]$Path, [string]$Label, [string]$Mode) {
    $deadline = (Get-Date).AddMinutes($WaitMinutes); $told = $false
    while ($true) {
        $id = Request-Lock -Path $Path -Label $Label -Mode $Mode
        if ($id) { return $id }
        $left = ($deadline - (Get-Date)).TotalSeconds
        if ($left -le 0) { return $null }
        if (-not $told) {
            $holder = Read-Lock $Path
            [Console]::Error.WriteLine("lock busy: $(Split-Path $Path -Leaf) is held by '$($holder.Task)' (idle $($holder.IdleMinutes) min); waiting up to $WaitMinutes min")
            $told = $true
        }
        Start-Sleep -Milliseconds ([int]([math]::Max(200, [math]::Min($RetrySeconds, $left) * 1000)))
    }
}

function Write-Busy([string]$Path) {
    $holder = Read-Lock $Path
    [Console]::Error.WriteLine("LOCK NOT ACQUIRED: $(Split-Path $Path -Leaf) is held by '$($holder.Task)' (idle $($holder.IdleMinutes) min). The job was NOT run. Never run it without the lock: wait longer or tell project-lead.$(Get-HolderNote $holder)")
}

function Unlock-OwnLock([string]$Path, [string]$Id) {
    # released | absent | foreign (another holder: left in place) | busy (held open by another program: left in place)
    for ($attempt = 0; $attempt -lt 5; $attempt++) {
        $holder = Read-Lock $Path
        if (-not $holder) { return 'absent' }
        if (-not $holder.Unreadable) {
            if (-not $Id -or $holder.Owner -ne $Id) { return 'foreign' }
            try { Remove-Item -LiteralPath $Path -Force; return 'released' }
            catch { if (-not (Test-Path -LiteralPath $Path)) { return 'released' } }
        }
        Start-Sleep -Milliseconds 500
    }
    'busy'
}

function Get-GitBash {
    $candidates = @($env:CLAUDE_CODE_GIT_BASH_PATH)
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path $env:LOCALAPPDATA 'Programs'))) { if ($base) { $candidates += Join-Path $base 'Git\bin\bash.exe' } }
    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($git) { $candidates += Join-Path (Split-Path (Split-Path $git.Source)) 'bin\bash.exe' }
    foreach ($c in $candidates) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
    throw 'Git Bash was not found; use -Shell pwsh.'
}

# A Windows job object holds the job and everything it starts, so a time limit (or the death of this tool)
# stops all of it, also the pieces a bash pipeline or subshell leaves behind.
$jobSource = @'
using System;
using System.Runtime.InteropServices;
public static class LockToolJob {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateJobObject(IntPtr attributes, string name);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetInformationJobObject(IntPtr job, int infoClass, IntPtr info, uint length);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool TerminateJobObject(IntPtr job, uint exitCode);
    [StructLayout(LayoutKind.Sequential)] struct Basic { public long PerProcessUserTimeLimit; public long PerJobUserTimeLimit; public uint LimitFlags; public UIntPtr MinimumWorkingSetSize; public UIntPtr MaximumWorkingSetSize; public uint ActiveProcessLimit; public UIntPtr Affinity; public uint PriorityClass; public uint SchedulingClass; }
    [StructLayout(LayoutKind.Sequential)] struct IoCounters { public ulong A, B, C, D, E, F; }
    [StructLayout(LayoutKind.Sequential)] struct Extended { public Basic Basic; public IoCounters Io; public UIntPtr ProcessMemoryLimit; public UIntPtr JobMemoryLimit; public UIntPtr PeakProcessMemoryUsed; public UIntPtr PeakJobMemoryUsed; }
    static bool SetFlags(IntPtr job, uint flags) {
        var info = new Extended(); info.Basic.LimitFlags = flags;
        int size = Marshal.SizeOf(typeof(Extended)); IntPtr p = Marshal.AllocHGlobal(size);
        try { Marshal.StructureToPtr(info, p, false); return SetInformationJobObject(job, 9, p, (uint)size); } finally { Marshal.FreeHGlobal(p); }
    }
    public static IntPtr Create() { IntPtr job = CreateJobObject(IntPtr.Zero, null); if (job != IntPtr.Zero && !SetFlags(job, 0x2000)) return IntPtr.Zero; return job; }   // 0x2000: kill everything when the handle closes
    public static bool Add(IntPtr job, IntPtr process) { return AssignProcessToJobObject(job, process); }
    public static bool Kill(IntPtr job) { return TerminateJobObject(job, 124); }
    public static bool LetLive(IntPtr job) { return SetFlags(job, 0); }   // after a normal end: what is still running (a build daemon) may stay
}
'@

$modes = @($Run, $Acquire, $Release, $Status, $Clear, $SelfTest | Where-Object { $_ }).Count
if ($modes -ne 1) { throw 'Give exactly one of -Run, -Acquire, -Release, -Status, -Clear, -SelfTest.' }

if ($Status) {
    if (-not $Folder -or -not (Test-Path -LiteralPath $Folder -PathType Container)) { throw "Lock folder not found: $Folder" }
    $held = @(Get-ChildItem -LiteralPath $Folder -File | Where-Object { $_.Extension -in '.lock', '.claim' })
    if (-not $held.Count) { 'nothing held'; exit 0 }
    foreach ($file in $held) {
        $holder = Read-Lock $file.FullName
        if (-not $holder) { continue }                    # released while we were listing
        $flag = if ($holder.Unreadable) { ' | held open by another program right now: look again' }
        elseif ($holder.ToolGone) { ' | TOOL GONE: its job was stopped with it; project-lead may clear it' }
        elseif ($file.Extension -eq '.lock' -and $holder.IdleMinutes -gt $StaleMinutes) { " | STALE (idle over $StaleMinutes min): escalate to project-lead" } else { '' }
        '{0,-36} {1} | idle {2} min | {3}{4}' -f $file.Name, $holder.Task, $holder.IdleMinutes, $holder.Mode, $flag
    }
    exit 0
}

if ($Acquire) {
    if (-not $Task) { throw 'Give -Task: a short label for what you are doing (it is shown to whoever waits).' }
    $path = Get-LockPath
    $id = Wait-Lock -Path $path -Label $Task -Mode 'held'
    if (-not $id) { Write-Busy $path; exit 3 }
    "TOKEN=$id"
    exit 0
}

if ($Release) {
    $path = Get-LockPath
    switch (Unlock-OwnLock $path $Token) {
        'released' { "released $(Split-Path $path -Leaf)"; exit 0 }
        'absent' { "already released: $(Split-Path $path -Leaf)"; exit 0 }
        'busy' {
            [Console]::Error.WriteLine("LOCK FILE BUSY: $(Split-Path $path -Leaf) is held open by another program and was NOT released. Run the same -Release again.")
            exit 6
        }
        default {
            [Console]::Error.WriteLine("NOT YOUR LOCK: $(Split-Path $path -Leaf) was not taken with this token and was left in place. Only project-lead clears another holder's lock, after confirming the holder stopped.")
            exit 4
        }
    }
}

if ($Clear) {
    if (-not $Reason -or $Reason.Trim().Length -lt 10) { throw 'Give -Reason: how you confirmed that the holder has stopped. Only project-lead clears a lock it does not own.' }
    $path = Get-LockPath
    $holder = Read-Lock $path
    if (-not $holder) { "nothing to clear: $(Split-Path $path -Leaf)"; exit 0 }
    try { Remove-Item -LiteralPath $path -Force }
    catch {
        if (Test-Path -LiteralPath $path) {
            [Console]::Error.WriteLine("LOCK FILE BUSY: $(Split-Path $path -Leaf) is held open by another program and was NOT cleared. Run the same -Clear again.")
            exit 6
        }
    }
    "cleared $(Split-Path $path -Leaf) (was held by '$($holder.Task)', idle $($holder.IdleMinutes) min). Reason: $Reason"
    exit 0
}

if ($Run) {
    if (-not $Command) { throw 'Give -Command: the command line to run under the lock.' }
    if (-not $Task) { throw 'Give -Task: a short label for what you are doing (it is shown to whoever waits).' }
    if ($TimeoutMinutes -le 0) { throw 'Give -TimeoutMinutes above 0 (a device test class or a whole build: at most 15).' }
    $path = Get-LockPath
    $id = Wait-Lock -Path $path -Label $Task -Mode 'run'
    if (-not $id) { Write-Busy $path; [Console]::Error.WriteLine('lock.ps1: state=busy exit=3'); exit 3 }
    $code = 1; $state = 'ran'; $group = [IntPtr]::Zero; $job = $null; $ended = $false
    try {
        try { Add-Type -TypeDefinition $jobSource; $group = [LockToolJob]::Create() }
        catch { [Console]::Error.WriteLine("warning: no job object ($($_.Exception.Message)); a stopped job may leave child processes behind.") }
        $psi = [Diagnostics.ProcessStartInfo]::new()
        if ($Shell -eq 'bash') {
            $psi.FileName = Get-GitBash
            foreach ($a in '-o', 'pipefail', '-c', $Command) { $psi.ArgumentList.Add($a) }   # pipefail: a failing stage is not hidden by "| tail"
        } else {
            $psi.FileName = (Get-Process -Id $PID).Path
            # The trailing line turns a failing program anywhere, or a failing last cmdlet, into a non-zero exit code.
            $tail = "`n`$lockToolOk = `$?; if (`$null -ne `$LASTEXITCODE -and `$LASTEXITCODE -ne 0) { exit `$LASTEXITCODE }; if (-not `$lockToolOk) { exit 1 }"
            foreach ($a in '-NoProfile', '-NonInteractive', '-Command', "$Command$tail") { $psi.ArgumentList.Add($a) }
        }
        $psi.UseShellExecute = $false
        $psi.WorkingDirectory = $PWD.ProviderPath
        $job = [Diagnostics.Process]::Start($psi)
        if ($group -ne [IntPtr]::Zero -and -not [LockToolJob]::Add($group, $job.Handle)) {
            [Console]::Error.WriteLine('warning: the job could not be put in a job object; a stopped job may leave child processes behind.')
            $group = [IntPtr]::Zero
        }
        $stopAt = (Get-Date).AddMinutes($TimeoutMinutes)
        while (-not $job.WaitForExit([int]([math]::Max(200, [math]::Min($HeartbeatSeconds * 1000, ($stopAt - (Get-Date)).TotalMilliseconds))))) {
            $holder = Read-Lock $path
            if ($holder -and $holder.Unreadable) { Write-Debug 'the lock file is held open by another program: this beat is skipped' }   # unreadable is not gone
            elseif (-not $holder -or $holder.Owner -ne $id) { $state = 'lock-lost'; break }                 # cleared (and perhaps re-taken): not ours any more
            else { try { (Get-Item -LiteralPath $path).LastWriteTime = Get-Date } catch { Write-Debug "missed heartbeat: $($_.Exception.Message)" } }   # a missed beat only makes the lock look older
            if ((Get-Date) -ge $stopAt) { $state = 'timeout'; break }
        }
        if ($state -eq 'ran') { $job.WaitForExit(); $code = $job.ExitCode; $ended = $true }
        else {
            if ($group -ne [IntPtr]::Zero) { [void][LockToolJob]::Kill($group) }
            try { $job.Kill($true) } catch { Write-Debug "job already gone: $($_.Exception.Message)" }      # normally it went with the job object
            [void]$job.WaitForExit(10000)
            if ($state -eq 'timeout') { $code = 124; [Console]::Error.WriteLine("JOB TIMED OUT after $TimeoutMinutes min and was stopped with everything it started. Find the cause (log, screenshot) before you retry.") }
            else { $code = 5; [Console]::Error.WriteLine("LOCK LOST: $(Split-Path $path -Leaf) was cleared while this job ran, so the job was stopped. Ask project-lead before you run it again.") }
        }
    } finally {
        if ($state -eq 'ran' -and -not $ended) {          # an unexpected error or Ctrl+C on the way: the job must not go on without its lock
            if ($group -ne [IntPtr]::Zero) { [void][LockToolJob]::Kill($group) }
            if ($job) { try { $job.Kill($true) } catch { Write-Debug "job already gone: $($_.Exception.Message)" } }
        }
        # Only a file that still carries this run's own token is removed, so a new holder's lock is safe in every state.
        $result = Unlock-OwnLock $path $id
        if ($result -ne 'released' -and $state -ne 'lock-lost') {
            [Console]::Error.WriteLine("warning: this run could not release $(Split-Path $path -Leaf) ($result). -Status will show it as TOOL GONE; project-lead clears it.")
        }
        if ($ended -and $group -ne [IntPtr]::Zero) { [void][LockToolJob]::LetLive($group) }
    }
    [Console]::Error.WriteLine("lock.ps1: state=$state exit=$code")
    exit $code
}

# ---------------------------------------------------------------------------------------------------------------
# -SelfTest: proves every guarantee above against a throw-away folder. Run it after any change to this file.
# ---------------------------------------------------------------------------------------------------------------
$pwsh = (Get-Process -Id $PID).Path
$dir = Join-Path ([IO.Path]::GetTempPath()) ("lock selftest $([char]0x15F)$([char]0x11F) " + [guid]::NewGuid().ToString('N'))   # spaces and non-ASCII letters on purpose
New-Item -ItemType Directory $dir | Out-Null
$script:fails = 0
function Check([string]$What, [bool]$Ok) { if ($Ok) { "ok    $What" } else { "FAIL  $What"; $script:fails++ } }
function Invoke-Self([string[]]$A) {
    $out = & $pwsh -NoProfile -File $PSCommandPath @A 2>&1
    [pscustomobject]@{ Code = $LASTEXITCODE; Out = ($out | Out-String) }
}
function Invoke-SelfAsync([string[]]$A) {
    $psi = [Diagnostics.ProcessStartInfo]::new($pwsh)
    foreach ($a in @('-NoProfile', '-File', $PSCommandPath) + $A) { $psi.ArgumentList.Add($a) }
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($psi)
    $null = $p.StandardOutput.ReadToEndAsync(); $null = $p.StandardError.ReadToEndAsync()
    $p
}
function Wait-For([scriptblock]$Until, [int]$Seconds = 15) {
    $end = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $end) { if (& $Until) { return $true }; Start-Sleep -Milliseconds 150 }
    $false
}
function Get-Marked([string]$Mark) { @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -and $_.CommandLine.Contains($Mark) -and $_.ProcessId -ne $PID }) }
try {
    $lock = Join-Path $dir 'emulator-5554.lock'
    $a = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'emulator-5554', '-Task', 'first owner'
    $tok = if ($a.Out -match 'TOKEN=(\w+)') { $Matches[1] }
    Check 'acquire creates the lock and prints a token (folder with spaces and non-ASCII letters)' ($a.Code -eq 0 -and $tok -and (Test-Path -LiteralPath $lock))
    Check 'first line of the lock is the task label' ((Get-Content -LiteralPath $lock -TotalCount 1) -eq 'first owner')
    $b = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'emulator-5554', '-Task', 'second owner'
    Check 'a second acquire is refused with exit 3 and leaves the lock alone' ($b.Code -eq 3 -and (Get-Content -LiteralPath $lock -TotalCount 1) -eq 'first owner')
    $c = Invoke-Self '-Release', '-Folder', $dir, '-Name', 'emulator-5554', '-Token', 'not-the-token'
    Check 'release with a wrong token is refused with exit 4 and deletes nothing' ($c.Code -eq 4 -and (Test-Path -LiteralPath $lock))
    $c2 = Invoke-Self '-Release', '-Folder', $dir, '-Name', 'emulator-5554'
    Check 'release without a token is refused with exit 4' ($c2.Code -eq 4 -and (Test-Path -LiteralPath $lock))
    $d = Invoke-Self '-Release', '-Folder', $dir, '-Name', 'emulator-5554', '-Token', $tok
    Check 'release with the right token removes the lock' ($d.Code -eq 0 -and -not (Test-Path -LiteralPath $lock))

    $legacy = Join-Path $dir 'app-build.lock'
    Set-Content -LiteralPath $legacy -Value 'made by an older script'
    $marker = Join-Path $dir 'job-ran.txt'
    $e = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', "Set-Content -LiteralPath '$marker' -Value ran"
    Check 'run against a busy lock exits 3, does NOT run the job, keeps the other lock' ($e.Code -eq 3 -and -not (Test-Path -LiteralPath $marker) -and (Test-Path -LiteralPath $legacy) -and $e.Out -match 'state=busy exit=3')
    $f = Invoke-Self '-Release', '-Folder', $dir, '-Name', 'app-build', '-Token', 'anything'
    Check 'a lock made by another script cannot be released by this tool' ($f.Code -eq 4 -and (Test-Path -LiteralPath $legacy))
    $g = Invoke-Self '-Clear', '-Folder', $dir, '-Name', 'app-build'
    Check 'clear without a reason is refused' ($g.Code -ne 0 -and (Test-Path -LiteralPath $legacy))
    $g2 = Invoke-Self '-Clear', '-Folder', $dir, '-Name', 'app-build', '-Reason', 'owner agent ended, no build process left'
    Check 'clear with a reason removes the stale lock' ($g2.Code -eq 0 -and -not (Test-Path -LiteralPath $legacy))

    $h = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', "Set-Content -LiteralPath '$marker' -Value ran"
    Check 'run takes the lock, runs the job and releases' ($h.Code -eq 0 -and (Test-Path -LiteralPath $marker) -and -not (Test-Path -LiteralPath $legacy) -and $h.Out -match 'state=ran exit=0')
    $i = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', 'cmd /c exit 7'
    Check 'run returns the job''s own exit code and still releases' ($i.Code -eq 7 -and -not (Test-Path -LiteralPath $legacy))
    $i2 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', 'Get-Item C:\no\such\path -ErrorAction Stop'
    Check 'a failing cmdlet gives a non-zero exit code and still releases' ($i2.Code -ne 0 -and -not (Test-Path -LiteralPath $legacy))
    $i3 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', 'cmd /c exit 0; Get-Item C:\no\such\path'
    Check 'a failing last cmdlet after a successful program is not hidden' ($i3.Code -ne 0)
    $i4 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', 'cmd /c exit 6; Write-Output done'
    Check 'a failing program followed by a successful cmdlet is not hidden' ($i4.Code -eq 6)
    $i5 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', 'cmd /c exit 6; cmd /c exit 0'
    $i6 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'build', '-Command', 'cmd /c exit 6 && cmd /c exit 0'
    Check 'the code is the last step''s: "a; b" hides a failing a (as the header says), "a && b" brings it back' ($i5.Code -eq 0 -and $i6.Code -eq 6)

    $sw = [Diagnostics.Stopwatch]::StartNew()
    $j = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'slow', '-TimeoutMinutes', '0.03', '-HeartbeatSeconds', '1', '-Command', 'Start-Sleep 40'
    Check 'a job over its time limit is stopped with exit 124 and the lock is released' ($j.Code -eq 124 -and $sw.Elapsed.TotalSeconds -lt 25 -and -not (Test-Path -LiteralPath $legacy) -and $j.Out -match 'state=timeout')
    $j0 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'slow', '-TimeoutMinutes', '0', '-Command', 'Write-Output hi'
    Check 'a time limit of zero is refused before anything runs' ($j0.Code -eq 1 -and -not (Test-Path -LiteralPath $legacy))

    Set-Content -LiteralPath $legacy -Value 'short holder'
    $waiter = Invoke-SelfAsync '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'waiter', '-WaitMinutes', '0.5', '-RetrySeconds', '1', '-Command', "Set-Content -LiteralPath '$marker.2' -Value ran"
    Start-Sleep -Seconds 2
    Remove-Item -LiteralPath $legacy -Force          # the test's own stand-in holder lets go
    $waiter.WaitForExit()
    Check 'a waiter gets the lock once it is free and then runs' ($waiter.ExitCode -eq 0 -and (Test-Path -LiteralPath "$marker.2"))
    Set-Content -LiteralPath $legacy -Value 'long holder'
    $k = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'waiter', '-WaitMinutes', '0.03', '-RetrySeconds', '1', '-Command', "Set-Content -LiteralPath '$marker.3' -Value ran"
    Check 'a wait that runs out exits 3 without running the job' ($k.Code -eq 3 -and -not (Test-Path -LiteralPath "$marker.3") -and (Test-Path -LiteralPath $legacy))
    Remove-Item -LiteralPath $legacy -Force

    $beat = Invoke-SelfAsync '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'heartbeat', '-HeartbeatSeconds', '1', '-Command', 'Start-Sleep 5'
    $null = Wait-For { Test-Path -LiteralPath $legacy }
    (Get-Item -LiteralPath $legacy).LastWriteTime = (Get-Date).AddMinutes(-10)
    Start-Sleep -Seconds 3
    $fresh = (Test-Path -LiteralPath $legacy) -and (((Get-Date) - (Get-Item -LiteralPath $legacy).LastWriteTime).TotalSeconds -lt 30)
    $beat.WaitForExit()
    Check 'a running job keeps its lock fresh (heartbeat)' $fresh

    # The lead clears a running job's lock and another holder takes it: the old job stops and leaves the new lock alone.
    $old = Invoke-SelfAsync '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'old owner', '-HeartbeatSeconds', '1', '-Command', 'Start-Sleep 60'
    $null = Wait-For { Test-Path -LiteralPath $legacy }
    $null = Invoke-Self '-Clear', '-Folder', $dir, '-Name', 'app-build', '-Reason', 'self-test: lead clears a running lock'
    $new = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'app-build', '-Task', 'new owner'
    $newTok = if ($new.Out -match 'TOKEN=(\w+)') { $Matches[1] }
    (Get-Item -LiteralPath $legacy).LastWriteTime = (Get-Date).AddMinutes(-50)
    $stopped = $old.WaitForExit(15000)
    $untouched = ((Get-Date) - (Get-Item -LiteralPath $legacy).LastWriteTime).TotalMinutes -gt 40
    Check 'a job whose lock was cleared stops with exit 5 and does not touch the new holder''s lock' ($stopped -and $old.ExitCode -eq 5 -and $untouched -and (Get-Content -LiteralPath $legacy -TotalCount 1) -eq 'new owner')
    $null = Invoke-Self '-Release', '-Folder', $dir, '-Name', 'app-build', '-Token', $newTok

    # The tool itself is killed (a harness timeout): its job dies with it and the leftover lock says so.
    $doomed = Invoke-SelfAsync '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'doomed', '-Command', 'Start-Sleep 97532'
    $null = Wait-For { (Test-Path -LiteralPath $legacy) -and (Get-Marked 'Start-Sleep 97532').Count -ge 2 }
    Stop-Process -Id $doomed.Id -Force
    $orphanGone = Wait-For { (Get-Marked 'Start-Sleep 97532').Count -eq 0 } 10
    $st = Invoke-Self '-Status', '-Folder', $dir
    Check 'when the tool is killed its job is stopped too, and -Status reports the leftover lock as TOOL GONE' ($orphanGone -and $st.Out -match 'app-build\.lock.*TOOL GONE')
    $null = Invoke-Self '-Clear', '-Folder', $dir, '-Name', 'app-build', '-Reason', 'self-test: tool process was killed'

    # A leftover -Run lock whose PID now belongs to a process this user may not inspect (PID 4 is the Windows System process).
    $ghost = Join-Path $dir 'ghost-build.lock'
    [IO.File]::WriteAllText($ghost, "ghost run`nowner=abc`nmode=run`nsince=x`nhost=$env:COMPUTERNAME`ntoolpid=4`ntoolstart=123`n")
    $q = Invoke-Self '-Status', '-Folder', $dir
    $q2 = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'ghost-build', '-Task', 'next owner'
    $q3 = Invoke-Self '-Clear', '-Folder', $dir, '-Name', 'ghost-build', '-Reason', 'self-test: the tool process is gone'
    Check 'a leftover lock whose PID now belongs to a system process is listed as TOOL GONE, refused with exit 3, and can be cleared' ($q.Code -eq 0 -and $q.Out -match 'ghost-build\.lock.*TOOL GONE' -and $q2.Code -eq 3 -and $q2.Out -match 'LOCK NOT ACQUIRED' -and $q3.Code -eq 0 -and -not (Test-Path -LiteralPath $ghost))

    # Another program holds the lock file open for a moment (a backup or sync tool): the job goes on and the lock is released at the end.
    $script:grip = $null
    $gripped = Invoke-SelfAsync '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'gripped', '-HeartbeatSeconds', '1', '-Command', 'Start-Sleep 7'
    $null = Wait-For { Test-Path -LiteralPath $legacy }
    $null = Wait-For { try { $script:grip = [IO.File]::Open($legacy, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None); $true } catch { $false } } 5
    Start-Sleep -Milliseconds 2500
    if ($script:grip) { $script:grip.Dispose() }
    $grippedDone = $gripped.WaitForExit(30000)
    Check 'a lock file held open by another program for a moment neither stops the job nor leaves the lock behind' ([bool]$script:grip -and $grippedDone -and $gripped.ExitCode -eq 0 -and -not (Test-Path -LiteralPath $legacy))

    $racers = 1..8 | ForEach-Object { Invoke-SelfAsync '-Acquire', '-Folder', $dir, '-Name', 'race', '-Task', "racer $_" }
    $racers | ForEach-Object { $_.WaitForExit() }
    Check 'eight simultaneous acquires: exactly one wins' (@($racers | Where-Object { $_.ExitCode -eq 0 }).Count -eq 1 -and @($racers | Where-Object { $_.ExitCode -eq 3 }).Count -eq 7)

    $l = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', '10.0.0.5:5555', '-Task', 'wifi device'
    Check 'a serial with characters a file name cannot hold maps to one fixed name' ($l.Code -eq 0 -and (Test-Path -LiteralPath (Join-Path $dir '10.0.0.5_5555.lock')))
    $m = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'task-login', '-Task', 'session A: login screen'
    $m2 = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'task-login.claim', '-Task', 'session B: login screen'
    $m3 = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'task-login', '-Kind', 'claim', '-Task', 'session C: login screen'
    Check 'a task claim is taken once, however the name is spelled' ($m.Code -eq 0 -and $m2.Code -eq 3 -and $m3.Code -eq 3 -and (Test-Path -LiteralPath (Join-Path $dir 'task-login.claim')) -and -not (Test-Path -LiteralPath (Join-Path $dir 'task-login.lock')))
    $m4 = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'task-login.claim', '-Kind', 'lock', '-Task', 'mismatch'
    Check 'a name and a kind that disagree are an error' ($m4.Code -eq 1 -and -not (Test-Path -LiteralPath (Join-Path $dir 'task-login.lock')))
    $m5 = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'task-other', '-Kind', 'lock', '-Task', 'mismatch'
    $m6 = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'emulator-5556', '-Kind', 'claim', '-Task', 'mismatch'
    $m7 = Invoke-Self '-Acquire', '-Folder', $dir, '-Name', 'task-other.lock', '-Task', 'mismatch'
    Check 'a task- name is always a claim, and only a task- name is a claim' ($m5.Code -eq 1 -and $m6.Code -eq 1 -and $m7.Code -eq 1 -and -not (Test-Path -LiteralPath (Join-Path $dir 'task-other.lock')) -and -not (Test-Path -LiteralPath (Join-Path $dir 'emulator-5556.claim')))

    (Get-Item -LiteralPath (Join-Path $dir 'race.lock')).LastWriteTime = (Get-Date).AddMinutes(-50)
    $n = Invoke-Self '-Status', '-Folder', $dir
    Check 'status lists locks and claims and flags a stale lock' ($n.Code -eq 0 -and $n.Out -match 'race\.lock.*STALE' -and $n.Out -match 'task-login\.claim' -and $n.Out -notmatch 'task-login\.claim.*STALE')

    $missing = Join-Path $dir 'no-such-folder'
    $o = Invoke-Self '-Acquire', '-Folder', $missing, '-Name', 'x', '-Task', 'typo'
    Check 'a mistyped folder is an error and is not created' ($o.Code -ne 0 -and -not (Test-Path -LiteralPath $missing))

    $bash = try { Get-GitBash } catch { $null }
    if ($bash) {
        $p = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'bash job', '-Shell', 'bash', '-Command', 'echo from-bash && exit 9'
        Check 'a bash job runs and its exit code comes back' ($p.Code -eq 9 -and $p.Out -match 'from-bash' -and -not (Test-Path -LiteralPath $legacy))
        $p2 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'bash pipe', '-Shell', 'bash', '-Command', '(echo building; exit 7) | cat'
        Check 'a failing stage of a bash pipeline is not hidden by the pipe' ($p2.Code -eq 7)
        $sw.Restart()
        $p3 = Invoke-Self '-Run', '-Folder', $dir, '-Name', 'app-build', '-Task', 'bash slow pipe', '-Shell', 'bash', '-TimeoutMinutes', '0.03', '-HeartbeatSeconds', '1', '-Command', '(sleep 97531; echo x) | cat'
        $none = Wait-For { (Get-Marked 'sleep 97531').Count -eq 0 } 10
        Check 'a timed-out bash pipeline leaves no process behind' ($p3.Code -eq 124 -and $sw.Elapsed.TotalSeconds -lt 30 -and $none -and -not (Test-Path -LiteralPath $legacy))
    } else { 'skip  bash jobs (Git Bash not found)' }
} finally {
    foreach ($mark in 'Start-Sleep 97532', 'sleep 97531') { Get-Marked $mark | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
}
if ($script:fails) { "SELF-TEST FAILED: $($script:fails) check(s)"; exit 1 }
'SELF-TEST PASSED'
exit 0
