# PreToolUse guard for the Bash and PowerShell tools (~/.claude/rules/builds-and-locks.md: Shared Test Device Lock, One lock tool, Build memory).
# It reads the tool call as JSON on stdin and prints a "deny" decision, or nothing (normal permission flow).
#
# For every caller it denies:
#   - a device-directed adb command without  -s <serial>  (or ANDROID_SERIAL in that command's environment; adb
#     ignores ANDROID_SERIAL when -d or -e is given, so those name no device);
#   - a Gradle task that installs to or runs on every connected device (install*, uninstall*, connected*,
#     deviceCheck, baseline-profile generation) without ANDROID_SERIAL in that command's environment;
#   - a serial, or an adb command, that cannot be read from the command itself (an unset variable, a command
#     substitution);
#   - a Gradle command that builds, lints, tests, cleans or installs outside the build lock: it must stand inside the
#     -Command of "lock.ps1 -Run ... -Name <project>-build", or in a command that itself takes that lock with
#     -Acquire (the lead's home-coming). A task claim or a device lock is not the build lock. Free: tasks that only
#     report (help, tasks, dependencies, --version, --status), a dry run, "gradlew" as a file name (cp, ls, cat)
#     and a session in the temp folder that stays there. Not seen: a build started from a script file, other build tools.
# A command that names no device reaches whichever device is connected, including the owner's own phone.
#
# For a sub-agent (its calls carry agent_id; the main session's do not) it also denies:
#   - anything but reading on a physical device, which counts as the owner's own: installs, pushes, Gradle
#     device tasks, and every device-side command outside a short read-only list (logs, screenshots, pulled files).
#     Physical = every serial that is not emulator-NNNN or a local address (127.0.0.1, localhost, 10.0.2.x); an
#     emulator reached over another address counts as physical, and so does a transport id (-t);
#   - stopping every build daemon on the machine: gradlew --stop, killing Java / Gradle / Kotlin by name, or killing
#     a computed list of processes in a command that selects them (jps, Get-Process java, grep gradle ...).
#     Killing by a written process id, or another program by its name, passes.
# The main session (project-lead) is not held by these two; the written rule is its guide.
#
# It is a backstop for the habitual mistake, not a wall. Out of its sight, where the written rule still applies:
#   - commands hidden in script files, python -c, flutter, react-native, fastboot, pwsh -EncodedCommand;
#   - a serial exported inside a ( subshell ) is taken as set for the rest of the line;
#   - [Environment]::SetEnvironmentVariable is not read as naming a device: write  $env:ANDROID_SERIAL = '...';
#   - it is started for every Bash and PowerShell command (one handler, no "if" filter), but judges only those that
#     mention adb or gradle (for a sub-agent also a kill tool); any other spelling passes;
#   - a command longer than 200 000 characters is not judged;
#   - a side session is a main session to this guard: nothing in a tool call tells them apart.
# It fails open: a call it cannot read or parse gets no decision.
# Tests: pwsh -NoProfile -File ~/.claude/hooks/guard.tests.ps1   (run them after any change here)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture   # tr-TR would break (?i) on I/i

function Send-Deny([string]$Reason) {
    [ordered]@{ hookSpecificOutput = [ordered]@{ hookEventName = 'PreToolUse'; permissionDecision = 'deny'; permissionDecisionReason = $Reason } } |
        ConvertTo-Json -Compress -Depth 4 -EscapeHandling EscapeNonAscii
    exit 0
}

$call = $null
try {
    try { [Console]::InputEncoding = [Text.UTF8Encoding]::new($false) } catch { $call = $null }   # a redirected stdin may refuse it; the default still reads ASCII commands
    $call = [Console]::In.ReadToEnd() | ConvertFrom-Json
} catch { exit 0 }
if (-not $call) { exit 0 }

try {
    $tool = [string]$call.tool_name
    if ($tool -ne 'Bash' -and $tool -ne 'PowerShell') { exit 0 }
    $commandText = [string]$call.tool_input.command
    $helper = [bool]([string]$call.agent_id)               # a sub-agent's call carries agent_id; the main session's does not
    $watch = if ($helper) { 'adb|gradle|kill|stop-process|spps|wmic|terminate|remove-ciminstance' } else { 'adb|gradle' }
    if (-not $commandText -or $commandText.Length -gt 200000 -or $commandText -notmatch $watch) { exit 0 }
    $topFlavor = if ($tool -eq 'PowerShell') { 'ps' } else { 'bash' }
    # The build lock (rules: builds-and-locks.md, "One lock tool"): a Gradle command that builds, lints, tests or installs runs through
    # the lock tool's -Run in that same command. A project under the temp folder (a throw-away one) is free.
    # Covered: (1) inside the -Command of "lock.ps1 -Run ... -Name <project>-build" (the child state carries UnderLock);
    # (2) anywhere in a command that itself takes the build lock with -Acquire (the lead's home-coming: take the lock,
    # bring the copy home, compile, release). A task claim or a device lock is not the build lock: the name ends in -build.
    $buildName = '-Name\s+["'']?[^\s"'']*-build["'']?(\s|$)'
    $between = '(?:(?!lock\.ps1)[\s\S])*?'
    $acquiredBuildLock = $commandText -match "lock\.ps1$between\s-Acquire(\s|`$)$between$buildName" -or $commandText -match "lock\.ps1$between$buildName$between-Acquire(\s|`$)"
    $gradleRunners = '&', '.', 'timeout', 'nohup', 'nice', 'sudo', 'xargs', 'env', 'command', 'exec', 'winpty', 'call', 'time', 'stdbuf', 'bash', 'sh', 'cmd', 'java', 'start-process', 'saps', 'start'      # words that run the Gradle named after them; after any other word (cp, ls, cat ...) "gradlew" is a file name; find runs it only after -exec
    $lockVars = @([regex]::Matches($commandText, '(?m)(?:^|[\s;(])\$?([A-Za-z_]\w*)\s*=\s*["''][^"''\r\n]*lock\.ps1["'']') | ForEach-Object { $_.Groups[1].Value })      # L='pwsh -File .../lock.ps1'   $tool = "$HOME\.claude\tools\lock.ps1"
    $standsIn = [string]$call.cwd
    if ($standsIn -match '^/([A-Za-z])(/.*)?$') { $standsIn = $Matches[1].ToUpperInvariant() + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
    $inTemp = $false
    $tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
    function Test-UnderTemp([string]$Path) {
        if ($Path -match '^/([A-Za-z])(/.*)?$') { $Path = $Matches[1].ToUpperInvariant() + ':' + $(if ($Matches[2]) { $Matches[2] } else { '/' }) }
        try { ([IO.Path]::GetFullPath($Path).TrimEnd('\') + '\').StartsWith($tempBase, [StringComparison]::OrdinalIgnoreCase) } catch { $false }
    }
    if ($standsIn) { $inTemp = Test-UnderTemp $standsIn }
    if ($inTemp) {      # a session that stands in the temp folder (its scratch folder) but goes to a real project for the build is not free
        foreach ($found in [regex]::Matches($commandText, '(?i)(?:^|[\s;&|(])(?:cd|chdir|pushd|set-location|sl|-p|--project-dir|-C)\s+["'']?((?:/[a-z]/|[a-z]:[\\/])[^\s"'';&|)]*)')) { if (-not (Test-UnderTemp $found.Groups[1].Value)) { $inTemp = $false } }
    }
    $gradleReportTask = '^(help|tasks|projects|properties|dependencies|dependencyInsight|buildEnvironment|javaToolchains|components|model|outgoingVariants|resolvableConfigurations|signingReport|sourceSets|androidDependencies|kotlinDslAccessorsReport|dependencyUpdates|wrapper|init)$'      # tasks that only report or set up: no build, so no lock

    $how = if ($topFlavor -eq 'ps') { "In PowerShell: `$env:ANDROID_SERIAL = 'emulator-5554'; .\gradlew.bat <task>   (a plain `$ANDROID_SERIAL variable or 'set' is not seen by Gradle)." }
    else { "In Bash: ANDROID_SERIAL=emulator-5554 ./gradlew <task>   in front of the same command, or 'export ANDROID_SERIAL=...' before it (a plain 'ANDROID_SERIAL=...;' line is not seen by Gradle)." }
    $msg = @{
        AdbMissing      = "Blocked by the owner's device guard (rules: builds-and-locks.md): this adb command names no device, so it reaches whichever device is connected, including the owner's own phone. Add -s <serial> with the exact serial of the device whose lock you hold (see 'adb devices'); -d and -e are not names."
        AdbVariable     = "Blocked by the owner's device guard (rules: builds-and-locks.md): the guard cannot read which device this adb command reaches. Write the command and the serial literally (adb -s <serial> ...), or assign the variable in the same command (shell variables do not survive between tool calls, so an unset one names no device)."
        GradleMissing   = "Blocked by the owner's device guard (rules: builds-and-locks.md): this Gradle task installs to or runs on every connected device, including the owner's own phone, and stops other agents' test runs. Name the device you locked. $how"
        GradleVariable  = "Blocked by the owner's device guard (rules: builds-and-locks.md): the guard cannot read which device this Gradle task reaches. Write the serial literally. $how"
        GradleShort     = " The guard reads '{0}' as a shortened install or connected-test task; if it stands for a task that touches no device, write that task's full name."
        PhoneWrite      = "Blocked by the owner's device guard (rules: builds-and-locks.md): '{0}' is a physical device, which counts as the owner's own. A sub-agent only reads from it (logs, pulled files, a screenshot with: adb -s <serial> exec-out screencap -p > shot.png); installing, changing, tapping or testing there is project-lead's. Use the emulator you locked, or return this step to project-lead."
        PhoneUnreadable = "Blocked by the owner's device guard (rules: builds-and-locks.md): the guard cannot read what this command does on the physical device '{0}', which counts as the owner's own. Write the device-side command literally (no variable as the command word, no command substitution), or return this step to project-lead."
        PhoneTransport  = "Blocked by the owner's device guard (rules: builds-and-locks.md): a transport id (-t) does not tell the guard which device this is, and a sub-agent only reads from a physical device. Name the device with -s <serial>."
        BuildLock       = "Blocked by the owner's build guard (rules: builds-and-locks.md, One lock tool): this Gradle command builds, lints, tests or installs without the shared build lock, so it can run beside another agent's build: two at once exhaust this PC's memory and break each other's output. Run it through the lock tool in ONE step: pwsh -NoProfile -File ~/.claude/tools/lock.ps1 -Run -Folder <the project's shared lock folder> -Name <project>-build -Task ""<what you do>"" -Command '<this command>'. Taking that lock with -Acquire and releasing it with -Release inside this same command counts too. The lock's name ends in -build: a task claim or a device lock is not the build lock. A second build after the -Command, a lock file made by hand, or a lock taken in an earlier call does not count. Tasks that only report (help, tasks, dependencies, --version) need no lock. If this command does go through the lock tool: write the path of lock.ps1 and the -Name literally, not in a variable the guard cannot read (correcting that is not re-wording). Otherwise do not re-word the command to get past this."
        StopAll         = "Blocked by the owner's guard (rules: builds-and-locks.md): this stops every build daemon or Java process on this PC, including other agents' running builds. Only project-lead does that, holding the build lock while no other build or test runs. Stop a process you started yourself by its written process id, or return this step to project-lead."
    }

    $adbDeviceCommand = '^(install|install-multiple|install-multi-package|uninstall|shell|exec-out|exec-in|push|pull|sync|logcat|lolcat|longcat|bugreport|reboot|reboot-bootloader|root|unroot|remount|sideload|emu|forward|reverse|tcpip|usb|jdwp|reconnect|get-state|get-serialno|get-devpath|backup|restore|disable-verity|enable-verity|attach|detach|wait-for-[\w-]+)$'
    $textOnly = 'echo', 'printf', 'print', 'grep', 'egrep', 'fgrep', 'rg', 'ag', 'ack', 'git', 'gh', 'write-host', 'write-output', 'write-error', 'write-warning', 'write-verbose', 'select-string', 'sls', 'findstr'
    $filters = 'grep', 'egrep', 'fgrep', 'rg', 'ag', 'ack', 'select-string', 'sls', 'findstr'
    $selectors = $filters + @('pgrep', 'pidof', 'pkill', 'killall', 'tskill', 'taskkill', 'awk', 'sed', 'cut', 'sort', 'head', 'tail', 'xargs', 'ps', 'jps', 'tasklist', 'wmic', 'get-process', 'gps', 'get-ciminstance', 'gcim', 'get-wmiobject', 'gwmi', 'where-object', 'where', 'foreach-object', 'stop-process', 'spps', 'kill')      # commands that list, filter or stop processes: "gradle" after one of them is a process name, not a Gradle call
    $shells = 'bash', 'sh', 'zsh', 'dash', 'ksh', 'ash', 'wsl', 'pwsh', 'powershell', 'cmd'
    $gradleValueOptions = '--task', '-x', '--exclude-task', '--tests', '-p', '--project-dir', '-b', '--build-file', '-c', '--settings-file', '-I', '--init-script', '-g', '--gradle-user-home', '--project-cache-dir', '--console', '--warning-mode', '--max-workers', '--priority', '--include-build', '--configuration', '--dependency', '--group',
        '-P', '--project-prop', '-D', '--system-prop', '--property', '--variant', '--gradle-version', '--distribution-type', '--gradle-distribution-url', '--write-verification-metadata', '-M', '-F', '--dependency-verification', '--configuration-cache-problems', '--type', '--dsl'
    $commandOption = '^-(c|co|com|comm|comma|comman|command)$'
    $variableWord = '^[\$%]\{?(?:env:)?([A-Za-z_]\w*)\}?%?(?:\.[A-Za-z_]\w*)*$'      # $adb   ${ADB}   $env:ADB   %ADB%   $adb.Source
    # device-side commands that only read (a sub-agent on a physical device); commands with their own rule are in Test-DeviceCommandRead
    $deviceRead = 'getprop', 'ls', 'cd', 'cat', 'stat', 'df', 'du', 'ps', 'uptime', 'id', 'whoami', 'uname', 'echo', 'grep', 'egrep', 'head', 'tail', 'wc', 'cut', 'tr', 'getenforce', 'netstat', 'printenv', 'which', 'file', 'md5sum', 'sha1sum', 'sha256sum', 'readlink', 'realpath', 'basename', 'dirname', 'true', 'pidof', 'pgrep'
    $packageRead = 'list', 'path', 'dump', 'resolve-activity', 'has-feature'
    $logcatChange = '^(-c|--clear|-G|--buffer-size(=.*)?|-f|--file(=.*)?|-P|--prune(=.*)?)$'
    $killTools = 'kill', 'pkill', 'killall', 'taskkill', 'tskill', 'stop-process', 'spps', 'wmic', 'invoke-cimmethod', 'remove-ciminstance'
    $javaName = '(^|[^a-z])javaw?([^a-z]|$)|gradle|kotlin'                            # the Java family as a process name
    $javaWord = "$javaName|(^|[^a-z])jps([^a-z]|$)"                                   # ... or in a command or filter that selects such processes
    $pending = [Collections.Generic.Queue[object]]::new()     # command texts still to judge: the tool call itself, then -c '...' strings, $(...) and here-documents fed to a shell

    function Get-Leaf([string]$Text) { (($Text -split '[\\/]')[-1] -replace '\.(exe|cmd|bat|ps1)$', '').ToLowerInvariant() }
    function Get-LeafTool([string]$Leaf) {
        if ($Leaf -eq 'adb') { return 'adb' }
        if ($Leaf -eq 'gradle' -or $Leaf -eq 'gradlew' -or $Leaf -match '^gradle-(wrapper|launcher)[\w.-]*\.jar$') { return 'gradle' }     # java -jar gradle/wrapper/gradle-wrapper.jar <task>
        $null
    }
    function Get-ValueTool([string]$Text) {
        if ($Text -match '(^|[\s\\/''"(])adb(\.exe)?($|[\s''")])') { return 'adb' }
        if ($Text -match '(^|[\s\\/''"(])gradlew?(\.bat|\.cmd)?($|[\s''")])') { return 'gradle' }
        $null
    }
    function Find-Text($Texts, [string]$Pattern) {
        for ($f = 0; $f -lt $Texts.Count; $f++) { if ([string]$Texts[$f] -match $Pattern) { return $f } }
        -1
    }
    function Get-FreshState($Vars, $Serial) { @{ Vars = $Vars; EnvSerial = $Serial; Prefix = $null; Kills = [Collections.Generic.List[object]]::new(); Java = $false; UnderLock = $false } }
    function Copy-State($State, $Serial) { $copy = Get-FreshState $State.Vars.Clone() $(if ($Serial) { $Serial } else { $State.EnvSerial }); $copy.UnderLock = [bool]$State.UnderLock; $copy }      # what runs inside a locked -Command stays under that lock
    # A value "names a device" only when it can be read here: plain text, or variables assigned in this same command.
    # Choices: every value it can stand for (a loop variable stands for each item of its list).
    function Expand-Text([string]$Text, $State, [string]$Name, [string]$Item, $Seen) {      # variables filled in; $Name (a loop variable) is given the value $Item
        [regex]::Replace($Text, '\$\{?(?:env:)?([A-Za-z_]\w*)\}?|%([A-Za-z_]\w*)%', {
                param($m)
                $found = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
                if ($Name -and $found -eq $Name) { return $Item }
                if ($State.Vars.ContainsKey($found) -and $State.Vars[$found].Literal) { return [string]$State.Vars[$found].Value }
                $Seen.Unknown = $true
                $m.Value
            })
    }
    function Get-LoopName([string]$Text, $State) {         # the loop variables a word uses (each stands for every item of its list)
        @([regex]::Matches($Text, '\$\{?(?:env:)?([A-Za-z_]\w*)\}?') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique | Where-Object { $State.Vars.ContainsKey($_) -and $State.Vars[$_].Items })
    }
    function Resolve-Value($Token, $State) {
        $text = [string]$Token.Text
        if ($Token.Opaque) { return @{ Value = $text; Literal = $false; Choices = @($text) } }
        $seen = @{ Unknown = $false }
        $resolved = Expand-Text -Text $text -State $State -Name '' -Item '' -Seen $seen
        $choices = @($resolved)
        $loops = @(Get-LoopName $text $State)
        if ($loops.Count -eq 1) { $choices = @($State.Vars[$loops[0]].Items | ForEach-Object { Expand-Text -Text $text -State $State -Name $loops[0] -Item ([string]$_) -Seen @{ Unknown = $false } }) }
        elseif ($loops.Count -gt 1) { $seen.Unknown = $true }                                    # two loop variables in one word are not followed
        @{ Value = $resolved; Literal = (-not $seen.Unknown -and $resolved -notmatch '[\$`%]' -and $resolved.Trim().Length -gt 0); Choices = $choices }
    }
    # A word that travels to the device shell. Variables assigned in this command are filled in; any other $name is left
    # as text (the device shell, or nothing, fills it in, and the device-side command word is checked anyway).
    # Only a command substitution makes it unreadable. A lone $ or % is ordinary text (date +%s, grep 'x$').
    function Resolve-DeviceWord($Token, $State, [string]$Flavor) {
        $text = [string]$Token.Text
        if ($Token.Opaque -or @(Get-LoopName $text $State).Count) { return @{ Value = $text; Literal = $false } }      # a loop variable: every item would be another command
        $pattern = if ($Flavor -eq 'cmd') { '%([A-Za-z_]\w*)%' } else { '\$\{(?:env:)?([A-Za-z_]\w*)\}|\$(?:env:)?([A-Za-z_]\w*)' }
        $resolved = [regex]::Replace($text, $pattern, {
                param($m)
                $name = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
                if ($State.Vars.ContainsKey($name) -and $State.Vars[$name].Literal) { return [string]$State.Vars[$name].Value }
                $m.Value
            })
        @{ Value = $resolved; Literal = ($resolved -notmatch '\$\(|`' -and $resolved.Trim().Length -gt 0) }
    }
    function Get-ToolKind($Token, $State) {
        $text = [string]$Token.Text
        if ($text -match $variableWord) {
            $name = $Matches[1]
            if ($State.Vars.ContainsKey($name)) {
                $known = $State.Vars[$name]
                if ($known.Tool) { return $known.Tool }
                $kind = Get-ValueTool ([string]$known.Value)
                if ($kind) { return $kind }
            }
            if ($name -match 'adb') { return 'adb' }
            if ($name -match 'gradle') { return 'gradle' }
            return $null
        }
        Get-LeafTool (Get-Leaf $text)
    }
    # ADB="adb -s emulator-5554": the words after the tool travel with the variable.
    function Get-CarriedWord($Token, $State) {
        $name = if ([string]$Token.Text -match $variableWord) { $Matches[1] } else { $null }
        if (-not $name -or -not $State.Vars.ContainsKey($name)) { return }
        $words = @(([string]$State.Vars[$name].Value) -split '\s+' | Where-Object { $_ })
        for ($w = 0; $w -lt $words.Count; $w++) {
            if (Get-LeafTool (Get-Leaf $words[$w])) {
                foreach ($piece in @($words | Select-Object -Skip ($w + 1))) { [pscustomobject]@{ Text = $piece; Quoted = $false; Opaque = $false } }
                return
            }
        }
    }
    # ARGS="-s emulator-5554 shell": an unquoted variable assigned in this command stands for its words.
    function Expand-Word($Argv, $State) {
        $list = [Collections.Generic.List[object]]::new()
        foreach ($token in $Argv) {
            $name = if (-not $token.Quoted -and -not $token.Opaque -and [string]$token.Text -match '^[\$@]\{?([A-Za-z_]\w*)\}?$') { $Matches[1] } else { $null }
            if ($name -and $State.Vars.ContainsKey($name) -and $State.Vars[$name].Literal -and -not $State.Vars[$name].Items) {
                foreach ($piece in ([string]$State.Vars[$name].Value -split '[\s,]+')) { if ($piece) { $list.Add([pscustomobject]@{ Text = $piece; Quoted = $false; Opaque = $false }) } }
            } else { $list.Add($token) }
        }
        , $list.ToArray()
    }
    function Get-DeviceTaskKind([string]$Task) {      # 'full', 'short' (a camel-case abbreviation Gradle expands) or nothing
        if ($Task -imatch '^install(dist|shadowdist|bootdist)$' -or $Task -imatch 'githooks?$') { return $null }
        if (($Task -imatch '^(un)?install\w+$') -or ($Task -imatch '^connected\w*$') -or ($Task -imatch '^devicecheck$') -or ($Task -imatch '^generate\w*baselineprofile$')) { return 'full' }
        if (($Task -cmatch '^(i|in|ins|inst|u|un|unin|uninst)[A-Z]\w*$') -or ($Task -cmatch '^c(o|on|onn)?([A-Z]\w*)?AT$') -or ($Task -cmatch '^c(o|on|onn)?C$')) { return 'short' }
        $null
    }
    function Get-FedShell($Tokens) {                  # the shell a here-document is fed to ('bash', 'ps', 'cmd'), or nothing
        if (-not $Tokens.Count -or (Get-Leaf ([string]$Tokens[0].Text)) -in $textOnly) { return $null }
        foreach ($token in $Tokens) {
            $leaf = Get-Leaf ([string]$token.Text)
            if ($leaf -in $shells) { return $(if ($leaf -in 'pwsh', 'powershell') { 'ps' } elseif ($leaf -eq 'cmd') { 'cmd' } else { 'bash' }) }
        }
        $null
    }

    function Find-Close([string]$T, [int]$Open) {      # index of the ')' that closes the '(' at $Open
        $depth = 0; $q = [char]0
        for ($j = $Open; $j -lt $T.Length; $j++) {
            $ch = $T[$j]
            if ($q -ne [char]0) { if ($ch -eq $q) { $q = [char]0 }; continue }
            if ($ch -eq '"' -or $ch -eq "'") { $q = $ch; continue }
            if ($ch -eq '(') { $depth++ } elseif ($ch -eq ')') { $depth--; if ($depth -eq 0) { return $j } }
        }
        $T.Length - 1
    }
    function Complete-Token($S) {
        if ($S.has) { $S.tokens.Add([pscustomobject]@{ Text = $S.sb.ToString(); Quoted = $S.quoted; Opaque = $S.opaque }); [void]$S.sb.Clear(); $S.quoted = $false; $S.opaque = $false; $S.has = $false }
    }
    function Complete-Segment($S) {
        Complete-Token $S
        if ($S.tokens.Count -or $S.nested.Count) {
            $S.segments.Add($S.tokens.ToArray()); $S.segmentNested.Add($S.nested.ToArray()); $S.tokens.Clear(); $S.nested.Clear()
        }
    }
    # One pass over a command line: quotes, comments, line continuations, redirections, here-documents and
    # command substitutions are understood well enough to find the simple commands and their words.
    # segments[n] holds the words of one simple command, segmentNested[n] the command texts found inside it.
    function Read-CommandText([string]$T, [string]$Flavor, $Ignore) {
        $ps = $Flavor -eq 'ps'
        $S = @{ sb = [Text.StringBuilder]::new(); quoted = $false; opaque = $false; has = $false; open = -1
            tokens = [Collections.Generic.List[object]]::new(); segments = [Collections.Generic.List[object]]::new(); heredocs = [Collections.Generic.List[object]]::new()
            nested = [Collections.Generic.List[object]]::new(); segmentNested = [Collections.Generic.List[object]]::new() }
        $n = $T.Length
        for ($i = 0; $i -lt $n; $i++) {
            $c = $T[$i]; $next = if ($i + 1 -lt $n) { $T[$i + 1] } else { [char]0 }
            # line continuation
            if ((($ps -and $c -eq '`') -or ($Flavor -eq 'bash' -and $c -eq '\')) -and ($next -eq "`n" -or $next -eq "`r")) {
                $i += $(if ($next -eq "`r" -and $i + 2 -lt $n -and $T[$i + 2] -eq "`n") { 2 } else { 1 }); continue
            }
            # PowerShell here-string  @' ... '@   /   @" ... "@   : one quoted word
            if ($ps -and $c -eq '@' -and ($next -eq "'" -or $next -eq '"')) {
                $lineEnd = $T.IndexOf("`n", $i)
                if ($lineEnd -gt 0 -and $T.Substring($i + 2, $lineEnd - $i - 2).Trim().Length -eq 0) {
                    $close = $T.IndexOf("`n$next@", $lineEnd)
                    $bodyEnd = if ($close -lt 0) { $n } else { $close }
                    [void]$S.sb.Append($T.Substring($lineEnd + 1, [math]::Max(0, $bodyEnd - $lineEnd - 1))); $S.quoted = $true; $S.has = $true
                    $i = if ($close -lt 0) { $n } else { $close + 2 }; continue
                }
            }
            # PowerShell @( ... ) is a list, not a command of its own
            if ($ps -and $c -eq '@' -and $next -eq '(' -and -not $S.has) { $i++; continue }
            # quoted text
            if (($c -eq '"' -or $c -eq "'") -and -not $Ignore.Contains($i)) {
                $ansi = $false                                                                        # bash $'...': a backslash escapes the next character
                if ($Flavor -eq 'bash' -and $c -eq "'" -and $i -gt 0 -and $T[$i - 1] -eq '$' -and $S.sb.Length -gt 0 -and $S.sb[$S.sb.Length - 1] -eq '$') { $S.sb.Length = $S.sb.Length - 1; $ansi = $true }
                $S.quoted = $true; $S.has = $true; $closed = $false
                for ($j = $i + 1; $j -lt $n; $j++) {
                    $d = $T[$j]; $after = if ($j + 1 -lt $n) { $T[$j + 1] } else { [char]0 }
                    if ($d -eq $c) {
                        if ($ps -and $after -eq $c) { [void]$S.sb.Append($d); $j++; continue }     # '' or "" inside a PowerShell string
                        $closed = $true; break
                    }
                    if ($ansi -and $d -eq '\' -and $j + 1 -lt $n) { [void]$S.sb.Append($after); $j++; continue }
                    if ($c -eq '"') {
                        if (-not $ps -and $d -eq '\' -and '"\$`'.IndexOf($after) -ge 0) { [void]$S.sb.Append($after); $j++; continue }
                        if ($ps -and $d -eq '`' -and $j + 1 -lt $n) { [void]$S.sb.Append($after); $j++; continue }
                        if ($d -eq '$' -and $after -eq '(') {
                            $end = Find-Close $T ($j + 1)
                            $S.nested.Add(@{ Text = $T.Substring($j + 2, [math]::Max(0, $end - $j - 2)); Flavor = $Flavor; Fed = $false })
                            [void]$S.sb.Append($T.Substring($j, $end - $j + 1)); $S.opaque = $true; $j = $end; continue
                        }
                    }
                    [void]$S.sb.Append($d)
                }
                if (-not $closed) { $S.open = $i; return $S }      # never closed: the caller reads it again as a plain character
                $i = $j; continue
            }
            if ($Flavor -eq 'bash' -and $c -eq '\' -and $i + 1 -lt $n) { [void]$S.sb.Append($next); $S.has = $true; $i++; continue }
            # comments
            if ($c -eq '#' -and -not $S.has) { $lineEnd = $T.IndexOf("`n", $i); $i = if ($lineEnd -lt 0) { $n } else { $lineEnd - 1 }; continue }
            if ($ps -and $c -eq '<' -and $next -eq '#') { $close = $T.IndexOf('#>', $i + 2); $i = if ($close -lt 0) { $n } else { $close + 1 }; continue }
            # command substitution, ${VAR}
            if ($c -eq '$' -and $next -eq '(') {
                $end = Find-Close $T ($i + 1)
                $S.nested.Add(@{ Text = $T.Substring($i + 2, [math]::Max(0, $end - $i - 2)); Flavor = $Flavor; Fed = $false })
                [void]$S.sb.Append($T.Substring($i, $end - $i + 1)); $S.opaque = $true; $S.has = $true; $i = $end; continue
            }
            if ($c -eq '$' -and $next -eq '{') {
                $end = $T.IndexOf('}', $i); if ($end -lt 0) { $end = $n - 1 }
                [void]$S.sb.Append($T.Substring($i, $end - $i + 1)); $S.has = $true; $i = $end; continue
            }
            if ($Flavor -eq 'bash' -and $c -eq '`') {
                $end = $T.IndexOf('`', $i + 1); if ($end -lt 0) { $end = $n - 1 }
                $inside = $T.Substring($i + 1, [math]::Max(0, $end - $i - 1))
                $S.nested.Add(@{ Text = $inside; Flavor = $Flavor; Fed = $false })
                [void]$S.sb.Append('$(' + $inside + ')'); $S.opaque = $true; $S.has = $true; $i = $end; continue
            }
            # here-document:  << WORD   << 'WORD'   << \WORD   (the body is dropped unless it is fed to a shell)
            if ($Flavor -eq 'bash' -and $c -eq '<' -and $next -eq '<' -and -not ($i + 2 -lt $n -and $T[$i + 2] -eq '<')) {
                if ($T.Substring($i + 2) -match '^-?\s*(["'']?)\\?([A-Za-z_][\w.-]*)\1') {
                    $hereWord = $Matches[2]; $hereLength = $Matches[0].Length                          # read at once: a later -match would replace $Matches
                    Complete-Token $S
                    $S.heredocs.Add(@{ Word = $hereWord; Shell = (Get-FedShell $S.tokens) })
                    $i += 1 + $hereLength; continue
                }
            }
            # redirections:  > file   2>&1   &> file   < file   <<< word
            if ($c -eq '>' -or $c -eq '<' -or ($c -eq '&' -and $next -eq '>')) {
                if ($S.has -and $S.sb.ToString() -match '^\d+$' -and -not $S.quoted) { [void]$S.sb.Clear(); $S.has = $false } else { Complete-Token $S }
                $j = $i; while ($j -lt $n -and '<>&'.IndexOf($T[$j]) -ge 0) { $j++ }
                if ($j -lt $n -and $T[$j - 1] -eq '&' -and ($T[$j] -eq '-' -or [char]::IsDigit($T[$j]))) { while ($j -lt $n -and ($T[$j] -eq '-' -or [char]::IsDigit($T[$j]))) { $j++ } }
                else {
                    while ($j -lt $n -and ($T[$j] -eq ' ' -or $T[$j] -eq "`t")) { $j++ }
                    $q = [char]0
                    while ($j -lt $n) {
                        $d = $T[$j]
                        if ($q -ne [char]0) { if ($d -eq $q) { $q = [char]0 } }
                        elseif ($d -eq '"' -or $d -eq "'") { $q = $d }
                        elseif ([char]::IsWhiteSpace($d) -or ';|&()'.IndexOf($d) -ge 0) { break }
                        $j++
                    }
                }
                $i = $j - 1; continue
            }
            # separators
            if ($c -eq "`n") {
                if ($S.heredocs.Count) {
                    Complete-Token $S
                    $lastShell = Get-FedShell $S.tokens                                                # cat <<EOF | bash
                    foreach ($here in $S.heredocs) {
                        $lineStart = $i + 1; $bodyStart = $lineStart; $found = $false; $lineEnd = $n
                        while ($lineStart -lt $n) {
                            $lineEnd = $T.IndexOf("`n", $lineStart); if ($lineEnd -lt 0) { $lineEnd = $n }
                            if ($T.Substring($lineStart, $lineEnd - $lineStart).Trim() -ceq $here.Word) { $found = $true; break }
                            $lineStart = $lineEnd + 1
                        }
                        $bodyEnd = if ($found) { $lineStart } else { $n }
                        $fed = if ($here.Shell) { $here.Shell } else { $lastShell }
                        if ($fed) { $S.nested.Add(@{ Text = $T.Substring($bodyStart, [math]::Max(0, $bodyEnd - $bodyStart)); Flavor = $fed; Fed = $true }) }
                        $i = if ($found) { [math]::Min($n - 1, $lineEnd) } else { $n - 1 }
                    }
                    $S.heredocs.Clear()
                }
                Complete-Segment $S; continue
            }
            if (';|&(){}'.IndexOf($c) -ge 0) { Complete-Segment $S; continue }
            if ([char]::IsWhiteSpace($c)) { Complete-Token $S; continue }
            [void]$S.sb.Append($c); $S.has = $true
        }
        Complete-Segment $S
        $S
    }
    function Get-Segment([string]$Text, [string]$Flavor) {
        $ignore = [Collections.Generic.HashSet[int]]::new()
        $read = $null
        for ($attempt = 0; $attempt -lt 16; $attempt++) {
            $read = Read-CommandText -T $Text -Flavor $Flavor -Ignore $ignore
            if ($read.open -lt 0) { break }
            [void]$ignore.Add($read.open)
        }
        $read
    }

    function Test-Physical([string]$Serial) { $Serial -notmatch '^(emulator-\d+|(127\.0\.0\.1|localhost|\[::1\]|10\.0\.2\.\d+):\d+)$' }
    function Get-PhysicalSerial($Serial) {            # the first physical device this serial can stand for (a loop variable: any of its items), or nothing
        $choices = @($Serial.Choices | Where-Object { $null -ne $_ -and "$_" })                    # a serial without a list of choices (from the environment, or exported by name) stands for itself
        if (-not $choices.Count) { $choices = @([string]$Serial.Value) }
        foreach ($choice in $choices) { if ($choice -and (Test-Physical ([string]$choice))) { return [string]$choice } }
        $null
    }
    # One device-side command (the words after "adb shell" / "adb exec-out", or one part of such a line): $true only
    # when it is on the read-only list. Everything else counts as a change.
    function Test-DeviceCommandRead($Words) {
        if (-not $Words.Count) { return $true }
        $name = ([string]$Words[0] -split '/')[-1]                                                  # /system/bin/ls
        $rest = @($Words | Select-Object -Skip 1)
        $first = if ($rest.Count) { [string]$rest[0] } else { '' }
        if ($name -cin $deviceRead) { return $true }
        switch -CaseSensitive ($name) {
            { $_ -cin 'toybox', 'busybox' } { return ($rest.Count -gt 0 -and (Test-DeviceCommandRead $rest)) }
            'run-as' {                                                                              # run-as <package> [--user <n>] <command>
                $from = if ($rest.Count -gt 2 -and [string]$rest[1] -ceq '--user') { 3 } else { 1 }
                if ($rest.Count -le $from) { return $false }
                return (Test-DeviceCommandRead @($rest | Select-Object -Skip $from))
            }
            'dumpsys' {
                if ($rest | Where-Object { $_ -match '^-{0,2}(reset|clear|set|unplug|force|unforce|step|enable|disable|write|kill|start|stop|add|remove|delete|trim|restart|commit|simulate)(-[\w-]*)?$' -or $_ -match '^\+' }) { return $false }
                $list = Find-Text $rest '^(temp|except-idle-)?whitelist$'                           # alone it lists; with a package it changes the list
                return ($list -lt 0 -or $list -eq $rest.Count - 1)
            }
            { $_ -cin 'logcat', 'lolcat' } { return -not ($rest | Where-Object { $_ -cmatch $logcatChange }) }
            'pm' { return $first -cin $packageRead }
            'cmd' { return ($first -ceq '-l') -or ($first -ceq 'package' -and $rest.Count -ge 2 -and [string]$rest[1] -cin $packageRead) }
            'am' { return ($first -cin 'get-current-user', 'get-config') -or ($first -ceq 'stack' -and $rest.Count -ge 2 -and [string]$rest[1] -ceq 'list') }
            'settings' { return $first -cin 'get', 'list' }
            'wm' { return $rest.Count -eq 1 -and $first -cin 'size', 'density' }
            'screencap' { return -not ($rest | Where-Object { $_ -match '/' }) }
            'content' { return $first -ceq 'query' }
            'service' { return $first -cin 'list', 'check' }
            'date' { return -not ($rest | Where-Object { $_ -notmatch '^\+' }) }
            'find' { return -not ($rest | Where-Object { $_ -cmatch '^-(delete|exec|execdir|ok|okdir|fprint\w*|fls)$' }) }
            'sort' { return -not ($rest | Where-Object { $_ -cmatch '^(-o|--output(=.*)?)$' }) }
            'uniq' { return @($rest | Where-Object { $_ -notmatch '^-' }).Count -le 1 }             # a second file name is written to
            'ifconfig' { return $rest.Count -le 1 }
            'ip' { return -not ($rest | Where-Object { $_ -cmatch '^(set|add|del|delete|flush|change|replace|append)$' }) }
            'top' { return [bool]($rest | Where-Object { $_ -cmatch '^-\w*n' }) }
            'uiautomator' { return $rest.Count -eq 2 -and $first -ceq 'dump' -and [string]$rest[1] -ceq '/dev/tty' }
            'tar' {                                                                                 # create to the output stream only (pulling files)
                if ($rest | Where-Object { $_ -cmatch '^(--(extract|get|delete|append|update|remove-files|unlink|overwrite|use-compress-program|to-command|checkpoint-action|rsh-command|info-script|new-volume-script)|-I$)' }) { return $false }
                if ($first -cnotmatch '^-?c[zjJv]*f?$') { return $false }
                for ($w = 0; $w -lt $rest.Count; $w++) {                                            # an archive file named anywhere must be "-" (the output stream)
                    $option = [string]$rest[$w]
                    if ($option -cmatch '^--file=(.*)$') { if ($Matches[1] -cne '-') { return $false } }
                    elseif ($option -ceq '--file' -or ($option -cmatch '^-[A-Za-z]*f$') -or ($w -eq 0 -and $option -cmatch 'f$')) { if ($w + 1 -ge $rest.Count -or [string]$rest[$w + 1] -cne '-') { return $false } }
                }
                return $true
            }
        }
        $false
    }
    # A whole device-side command line: 'read' when every command in it is read-only and nothing is written on the
    # device, 'unreadable' when a variable or a substitution decides what runs, 'change' for everything else.
    function Get-DeviceLineKind([string]$Line) {
        if ($Line -match '`|\$\(') { return 'unreadable' }
        if ($Line -match '<<') { return 'change' }
        $quote = [char]0
        for ($i = 0; $i -lt $Line.Length; $i++) {                                                   # a redirection that writes a file on the device
            $c = $Line[$i]
            if ($quote -ne [char]0) { if ($c -eq $quote) { $quote = [char]0 }; continue }
            if ($c -eq '"' -or $c -eq "'") { $quote = $c; continue }
            if ($c -eq '\') { $i++; continue }
            if ($c -ne '>') { continue }
            $target = $Line.Substring($i).TrimStart('>')
            if ($target -match '^&\d' -or $target -match '^\s*/dev/null(?![\w./-])') { continue }
            return 'change'
        }
        $read = Get-Segment $Line 'bash'
        if (-not $read.segments.Count) { return 'change' }
        for ($n = 0; $n -lt $read.segments.Count; $n++) {
            if ($read.segmentNested[$n].Count) { return 'unreadable' }
            $words = @($read.segments[$n] | ForEach-Object { [string]$_.Text })
            if ($words.Count -and $words[0] -match '^\$') { return 'unreadable' }                   # a variable as the command word
            if (-not (Test-DeviceCommandRead $words)) { return 'change' }
        }
        'read'
    }
    # A sub-agent on a physical device: only reading passes (rules: builds-and-locks.md).
    function Test-PhoneRead($Words, [int]$At, [string]$Sub, [string]$Serial, $State, [string]$Flavor) {
        $command = $Sub
        while ($command -cmatch '^wait-for-[\w-]+$') {                # adb wait-for-device shell ... : what follows is judged
            $At++
            if ($At -ge $Words.Count) { return }
            $next = Resolve-Value $Words[$At] $State
            if (-not $next.Literal) { Send-Deny ($msg.PhoneUnreadable -f $Serial) }
            $command = [string]$next.Value
        }
        $rest = @($Words | Select-Object -Skip ($At + 1))
        $restTexts = @($rest | ForEach-Object { [string]$_.Text })
        if ($command -cin 'pull', 'bugreport', 'get-state', 'get-serialno', 'get-devpath', 'jdwp') { return }
        if ($command -cin 'forward', 'reverse' -and $restTexts.Count -eq 1 -and $restTexts[0] -ceq '--list') { return }
        if ($command -cin 'logcat', 'lolcat', 'longcat' -and -not ($restTexts | Where-Object { $_ -cmatch $logcatChange })) { return }
        if ($command -cin 'shell', 'exec-out') {
            $from = 0
            while ($from -lt $rest.Count) {                          # shell's own options
                if ($restTexts[$from] -ceq '-e') { $from += 2; continue }
                if ($restTexts[$from] -cin '-n', '-T', '-t', '-tt', '-x') { $from++; continue }
                break
            }
            $parts = [Collections.Generic.List[string]]::new()
            foreach ($token in @($rest | Select-Object -Skip $from)) {
                $value = Resolve-DeviceWord -Token $token -State $State -Flavor $Flavor
                if (-not $value.Literal) { Send-Deny ($msg.PhoneUnreadable -f $Serial) }
                $parts.Add([string]$value.Value)
            }
            if ($parts.Count) {                                      # adb joins the words and the device shell reads the line again
                $kind = Get-DeviceLineKind ($parts -join ' ')
                if ($kind -eq 'read') { return }
                if ($kind -eq 'unreadable') { Send-Deny ($msg.PhoneUnreadable -f $Serial) }
            }
        }
        Send-Deny ($msg.PhoneWrite -f $Serial)
    }
    # A sub-agent never stops every build daemon on the machine (rules: builds-and-locks.md, Build memory). Every kill in a
    # command is noted with what it aims at (a written process id, a name, or something computed), together with
    # whether the command selects Java-family processes anywhere; Test-KillRecord judges the whole command at its end.
    function Add-KillName($Token, $State) {
        $value = Resolve-Value $Token $State
        if (-not $value.Literal) { $State.Kills.Add(@{ Kind = 'computed' }); return }
        foreach ($choice in @($value.Choices)) { foreach ($name in ([string]$choice -split ',')) { if ($name) { $State.Kills.Add(@{ Kind = 'name'; Name = $name }) } } }
    }
    function Add-KillRecord($Tok, $Texts, [int]$Until, $State, [string]$Flavor, [string]$FirstWord, [bool]$Gradle) {
        $textual = $FirstWord -in $textOnly
        # What a filter looks for selects processes; what echo prints, where cd goes, and what a Gradle call is given do not.
        $counts = (-not $textual -or $FirstWord -in $filters) -and -not $Gradle -and $FirstWord -notin 'cd', 'pushd', 'chdir', 'set-location', 'sl'
        for ($x = 0; $x -lt $Until; $x++) {
            $text = $Texts[$x]
            if ($counts) {
                $plain = $text -replace '[\[\]]', ''                                                             # grep '[G]radleDaemon'
                $isPath = -not $Tok[$x].Opaque -and $plain -notmatch '\s' -and ($plain -match '^([A-Za-z]:[\\/]|\\\\|[.~*]{0,2}[\\/])' -or $plain -match '\\')
                if ($isPath) { if (($plain -split '[\\/]')[-1] -match '^\*?(javaw?|gradlew?|kotlin[\w-]*|jps)(\.exe)?\*?$') { $State.Java = $true } }      # of a path only the program's own name counts, not the folders above it
                elseif ($plain -match $javaWord -and $plain -notmatch '\.pid$') { $State.Java = $true }
            }
            if ($textual -or $text -notmatch 'kill|stop-process|spps|wmic|cimmethod|ciminstance|terminate') { continue }
            if ($text -match '\.(Kill|Terminate)$') { $State.Kills.Add(@{ Kind = 'computed' }); continue }       # $process.Kill()
            $leaf = Get-Leaf $text
            if ($leaf -notin $killTools) { continue }
            $any = $false; $ends = $false
            for ($y = $x + 1; $y -lt $Until; $y++) {
                $option = $Texts[$y]; $hasNext = $y + 1 -lt $Until
                if ($option -match '(^|[^a-z])(delete|terminate)([^a-z]|$)') { $ends = $true }
                if ($leaf -eq 'taskkill') {                                                                      # an option whose value is not written here gets it from a pipe or a ( ... ): computed
                    if ($option -match '^[/-]{1,2}pid$') { $State.Kills.Add(@{ Kind = $(if ($hasNext -and $Texts[$y + 1] -match '^\d+$') { 'number' } else { 'computed' }) }); if ($hasNext) { $y++ } }
                    elseif ($option -match '^[/-]{1,2}im$') { if ($hasNext) { Add-KillName $Tok[$y + 1] $State; $y++ } else { $State.Kills.Add(@{ Kind = 'computed' }) } }
                    elseif ($option -match '^[/-]{1,2}fi$') { $State.Kills.Add(@{ Kind = 'computed' }); if ($hasNext) { $y++ } }
                    continue
                }
                if ($leaf -in 'wmic', 'invoke-cimmethod', 'remove-ciminstance') { continue }
                if ($leaf -in 'pkill', 'killall', 'tskill') {
                    if ($option -notmatch '^[-/]') { if ($leaf -eq 'tskill' -and $option -match '^\d+$') { $State.Kills.Add(@{ Kind = 'number' }) } else { Add-KillName $Tok[$y] $State } }
                    continue
                }
                # kill, Stop-Process, spps
                if ($Flavor -eq 'ps' -and $option -match '^-(n|na|nam|name|processname)$') {
                    if ($hasNext) { Add-KillName $Tok[$y + 1] $State; $y++ } else { $State.Kills.Add(@{ Kind = 'computed' }) }      # the value follows in ( ... )
                    $any = $true; continue
                }
                if ($Flavor -eq 'ps' -and $option -match '^-(id|inputobject)$') {
                    $State.Kills.Add(@{ Kind = $(if ($hasNext -and $option -match '^-id$' -and $Texts[$y + 1] -match '^\d+(,\d+)*$') { 'number' } else { 'computed' }) })
                    if ($hasNext) { $y++ }
                    $any = $true; continue
                }
                if ($option -match '^-(erroraction|ea|warningaction|wa|errorvariable|ev|outvariable|ov)$') { $y++; continue }
                if ($Flavor -ne 'ps' -and $option -cmatch '^-(s|n)$') { $y++; continue }                        # kill -s SIGNAL   kill -n NUMBER
                if ($option -match '^-') { continue }                                                           # -9   -KILL   -Force   -Confirm:$false
                $State.Kills.Add(@{ Kind = $(if ($option -match '^(\d+|%\d+)$') { 'number' } else { 'computed' }) }); $any = $true
            }
            if ($leaf -eq 'remove-ciminstance' -or ($leaf -in 'wmic', 'invoke-cimmethod' -and $ends)) { $State.Kills.Add(@{ Kind = 'computed' }) }
            elseif (-not $any -and $leaf -in 'kill', 'stop-process', 'spps') { $State.Kills.Add(@{ Kind = 'computed' }) }      # the targets come down a pipe:  xargs kill   ... | Stop-Process
        }
    }
    function Test-KillRecord($State) {
        foreach ($kill in $State.Kills) {
            if ($kill.Kind -eq 'name') { if ([string]$kill.Name -match $javaName) { Send-Deny $msg.StopAll } }
            elseif ($kill.Kind -eq 'computed' -and $State.Java) { Send-Deny $msg.StopAll }
        }
    }

    function Test-Adb($Argv, $PrefixSerial, $State, [string]$Flavor) {
        $words = Expand-Word $Argv $State
        $serial = $null; $named = $false; $typed = $false; $j = 0
        while ($j -lt $words.Count) {
            $t = [string]$words[$j].Text
            if ($t -ceq '-s') { if ($j + 1 -lt $words.Count) { $serial = Resolve-Value $words[$j + 1] $State } else { $serial = @{ Value = ''; Literal = $false } }; $j += 2; continue }
            if ($t -ceq '-t') { $named = $true; $j += 2; continue }
            if ($t -cin '-H', '-P', '-L', '--one-device') { $j += 2; continue }
            if ($t -cin '-d', '-e') { $typed = $true; $j++; continue }
            if ($t -cmatch '^-s(.+)$') { $serial = Resolve-Value ([pscustomobject]@{ Text = $Matches[1]; Opaque = $words[$j].Opaque }) $State; $j++; continue }      # -sSERIAL, written together
            if ($t -cin '-a', '--exit-on-write-error') { $j++; continue }
            break
        }
        if ($j -ge $words.Count) { return }
        $sub = Resolve-Value $words[$j] $State
        $readable = $sub.Literal -and [string]$words[$j].Text -notmatch '^@[A-Za-z_]\w*$'      # not:  adb $ARGS   adb "$@"   adb $(...)   adb @list
        if ($named) {                                                                           # -t names one transport, but not which device that is
            if ($helper -and (-not $readable -or [string]$sub.Value -cmatch $adbDeviceCommand)) { Send-Deny $msg.PhoneTransport }
            return
        }
        if (-not $serial -and -not $typed) { $serial = if ($PrefixSerial) { $PrefixSerial } else { $State.EnvSerial } }     # adb reads ANDROID_SERIAL only when none of -s, -d, -e is given
        if (-not $readable) {
            if (-not $serial -or -not $serial.Literal) { Send-Deny $msg.AdbVariable }
            $phone = if ($helper) { Get-PhysicalSerial $serial } else { $null }
            if ($phone) { Send-Deny ($msg.PhoneUnreadable -f $phone) }
            return
        }
        if ([string]$sub.Value -cnotmatch $adbDeviceCommand) { return }
        if ([string]$sub.Value -ceq 'forward' -and $j + 1 -lt $words.Count -and [string]$words[$j + 1].Text -ceq '--list') { return }     # lists the host's forwards; reaches no device
        if (-not $serial) { Send-Deny $msg.AdbMissing }
        if (-not $serial.Literal) { Send-Deny $msg.AdbVariable }
        $phone = if ($helper) { Get-PhysicalSerial $serial } else { $null }
        if ($phone) { Test-PhoneRead -Words $words -At $j -Sub ([string]$sub.Value) -Serial $phone -State $State -Flavor $Flavor }
    }
    function Test-Gradle($Argv, $PrefixSerial, $State, [bool]$Runs = $true) {      # $Runs: Gradle is what the command runs, not a file name handed to cp, ls or cat
        $words = Expand-Word $Argv $State
        $texts = @($words | ForEach-Object { [string]$_.Text })
        if ($helper -and $texts -ccontains '--stop') { Send-Deny $msg.StopAll }
        if ($texts -ccontains '--dry-run' -or $texts -ccontains '-m') { return }
        $found = $null; $which = ''; $builds = $false
        for ($j = 0; $j -lt $words.Count; $j++) {
            $t = $texts[$j]
            if ($t -cin $gradleValueOptions) { $j++; continue }
            if ($t.StartsWith('-')) { continue }
            if ($t -match '^(\*|\d)?>{1,2}(&\d)?$') { $j++; continue }                # *> out.txt   2>> log: a redirection and its target are not tasks
            if ($t -match '^(\*|\d)?>{1,2}.' -or $t -eq '*') { continue }             # "*" alone is what is left of PowerShell's *> once its arrow and target are taken off
            $task = ((([string](Resolve-Value $words[$j] $State).Value) -split ':')[-1]) -replace '[\$\{\}]', ''     # install$VARIANT is still an install task
            if ($task -and $task -cnotmatch $gradleReportTask) { $builds = $true }     # every task that is not a mere report builds something
            $kind = Get-DeviceTaskKind $task
            if ($kind -eq 'full') { $found = 'full'; $which = $t; break }
            if ($kind -and -not $found) { $found = $kind; $which = $t }
        }
        $needsLock = $Runs -and $builds -and -not $State.UnderLock -and -not $acquiredBuildLock -and -not $inTemp
        if (-not $found) { if ($needsLock) { Send-Deny $msg.BuildLock }; return }
        $hint = if ($found -eq 'short') { $msg.GradleShort -f $which } else { '' }
        $serial = if ($PrefixSerial) { $PrefixSerial } else { $State.EnvSerial }
        if (-not $serial) { Send-Deny ($msg.GradleMissing + $hint) }
        if (-not $serial.Literal) { Send-Deny ($msg.GradleVariable + $hint) }
        $phone = if ($helper) { Get-PhysicalSerial $serial } else { $null }
        if ($phone) { Send-Deny ($msg.PhoneWrite -f $phone) }
        if ($needsLock) { Send-Deny $msg.BuildLock }
    }
    function Register-Assignment([string]$Name, $Value, [string]$Tool, [bool]$IsEnv, $State) {
        $State.Vars[$Name] = @{ Value = $Value.Value; Literal = $Value.Literal; Tool = $Tool; Items = $(if (@($Value.Choices).Count -gt 1) { @($Value.Choices) } else { $null }) }
        if ($IsEnv -and $Name -eq 'ANDROID_SERIAL') { $State.EnvSerial = $Value }
    }
    function Test-Segment($Tok, [string]$Flavor, $State) {
        if (-not $Tok.Count) { return }
        if ($helper) {                                                # noted for every simple command, before any early return below
            $scan = @($Tok | ForEach-Object { [string]$_.Text })
            $until = $scan.Count; $gradleHere = $false; $firstLeaf = Get-Leaf $scan[0]
            if (@($scan -match 'adb|gradle').Count) {
                for ($x = 0; $x -lt $scan.Count; $x++) {
                    if ((Get-Leaf $scan[$x]) -in $killTools) { break }                # a kill tool's own words are read to the end:  taskkill /IM adb.exe /IM java.exe
                    $kind = Get-ToolKind $Tok[$x] $State
                    if ($kind -eq 'adb') { $until = $x; break }                        # what follows adb as a command happens on the device
                    if ($kind -eq 'gradle' -and $firstLeaf -notin $selectors) { $gradleHere = $true }      # a Gradle call, not "grep gradle"
                }
            }
            Add-KillRecord -Tok $Tok -Texts $scan -Until $until -State $State -Flavor $Flavor -FirstWord $firstLeaf -Gradle $gradleHere
        }
        $prefixSerial = $null; $k = 0
        if ($Flavor -eq 'ps') {
            # $name = value   /   $env:NAME = value   (a PowerShell variable is not an environment variable)
            $first = [string]$Tok[0].Text
            if ($first -match '^(\$(?:env:)?[A-Za-z_]\w*)=(.+)$') {                                                    # written without spaces: $name='value'
                $Tok = @([pscustomobject]@{ Text = $Matches[1]; Quoted = $false; Opaque = $false }, [pscustomobject]@{ Text = '='; Quoted = $false; Opaque = $false },
                    [pscustomobject]@{ Text = $Matches[2]; Quoted = $Tok[0].Quoted; Opaque = $Tok[0].Opaque }) + @($Tok | Select-Object -Skip 1)
                $first = [string]$Tok[0].Text
            }
            if ($Tok.Count -ge 3 -and $first -match '^\$(env:)?([A-Za-z_]\w*)$' -and [string]$Tok[1].Text -in '=', '+=') {
                $isEnv = [bool]$Matches[1]; $name = $Matches[2]                                                        # read at once: a later -match would replace $Matches
                $rhs = @($Tok | Select-Object -Skip 2)
                $rhsTexts = @($rhs | ForEach-Object { [string]$_.Text })
                $isList = $rhs.Count -gt 1 -and -not (@($rhsTexts | Select-Object -SkipLast 1) | Where-Object { $_ -notmatch ',$' })     # 'a', 'b', 'c'
                $value = if ($rhs.Count -eq 1) { Resolve-Value $rhs[0] $State }
                elseif ($isList) { Resolve-Value ([pscustomobject]@{ Text = ($rhsTexts -join ''); Opaque = [bool]($rhs | Where-Object { $_.Opaque }) }) $State }
                else { @{ Value = ''; Literal = $false } }
                Register-Assignment -Name $name -Value $value -Tool (Get-ValueTool ($rhsTexts -join ' ')) -IsEnv $isEnv -State $State
                if (-not $isList -and ($rhs.Count -gt 1 -or -not (Get-ToolKind $rhs[0] $State))) { Test-Segment -Tok $rhs -Flavor $Flavor -State $State }     # "$r = adb install x": judge what is assigned
                return
            }
            if ($Tok.Count -ge 3 -and $first -match '^\$([A-Za-z_]\w*)$' -and [string]$Tok[1].Text -eq 'in') {          # foreach ($s in 'a','b')
                $loopName = $Matches[1]                                                                                # read at once: the Where-Object blocks below replace $Matches
                $items = @((($Tok | Select-Object -Skip 2 | ForEach-Object { [string]$_.Text }) -join ',') -split ',' | Where-Object { $_ })
                $allLiteral = $items.Count -gt 0 -and -not ($items | Where-Object { $_ -match '[\$`%@]' })
                $pick = @($items | Where-Object { $_ -cmatch $adbDeviceCommand -or (Get-DeviceTaskKind (($_ -split ':')[-1])) } | Select-Object -First 1)     # the item that matters most if it is used as a command
                $State.Vars[$loopName] = @{ Value = $(if ($pick.Count) { $pick[0] } elseif ($items.Count) { $items[0] } else { '' }); Literal = [bool]$allLiteral; Tool = $null; Items = $(if ($allLiteral) { @($items) } else { $null }) }
                return
            }
        } else {
            # do / then / if ... stand in front of the real command:  for i in 1 2; do ANDROID_SERIAL=... ./gradlew ...; done
            while ($Flavor -eq 'bash' -and $k -lt $Tok.Count - 1 -and -not $Tok[$k].Quoted -and [string]$Tok[$k].Text -cin 'do', 'then', 'else', 'elif', 'if', 'while', 'until', '!', 'time') { $k++ }
            # NAME=value words in front of a command belong to that command only; alone they are shell variables, not environment
            $assigned = [Collections.Generic.List[object]]::new()
            while ($Flavor -eq 'bash' -and $k -lt $Tok.Count -and [string]$Tok[$k].Text -match '^([A-Za-z_]\w*)=(.*)$') {
                $name = $Matches[1]; $raw = $Matches[2]
                $value = Resolve-Value ([pscustomobject]@{ Text = $raw; Opaque = $Tok[$k].Opaque }) $State
                $assigned.Add(@{ Name = $name; Value = $value; Tool = (Get-ValueTool $raw) })
                if ($name -eq 'ANDROID_SERIAL') { $prefixSerial = $value }
                $k++
            }
            if ($k -ge $Tok.Count) {                                    # only assignments: shell variables, which a program does not see
                foreach ($one in $assigned) { Register-Assignment -Name $one.Name -Value $one.Value -Tool $one.Tool -IsEnv $false -State $State }
                return
            }
        }
        $word = Get-Leaf ([string]$Tok[$k].Text)
        $texts = @($Tok | ForEach-Object { [string]$_.Text })
        if ($Flavor -ne 'ps') {
            if ($word -in 'export', 'declare', 'typeset', 'readonly', 'local' -or ($Flavor -eq 'cmd' -and $word -in 'set', 'setx')) {
                $exports = $word -eq 'export' -or $Flavor -eq 'cmd' -or ($texts -ccontains '-x')
                foreach ($t in @($Tok | Select-Object -Skip ($k + 1))) {
                    $text = [string]$t.Text
                    if ($text -match '^([A-Za-z_]\w*)=(.*)$') {
                        $name = $Matches[1]; $raw = $Matches[2]
                        Register-Assignment -Name $name -Value (Resolve-Value ([pscustomobject]@{ Text = $raw; Opaque = $t.Opaque }) $State) -Tool (Get-ValueTool $raw) -IsEnv $exports -State $State
                    }
                    elseif ($exports -and $text -eq 'ANDROID_SERIAL' -and $State.Vars.ContainsKey('ANDROID_SERIAL')) { $State.EnvSerial = @{ Value = $State.Vars['ANDROID_SERIAL'].Value; Literal = $State.Vars['ANDROID_SERIAL'].Literal; Choices = $State.Vars['ANDROID_SERIAL'].Items } }
                }
                return
            }
            if ($word -eq 'unset') {
                if ($texts -ccontains 'ANDROID_SERIAL') { $State.EnvSerial = $null; [void]$State.Vars.Remove('ANDROID_SERIAL') }
                return
            }
            if ($word -eq 'for' -and $Tok.Count -ge $k + 4 -and [string]$Tok[$k + 2].Text -eq 'in') {                    # for s in a b c
                $items = @($Tok | Select-Object -Skip ($k + 3))
                $allLiteral = -not ($items | Where-Object { $_.Opaque -or [string]$_.Text -match '[\$`%]' })
                $pick = @($items | Where-Object { [string]$_.Text -cmatch $adbDeviceCommand -or (Get-DeviceTaskKind (([string]$_.Text -split ':')[-1])) } | Select-Object -First 1)     # the item that matters most if it is used as a command
                $State.Vars[[string]$Tok[$k + 1].Text] = @{ Value = [string]$(if ($pick.Count) { $pick[0].Text } else { $items[0].Text }); Literal = [bool]$allLiteral; Tool = $null; Items = $(if ($allLiteral) { @($items | ForEach-Object { [string]$_.Text }) } else { $null }) }
                return
            }
            if ($word -eq 'env') {                                                                                    # env NAME=value command
                $k++
                while ($k -lt $Tok.Count) {
                    $text = [string]$Tok[$k].Text
                    if ($text -match '^([A-Za-z_]\w*)=(.*)$') { if ($Matches[1] -eq 'ANDROID_SERIAL') { $prefixSerial = Resolve-Value ([pscustomobject]@{ Text = $Matches[2]; Opaque = $Tok[$k].Opaque }) $State } }
                    elseif ($text -notmatch '^-') { break }
                    $k++
                }
                if ($k -ge $Tok.Count) { return }
                $word = Get-Leaf ([string]$Tok[$k].Text)
            }
        } else {
            # Set-Item Env:ANDROID_SERIAL <serial>   /   Remove-Item Env:ANDROID_SERIAL
            $envAt = Find-Text $texts '^env:[\\/]?ANDROID_SERIAL$'
            if ($envAt -ge 0 -and $word -in 'set-item', 'si', 'new-item', 'ni') {
                $valueAt = Find-Text $texts '^-v(a|al|alu|alue)?$'
                $valueToken = $null
                if ($valueAt -ge 0) { if ($valueAt + 1 -lt $Tok.Count) { $valueToken = $Tok[$valueAt + 1] } }
                elseif ($envAt + 1 -lt $Tok.Count -and $texts[$envAt + 1] -notmatch '^-') { $valueToken = $Tok[$envAt + 1] }
                $State.EnvSerial = if ($valueToken) { Resolve-Value $valueToken $State } else { @{ Value = ''; Literal = $false } }
                return
            }
            if ($envAt -ge 0 -and $word -in 'remove-item', 'ri', 'rm', 'del', 'erase', 'rd', 'rmdir', 'clear-item', 'cli') { $State.EnvSerial = $null; return }
        }
        if ($word -in $textOnly) { return }

        if ($Flavor -eq 'bash') {                    # timeout 900 env ANDROID_SERIAL=... <tool>: a wrapper hands it on
            $viaEnv = $false
            for ($x = $k; $x -lt $Tok.Count; $x++) {
                if ($Tok[$x].Quoted -and $texts[$x] -match '\s') { continue }
                if (Get-ToolKind $Tok[$x] $State) { break }
                if ((Get-Leaf $texts[$x]) -eq 'env') { $viaEnv = $true; continue }
                if ($viaEnv -and $texts[$x] -match '^ANDROID_SERIAL=(.*)$') { $prefixSerial = Resolve-Value ([pscustomobject]@{ Text = $Matches[1]; Opaque = $Tok[$x].Opaque }) $State }
            }
        }
        $State.Prefix = $prefixSerial               # a here-document fed to this command's shell inherits it

        # a command handed on as one string:  bash -c '...'   pwsh -Command "..."   cmd /c "..."   eval "..."   lock.ps1 -Command '...'
        $strings = @(for ($x = $k + 1; $x -lt $Tok.Count; $x++) { if ($Tok[$x].Quoted -and $texts[$x] -match '\s') { $x } })
        if ($strings.Count) {
            $lockTool = [bool]($texts | Where-Object { (Get-Leaf $_) -eq 'lock' -and $_ -match 'lock\.ps1$' })
            if (-not $lockTool -and $lockVars.Count) { $lockTool = [bool]($texts | Where-Object { $_ -match '^\$\{?([A-Za-z_]\w*)\}?$' -and $Matches[1] -in $lockVars } | Select-Object -First 1) }      # & $tool -Run ...: a variable this command set to the tool
            $nameAt = Find-Text $texts '^-Name$'
            $lockNamed = $lockTool -or [bool]($texts | Where-Object { $_.Length -le 260 -and $_ -match 'lock\.ps1$' } | Select-Object -First 1)      # also a Windows path written without quotes in Bash, whose backslashes the shell has eaten
            $locksBuild = $lockNamed -and (Find-Text $texts '^-Run$') -ge 0 -and $nameAt -ge 0 -and $nameAt + 1 -lt $texts.Count -and $texts[$nameAt + 1] -match '-build$'      # lock.ps1 -Run ... -Name <project>-build: its -Command runs under the build lock
            $shellBefore = [string[]]::new($Tok.Count); $lastShell = ''                              # the nearest shell named before each word, found in one pass
            for ($x = $k; $x -lt $Tok.Count; $x++) {
                $shellBefore[$x] = $lastShell
                if ($texts[$x].Length -le 260 -and -not ($Tok[$x].Quoted -and $texts[$x] -match '\s')) { $leaf = Get-Leaf $texts[$x]; if ($leaf -in $shells) { $lastShell = $leaf } }
            }
            foreach ($x in $strings) {
                $before = $texts[$x - 1]; $inner = $null; $shell = $shellBefore[$x]
                if ($word -in 'eval', 'invoke-expression', 'iex') { $inner = $(if ($word -eq 'eval') { 'bash' } else { 'ps' }) }
                elseif ($before -match '^/{1,2}[ck]$' -and ($shell -eq 'cmd' -or $word -eq 'cmd')) { $inner = 'cmd' }      # cmd /c "..."   and Git Bash's   cmd //c "..."
                elseif ($lockTool) {
                    if ($before -match $commandOption) {
                        $shellAt = Find-Text $texts '^-sh(e|el|ell)?$'
                        $inner = if ($shellAt -ge 0 -and $shellAt + 1 -lt $texts.Count -and $texts[$shellAt + 1] -eq 'bash') { 'bash' } else { 'ps' }
                    }
                }
                elseif ($shell -in 'pwsh', 'powershell') { if ($before -match $commandOption) { $inner = 'ps' } }
                elseif ($shell -and $shell -ne 'cmd') { if ($before -cmatch '^-[a-z]{0,3}c$') { $inner = 'bash' } }
                elseif ($Flavor -eq 'ps') { if ($before -match $commandOption) { $inner = 'ps' } }
                elseif ($before -cmatch '^-[a-z]{0,3}c$') { $inner = 'bash' }
                if ($inner) {
                    $child = Copy-State $State $prefixSerial                                  # the child sees this command's environment
                    if ($locksBuild -and $before -match $commandOption) { $child.UnderLock = $true }
                    $pending.Enqueue(@{ Text = $texts[$x]; Flavor = $inner; State = $child })
                }
            }
        }

        # adb or Gradle anywhere after the command word: wrappers (xargs, sudo, timeout, Start-Process, find -exec ...) run it too
        for ($x = $k; $x -lt $Tok.Count; $x++) {
            $kind = Get-ToolKind $Tok[$x] $State
            if (-not $kind) { continue }
            $argv = @(Get-CarriedWord $Tok[$x] $State) + @($Tok | Select-Object -Skip ($x + 1))
            if ($word -in 'start-process', 'saps', 'start') {
                $at = -1
                for ($y = 0; $y -lt $argv.Count; $y++) { if ([string]$argv[$y].Text -match '^-(a|ar|arg|args|argu\w*)$') { $at = $y; break } }
                $parts = if ($at -ge 0) { @($argv | Select-Object -Skip ($at + 1)) } else { $argv }
                $list = [Collections.Generic.List[object]]::new()
                foreach ($part in $parts) {
                    if ([string]$part.Text -match '^-(Wait|NoNewWindow|PassThru|WorkingDirectory|RedirectStandard\w+|WindowStyle|Verb|Credential|UseNewEnvironment|FilePath)$') { break }
                    foreach ($piece in ([string]$part.Text -split '[,\s]+')) { if ($piece) { $list.Add([pscustomobject]@{ Text = $piece; Quoted = $false; Opaque = $part.Opaque }) } }
                }
                $argv = $list.ToArray()
            }
            if ($kind -eq 'adb') { Test-Adb -Argv $argv -PrefixSerial $prefixSerial -State $State -Flavor $Flavor }
            else { Test-Gradle -Argv $argv -PrefixSerial $prefixSerial -State $State -Runs ($x -eq $k -or $word -in $gradleRunners -or ($x -gt 0 -and $texts[$x - 1] -cmatch '^-(exec|execdir|ok|okdir)$')) }
            break
        }
    }

    $inherited = if ($env:ANDROID_SERIAL) { @{ Value = $env:ANDROID_SERIAL; Literal = $true } } else { $null }
    $pending.Enqueue(@{ Text = $commandText; Flavor = $topFlavor; State = (Get-FreshState @{} $inherited) })
    $budget = 100
    while ($pending.Count -and $budget-- -gt 0) {
        $item = $pending.Dequeue()
        if ([string]$item.Text -notmatch $watch) { continue }
        $read = Get-Segment ([string]$item.Text) ([string]$item.Flavor)
        for ($n = 0; $n -lt $read.segments.Count; $n++) {
            # $(...) runs before its own command takes effect: it is judged with what was set up to this point
            foreach ($inner in $read.segmentNested[$n]) { if (-not $inner.Fed) { $pending.Enqueue(@{ Text = $inner.Text; Flavor = $inner.Flavor; State = (Copy-State $item.State $null) }) } }
            $item.State.Prefix = $null
            Test-Segment -Tok $read.segments[$n] -Flavor ([string]$item.Flavor) -State $item.State
            foreach ($inner in $read.segmentNested[$n]) { if ($inner.Fed) { $pending.Enqueue(@{ Text = $inner.Text; Flavor = $inner.Flavor; State = (Copy-State $item.State $item.State.Prefix) }) } }
        }
        if ($helper) { Test-KillRecord $item.State }
    }
} catch {
    [Console]::Error.WriteLine("guard.ps1 could not judge this call and let it through: $($_.Exception.Message)")
}
exit 0
