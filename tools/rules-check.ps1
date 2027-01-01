# Consistency check for the global rules: run it after any change to ~/.claude/CLAUDE.md (the core), the rule files in
# ~/.claude/rules/, the agent files, the tools or the settings (Lessons Loop, rules/upkeep.md). It changes nothing; it only reports.
#   pwsh -NoProfile -File ~/.claude/tools/rules-check.ps1
#   pwsh -NoProfile -File ~/.claude/tools/rules-check.ps1 -ExpectedHooks     prints the "hooks" block settings.json must hold for this folder
# Exit code 0 = consistent, 1 = something to fix (each FIX line says what and where).
# Tests of the registration check: pwsh -NoProfile -File ~/.claude/tools/rules-check.tests.ps1
param([string]$Root = (Join-Path $HOME '.claude'), [switch]$ExpectedHooks)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

# Which hook runs which script, for which calls. This table is the one place: the settings are checked against it,
# and -ExpectedHooks prints it as the block to put into settings.json (also after a restore under another user name).
# Covers: what the matcher must let through. Filters: the "if" of each handler, for a row that may be narrowed; a row
# without them must see every call. The two command guards carry none, on purpose: an "if" is best-effort (hooks
# reference, "How if patterns match Bash commands": when Claude Code cannot split a command into subcommands it runs the
# hook without applying the pattern), so a long command could start every filtered handler of its tool at once (the two
# guards had 66 such handlers, 42 of them for Bash), and on a busy machine none of them answered within its time limit.
# One handler per guard is two starts for every command and never more. Each guard ends without judging when the command
# holds none of the words it watches; what every command pays is the start of two pwsh processes (measured on a PC busy
# with builds and an emulator: 0.6 to 1.9 s for both together).
# OnFailure = 'block' (hooks reference, "Block the action when a hook fails", Claude Code 2.1.295+): a guard
# that cannot start, ends with an error code or is cut off at its time limit stops the call instead of letting it through
# unchecked. An error a guard catches itself still lets the call through (it exits 0): a bug in a guard must not block every command.
# Not on the session check: nothing is to be stopped there.
$hookTable = @(
    @{ File = 'guard.ps1'; Event = 'PreToolUse'; Matcher = 'Bash|PowerShell'; Covers = @('Bash', 'PowerShell'); Timeout = 30; OnFailure = 'block'; Filters = $null }
    @{ File = 'agent-guard.ps1'; Event = 'PreToolUse'; Matcher = 'Agent'; Covers = @('Agent'); Timeout = 30; OnFailure = 'block'; Filters = $null }
    @{ File = 'session-check.ps1'; Event = 'SessionStart'; Matcher = 'startup|resume|fork|compact'; Covers = @('startup', 'resume', 'fork', 'compact'); Timeout = 30; Filters = $null }      # 30 s for every guard: on a busy machine one was cut off after 10 s and the action went through unchecked
    # the delete guard sees every command: a delete it never sees is a delete it cannot stop;
    # its time limit leaves room: on a machine busy with builds a guard once needed up to 20 s to start (an earlier
    # measurement, from the time of the filtered handlers; it is the reason for the 30 s limit)
    @{ File = 'delete-guard.ps1'; Event = 'PreToolUse'; Matcher = 'Bash|PowerShell'; Covers = @('Bash', 'PowerShell'); Timeout = 30; OnFailure = 'block'; Filters = $null }
)
if ($ExpectedHooks) {
    $block = [ordered]@{}
    foreach ($row in $hookTable) {
        $arguments = @('-NoProfile', '-NonInteractive', '-File', ([IO.Path]::GetFullPath((Join-Path $Root "hooks\$($row.File)")) -replace '\\', '/'))      # the full path, also when -Root came in a roundabout way
        $handlers = [Collections.Generic.List[object]]::new()      # a list also when it holds one handler: Claude Code expects a list under "hooks"
        if ($row.Filters) { foreach ($filter in $row.Filters) { $handlers.Add([ordered]@{ type = 'command'; 'if' = $filter; command = 'pwsh.exe'; args = $arguments; timeout = $row.Timeout }) } }
        else { $handlers.Add([ordered]@{ type = 'command'; command = 'pwsh.exe'; args = $arguments; timeout = $row.Timeout }) }
        if ($row.OnFailure) { foreach ($handler in $handlers) { $handler['onFailure'] = $row.OnFailure } }
        if (-not $block.Contains($row.Event)) { $block[$row.Event] = [Collections.Generic.List[object]]::new() }
        $group = [ordered]@{}
        if ($row.Matcher) { $group['matcher'] = $row.Matcher }      # a row without a matcher prints none: an absent matcher lets every occurrence through
        $group['hooks'] = $handlers
        $block[$row.Event].Add($group)
    }
    $block | ConvertTo-Json -Depth 8
    exit 0
}
$problems = [Collections.Generic.List[string]]::new()
$notes = [Collections.Generic.List[string]]::new()
function Get-Ticked([string]$Text) { @([regex]::Matches($Text, '`([a-z][a-z\-]+)`') | ForEach-Object { $_.Groups[1].Value }) }
# --- Does a registered command hook provably start a guard? ------------------------------------------------------------
# The check fails closed: a form counts only when the hooks reference of Claude Code (code.claude.com/docs/en/hooks) and
# the shell that reads it leave no doubt that the script starts; every other form is refused with the reason (Why).
#   args form   = "command" plus an "args" list: no shell, every word is passed exactly as written (nothing expands).
#   one line    = "command" alone: a shell reads it. "shell": "powershell" = PowerShell; "bash" = Git Bash; without
#                 "shell" = Git Bash when it is installed, PowerShell when it is not. No variable and no ~ counts in a
#                 line: what a shell puts there depends on the environment of the session, which cannot be seen from here.
# Text from the settings is compared exactly (Test-Same: ordinal; any case only for the letters A to Z): the comparison
# operators of PowerShell skip invisible characters, and "$" in a pattern lets a line end pass. Patterns that run on such
# text use \A and \z and a time limit, and a text longer than $textLimit characters is not looked at: it is refused.
# No message repeats what the settings hold: a handler is named by its place (hooks.<event>[group].hooks[handler]).
$machine = @{ Starts = [Collections.Specialized.OrderedDictionary]::new([StringComparer]::Ordinal) }
$rootedPath = if ($IsWindows) { '\A[A-Za-z]:[\\/]' } else { '\A/' }
$textLimit = 2000
$regexLimit = [TimeSpan]::FromMilliseconds(250)
$plainRegex = [Text.RegularExpressions.RegexOptions]::CultureInvariant
[string[]]$handlerKeys = 'type', 'command', 'args', 'shell', 'if', 'timeout', 'async', 'asyncRewake', 'once', 'statusMessage', 'onFailure'
$eventNames = @(foreach ($known in $hookTable) { $known.Event }) + 'PreToolUse', 'PostToolUse', 'PostToolUseFailure', 'PermissionRequest', 'UserPromptSubmit', 'Notification', 'Stop', 'SubagentStart', 'SubagentStop', 'SessionStart', 'SessionEnd', 'PreCompact'
$noVariable = 'it holds a $ (a variable such as $HOME, ${HOME} or $env:USERPROFILE): what a shell puts there depends on the environment of the session, which cannot be seen from here, so no variable counts'
$noTilde = 'it holds a ~ (the home folder): what a shell puts there depends on the shell and on the environment of the session, so no home spelling counts'
function Get-Folded([string]$Text) {       # A to Z become a to z, nothing else changes
    $folded = [Text.StringBuilder]::new($Text.Length)
    foreach ($sign in $Text.ToCharArray()) { $code = [int]$sign; [void]$folded.Append($(if ($code -ge 65 -and $code -le 90) { [char]($code + 32) } else { $sign })) }
    $folded.ToString()
}
function Test-Same($Text, [string]$Want, [switch]$AnyCase) {
    if ($Text -isnot [string]) { return $false }
    if ([string]::Equals($Text, $Want, [StringComparison]::Ordinal)) { return $true }
    [bool]$AnyCase -and $Text.Length -eq $Want.Length -and [string]::Equals((Get-Folded $Text), (Get-Folded $Want), [StringComparison]::Ordinal)
}
function Test-OneOf($Text, [string[]]$List, [switch]$AnyCase) {
    if ($Text -isnot [string]) { return $false }
    if ([array]::IndexOf($List, $Text) -ge 0) { return $true }           # exact, the usual case: one step
    if ($AnyCase) { foreach ($want in $List) { if (Test-Same $Text $want -AnyCase) { return $true } } }
    $false
}
function Test-Text([string]$Text, [string]$Pattern) { [regex]::IsMatch($Text, $Pattern, $plainRegex, $regexLimit) }
# Does the text name this script file (not a longer name that only ends the same way)? No pattern: the text may be long.
function Test-Mention([string]$Text, [string]$File) {
    $at = 0
    while (($at = $Text.IndexOf($File, $at, [StringComparison]::OrdinalIgnoreCase)) -ge 0) {
        $after = $at + $File.Length
        $freeBefore = $at -eq 0 -or -not ([char]::IsLetterOrDigit($Text[$at - 1]) -or '_.-'.IndexOf($Text[$at - 1]) -ge 0)
        $freeAfter = $after -ge $Text.Length -or -not ([char]::IsLetterOrDigit($Text[$after]) -or $Text[$after].Equals([char]'_'))
        if ($freeBefore -and $freeAfter) { return $true }
        $at = $after
    }
    $false
}
function Get-Leaf([string]$Path) {         # the file name a path ends with, without dots or blanks behind it
    $trimmed = $Path.TrimEnd([char[]]'. ')
    $trimmed.Substring($trimmed.LastIndexOfAny([char[]]'\/') + 1)
}
function Find-OnPath([string]$Name) {
    if (-not $machine.ContainsKey("path:$Name")) {
        $file = if ($IsWindows) { "$Name.exe" } else { $Name }
        $machine["path:$Name"] = @(foreach ($folder in "$env:PATH" -split [IO.Path]::PathSeparator) { if ($folder.Trim()) { $at = [IO.Path]::Combine($folder.Trim().Trim('"'), $file); if ([IO.File]::Exists($at)) { $at } } })
    }
    $machine["path:$Name"]
}
# A Git Bash for Claude Code to find: named by CLAUDE_CODE_GIT_BASH_PATH (an existing bash.exe or sh.exe), or next to a
# git on the PATH. Finding none here does not prove there is none, so a line then has to work in both shells.
function Test-GitBash {
    if (-not $machine.ContainsKey('GitBash')) {
        $named = "$env:CLAUDE_CODE_GIT_BASH_PATH"
        $there = [bool]($named -and (Test-OneOf ([IO.Path]::GetFileName($named)) 'bash.exe', 'sh.exe', 'bash', 'sh' -AnyCase) -and [IO.File]::Exists($named))
        foreach ($git in @(Find-OnPath 'git')) {
            $folder = $git
            for ($up = 0; $up -lt 3 -and $folder; $up++) { $folder = [IO.Path]::GetDirectoryName($folder); if ($folder -and [IO.File]::Exists([IO.Path]::Combine($folder, 'bin', 'bash.exe'))) { $there = $true } }
        }
        $machine['GitBash'] = $there
    }
    $machine['GitBash']
}
# One line as Git Bash (sh elsewhere) splits it into words. Nothing in it may expand: a $ or a ~ outside single quotes
# is refused, an unquoted backslash too (the shell removes it), and every character that means something to the shell.
function Split-BashLine([string]$Line) {
    $words = [Collections.Generic.List[string]]::new(); $word = [Text.StringBuilder]::new(); $open = $false
    $none = [char]0; $single = [char]39; $double = [char]34; $quote = $none
    for ($i = 0; $i -lt $Line.Length; $i++) {
        $c = $Line[$i]
        if ($quote.Equals($single)) { if ($c.Equals($single)) { $quote = $none } else { [void]$word.Append($c) }; continue }
        if ($c.Equals([char]'$')) { return @{ Why = $noVariable } }
        if ($quote.Equals($double)) {
            if ($c.Equals($double)) { $quote = $none }
            elseif ($c.Equals([char]'`') -or ($c.Equals([char]'\') -and ($i + 1 -ge $Line.Length -or '$`"\'.IndexOf($Line[$i + 1]) -ge 0))) { return @{ Why = 'inside double quotes it holds a backtick, or a backslash in front of $, a quote or another backslash, which Git Bash rewrites' } }
            else { [void]$word.Append($c) }
            continue
        }
        if ($c.Equals([char]' ') -or $c.Equals([char]9)) { if ($open) { $words.Add($word.ToString()); [void]$word.Clear(); $open = $false }; continue }
        if ($c.Equals($single) -or $c.Equals($double)) { $quote = $c; $open = $true; continue }
        if ($c.Equals([char]'~')) { return @{ Why = $noTilde } }
        if ($c.Equals([char]'\')) { return @{ Why = 'it holds an unquoted backslash, which Git Bash removes (write the path with forward slashes or inside double quotes)' } }
        if (-not ([char]::IsLetterOrDigit($c) -or '_./:=+,@%-'.IndexOf($c) -ge 0)) { return @{ Why = 'outside quotes it holds a character that means something to the shell (such as ; & | < > ( ) * # or a line break)' } }
        [void]$word.Append($c); $open = $true
    }
    if (-not $quote.Equals($none)) { return @{ Why = 'a quote in it is not closed' } }
    if ($open) { $words.Add($word.ToString()) }
    @{ Words = $words; Why = '' }
}
# One line as PowerShell (pwsh, or Windows PowerShell where pwsh is missing) splits it. Nothing in it may expand: a $ or
# a ~ outside single quotes is refused; a quoted program runs only behind "&".
function Split-PowerShellLine([string]$Line) {
    $words = [Collections.Generic.List[string]]::new()
    if (Test-Text $Line '[`\r\n]|[^\p{L}\p{N}\x00-\x7F]') { return @{ Why = 'it holds a line break, a backtick or a sign outside plain ASCII (PowerShell reads typographic quotes and dashes as quotes and dashes)' } }
    $rest = $Line.Trim(); $called = $false
    $call = [regex]::Match($rest, '\A&\s+', $plainRegex, $regexLimit)
    if ($call.Success) { $called = $true; $rest = $rest.Substring($call.Length) }
    while ($rest) {
        $one = [regex]::Match($rest, '\A(?:"([^"]*)"|''([^'']*)''|([^\s"'']+))(?:\s+|\z)', $plainRegex, $regexLimit)
        if (-not $one.Success) { return @{ Why = 'a quote in it is not closed, or quoted and unquoted text touch' } }
        $rest = $rest.Substring($one.Length)
        $text = $one.Groups[1].Value + $one.Groups[2].Value + $one.Groups[3].Value
        $bare = $one.Groups[3].Success
        if (-not $words.Count -and -not $bare -and -not $called) { return @{ Why = 'it starts with a quoted text, which PowerShell prints instead of running (put & in front)' } }
        if ($one.Groups[2].Success) { $words.Add($text); continue }                                 # single quotes: exactly as written
        if ($text.Contains('$')) { return @{ Why = $noVariable } }
        if ($text.Contains('~')) { return @{ Why = $noTilde } }
        if ($bare -and $text.StartsWith('-', [StringComparison]::Ordinal)) {
            if (-not (Test-Text $text '\A-[A-Za-z]+\z')) { return @{ Why = 'it holds an unquoted switch with more than letters, which PowerShell may cut in two' } }
        } elseif ($bare -and -not (Test-Text $text '\A[\p{L}\p{N}_./\\:=+%-]*\z')) { return @{ Why = 'outside quotes it holds a character that means something to PowerShell (such as ; & | , @ # ( ) { } < >)' } }
        $words.Add($text)
    }
    @{ Words = $words; Why = '' }
}
# The words of a call, read as a plain "pwsh [switches that change nothing] -File <script>". With -Command or -NoExit in
# front, text after the script, a policy that refuses scripts or a program that is not there, the guard may never start.
function Get-PlainCall($Words) {
    $shape = 'it is not a plain "pwsh.exe -NoProfile -NonInteractive -File <script>" (in front of -File only -NoProfile, -NonInteractive, -NoLogo and -ExecutionPolicy may stand, and nothing after the script)'
    if ($Words.Count -lt 3) { return @{ Why = $shape } }
    $program = $Words[0]
    $leaf = $program.Substring($program.LastIndexOfAny([char[]]'\/') + 1)
    $windowsShell = Test-OneOf $leaf 'powershell', 'powershell.exe' -AnyCase
    if (-not $windowsShell -and -not (Test-OneOf $leaf 'pwsh', 'pwsh.exe' -AnyCase)) { return @{ Why = 'the program it starts is neither pwsh nor powershell' } }
    # A bare name is taken on trust: whether it is on the PATH of Claude Code cannot be seen from here (pwsh puts its own
    # folder on its own PATH when it starts, so this check would always find it). A path has to be full and to exist.
    if ($leaf.Length -ne $program.Length) {
        if (-not (Test-Text $program $rootedPath)) { return @{ Why = 'the program is named by a path that is not a full path' } }
        if (-not [IO.File]::Exists($program)) { return @{ Why = 'the program file it names does not exist' } }
    }
    $at = 1; $policy = $false
    while ($at -lt $Words.Count -and -not (Test-Same $Words[$at] '-File' -AnyCase)) {
        if (Test-OneOf $Words[$at] '-NoProfile', '-nop', '-NonInteractive', '-noni', '-NoLogo', '-nol' -AnyCase) { $at++; continue }
        if (-not (Test-OneOf $Words[$at] '-ExecutionPolicy', '-ep', '-ex' -AnyCase)) { return @{ Why = $shape } }
        if ($at + 1 -ge $Words.Count -or -not (Test-OneOf $Words[$at + 1] 'Bypass', 'RemoteSigned', 'Unrestricted' -AnyCase)) { return @{ Why = 'its -ExecutionPolicy is not Bypass, RemoteSigned or Unrestricted, so PowerShell may refuse the script' } }
        $policy = $true; $at += 2
    }
    if ($at -ne $Words.Count - 2) { return @{ Why = $shape } }                           # -File, the script, and nothing after it
    if (-not $policy -and $windowsShell) { return @{ Why = 'Windows PowerShell (powershell.exe) refuses every script unless its policy was changed: write pwsh.exe, or add -ExecutionPolicy Bypass' } }
    $path = $Words[$at + 1]
    if (Test-Text $path '\A[\\/]{2}') { return @{ Why = 'its script path is a network spelling, not a full path on this PC' } }
    if (-not (Test-Text $path $rootedPath)) {
        if (Test-Text $path '\A~|[$%]') { return @{ Why = 'its script path holds a home-folder or variable spelling ($HOME, %USERPROFILE%, ~, ${...}) that nothing expands there (the args form runs without a shell; a shell leaves it as written inside single quotes, and ~ inside any quotes; no shell that reads hooks knows %NAME%)' } }
        return @{ Why = 'its script path is not a full path, so what starts depends on the folder the session works in' }
    }
    @{ Path = $path; Why = '' }
}
function Get-HookStart($Hook) {
    foreach ($key in $Hook.Keys) {
        if ([array]::IndexOf($handlerKeys, $key) -lt 0 -and (Test-OneOf $key $handlerKeys -AnyCase)) { return @{ Why = 'one of its keys is written in another upper/lower case than the documentation has it ("type", "command", "args", ...), so Claude Code does not read that key' } }
    }
    if (-not (Test-Same $Hook['type'] 'command')) { return @{ Why = 'its "type" is not "command", so it starts no program' } }
    $command = $Hook['command']
    if ($command -isnot [string] -or -not $command.Trim()) { return @{ Why = 'it has no "command" text' } }
    if ($command.Length -gt $textLimit) { return @{ Why = "its ""command"" is too long to be checked (more than $textLimit characters)" } }
    if ($Hook.ContainsKey('args')) {
        $list = $Hook['args']
        if ($null -eq $list -or $list -is [string] -or $list -is [Collections.IDictionary]) { return @{ Why = 'its "args" is not a list of texts' } }
        $tooLong = @($list).Count -gt 32
        foreach ($item in $list) { if ($item -isnot [string]) { return @{ Why = 'its "args" is not a list of texts' } } elseif ($item.Length -gt $textLimit) { $tooLong = $true } }
        if ($tooLong) { return @{ Why = "its ""args"" is too long to be checked (more than 32 words, or a word of more than $textLimit characters)" } }
        return Get-PlainCall (@($command) + @($list))
    }
    $forPowerShell = Test-Same $Hook['shell'] 'powershell'; $forBash = Test-Same $Hook['shell'] 'bash'
    if ($Hook.ContainsKey('shell') -and -not $forPowerShell -and -not $forBash) { return @{ Why = 'its "shell" is neither "bash" nor "powershell"' } }
    $bashThere = -not $IsWindows -or (Test-GitBash)
    if ($forBash -and -not $bashThere) { return @{ Why = 'its "shell" is "bash", but no Git Bash was found (neither next to a git on the PATH nor named by CLAUDE_CODE_GIT_BASH_PATH)' } }
    $readers = if ($forPowerShell) { @('PowerShell') } elseif ($bashThere) { @('Git Bash') } else { @('Git Bash', 'PowerShell') }
    $path = $null
    foreach ($reader in $readers) {
        $split = if ($reader -eq 'PowerShell') { Split-PowerShellLine $command } else { Split-BashLine $command }
        $call = if ($split.Why) { $split } else { Get-PlainCall $split.Words }
        $read = if ($readers.Count -gt 1) { "it has no ""shell"" and no Git Bash was found, so Git Bash or PowerShell may read it, and read by $reader, " } else { "read by $reader, " }
        if ($call.Why) { return @{ Why = $read + $call.Why } }
        if ($null -ne $path -and -not (Test-Same $path $call.Path)) { return @{ Why = 'it has no "shell" and no Git Bash was found, and Git Bash and PowerShell would not start the same file' } }
        $path = $call.Path
    }
    @{ Path = $path; Why = '' }
}
# The script a hook handler provably starts (Path), or why it does not count (Why). A guard with many filters has as many
# handlers that differ only in their "if": the answer for one start line is worked out once and kept. The line is kept
# under its exact text (each part with its length in front, so that no two different handlers share an entry).
function Get-HookTarget($Hook) {
    $sign = [Text.StringBuilder]::new()
    foreach ($key in $Hook.Keys) { [void]$sign.Append($key.Length).Append('k').Append($key) }
    foreach ($part in @($Hook['type'], $Hook['command'], $Hook['shell']) + @($(if ($Hook['args'] -is [array]) { $Hook['args'] } else { '', $Hook.ContainsKey('args') }))) {
        if ($part -is [string]) { [void]$sign.Append($part.Length).Append('t').Append($part) } else { [void]$sign.Append('?').Append("$part".Length).Append("$part") }
    }
    $asked = $sign.ToString()
    if (-not $machine.Starts.Contains($asked)) {
        $machine.Starts[$asked] = try { Get-HookStart $Hook } catch [Management.Automation.MethodInvocationException] {
            if ($_.Exception.InnerException -isnot [Text.RegularExpressions.RegexMatchTimeoutException]) { throw }
            @{ Why = 'it could not be checked within the time limit' }
        }
    }
    $machine.Starts[$asked]
}
# A matcher, as the hooks reference reads it: '', '*' or none = everything; only letters, digits, _ - | = names that
# must be equal (case counts); anything else = a JavaScript pattern searched anywhere in the name. A pattern counts only
# when it is one that JavaScript and .NET read the same way and that cannot run long (letters, digits, _ - . ^ $ |,
# groups, and * + ? behind a single sign, never behind a group). A comma or a blank is refused: whether that is a list
# depends on the version of Claude Code.
function Get-MatcherKind($Matcher) {
    if ($Matcher -isnot [string] -or $Matcher.Length -gt 200) { return '' }
    if ($Matcher.Length -eq 0 -or (Test-Same $Matcher '*')) { return 'all' }
    if (Test-Text $Matcher '\A[A-Za-z0-9_\- ,|]*\z') { if (Test-Text $Matcher '\A[A-Za-z0-9_-]+(\|[A-Za-z0-9_-]+)*\z') { return 'names' } else { return '' } }
    $depth = 0; $before = 'start'
    for ($i = 0; $i -lt $Matcher.Length; $i++) {
        $c = $Matcher[$i]
        if ('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_- ,.'.IndexOf($c) -ge 0) { $before = 'piece' }
        elseif ($c.Equals([char]'(')) {
            $depth++; $before = 'open'
            if ($i + 1 -lt $Matcher.Length -and $Matcher[$i + 1].Equals([char]'?')) { if ($i + 2 -lt $Matcher.Length -and $Matcher[$i + 2].Equals([char]':')) { $i += 2 } else { return '' } }
        }
        elseif ($c.Equals([char]')')) { $depth--; if ($depth -lt 0) { return '' }; $before = 'group' }
        elseif ($c.Equals([char]'|')) { $before = 'bar' }
        elseif ($c.Equals([char]'^') -or $c.Equals([char]'$')) { $before = 'edge' }
        elseif ($c.Equals([char]'*') -or $c.Equals([char]'+')) { if ($before -ne 'piece') { return '' }; $before = 'count' }
        elseif ($c.Equals([char]'?')) { if ($before -eq 'piece') { $before = 'count' } elseif ($before -eq 'count') { $before = 'lazy' } else { return '' } }
        else { return '' }
    }
    if ($depth) { return '' }
    'pattern'
}
function Test-Matcher($Matcher, [string]$Need) {
    switch (Get-MatcherKind $Matcher) {
        'all' { $true }
        'names' { [array]::IndexOf($Matcher.Split([char]'|'), $Need) -ge 0 }
        'pattern' { try { [regex]::IsMatch($Need, $Matcher, $plainRegex, $regexLimit) } catch { $false } }
        default { $false }
    }
}

$rulesPath = Join-Path $Root 'CLAUDE.md'
$rules = if (Test-Path -LiteralPath $rulesPath) { Get-Content -LiteralPath $rulesPath -Raw } else { '' }
if (-not $rules) { $problems.Add('CLAUDE.md is missing or empty') }
$ruleLines = @($rules -split "`n")
# The rules are the core (CLAUDE.md) plus the rule files, which load only where their "paths:" match: a rule may live in either.
$ruleFiles = @(Get-ChildItem -LiteralPath (Join-Path $Root 'rules') -Filter *.md -File -ErrorAction SilentlyContinue | Sort-Object Name)
$allRuleLines = @($ruleLines) + @($ruleFiles | ForEach-Object { Get-Content -LiteralPath $_.FullName })
$tierLines = @($ruleFiles | Where-Object { $_.Name -eq 'lead-team.md' } | ForEach-Object { Get-Content -LiteralPath $_.FullName })      # the model tiering lives there; the roster stays in the core
function Get-RuleLine([string]$Pattern, [object[]]$Lines = $ruleLines) { "$($Lines | Where-Object { $_ -match $Pattern } | Select-Object -First 1)" }

# --- 1. the roster: 26 agent files, each with a name, tools, an explicit model and an explicit effort ---------------
$agentDir = Join-Path $Root 'agents'
$agents = @(Get-ChildItem -LiteralPath $agentDir -Filter *.md -File -ErrorAction SilentlyContinue)
if ($agents.Count -ne 26) { $problems.Add("agents: expected 26 agent files, found $($agents.Count)") }
$roster = @{}
foreach ($file in $agents) {
    $name = $file.BaseName
    $lines = @(Get-Content -LiteralPath $file.FullName)
    $end = -1
    for ($i = 1; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -eq '---') { $end = $i; break } }
    if ($lines.Count -lt 3 -or $lines[0].Trim() -ne '---' -or $end -lt 1) { $problems.Add("$($file.Name): frontmatter is missing or not closed"); continue }
    $front = @{}
    foreach ($line in $lines[1..($end - 1)]) { if ($line -match '^([A-Za-z]+):\s*(.*)$') { $front[$Matches[1]] = $Matches[2].Trim().Trim('"', "'") } }
    $roster[$name] = $front
    if ($front['name'] -ne $name) { $problems.Add("$($file.Name): name '$($front['name'])' does not match the file name") }
    if (-not $front['description']) { $problems.Add("$($file.Name): no description") }
    if (-not $front['tools']) { $problems.Add("$($file.Name): no tools list") }
    foreach ($key in 'permissionMode', 'hooks', 'isolation', 'disallowedTools') {
        if ($front.ContainsKey($key)) { $problems.Add("$($file.Name): '$key' does not belong in an agent file (permissions are the owner's; isolation is passed on the call, rules/copies-and-claims.md)") }
    }
    if ($name -eq 'project-lead') {
        if ($front['model'] -ne 'inherit') { $problems.Add("$($file.Name): the lead is the session itself and stays on 'inherit'") }
    } else {
        if ($front['model'] -notin 'fable', 'opus', 'sonnet', 'haiku') { $problems.Add("$($file.Name): model must be explicit (fable, opus, sonnet or haiku), found '$($front['model'])'") }
        if ($front['effort'] -notin 'low', 'medium', 'high', 'xhigh') { $problems.Add("$($file.Name): effort must be explicit (low, medium, high or xhigh), found '$($front['effort'])'") }
    }
}

# --- 2. who may write: reviewers hold no writing tool, writers hold Edit and Write, only the lead starts agents -------
$reviewers = Get-Ticked (Get-RuleLine 'Core Reviewers \(Read-only')
$writers = @(Get-Ticked (Get-RuleLine 'Core Writers \(Edit/Write')) + @(Get-Ticked (Get-RuleLine 'Bench Writers \(Project-dependent'))
if ($reviewers.Count -ne 9) { $problems.Add("CLAUDE.md: expected 9 names on the Core Reviewers line, found $($reviewers.Count)") }
if ($writers.Count -ne 16) { $problems.Add("CLAUDE.md: expected 16 names on the two writer lines, found $($writers.Count)") }
foreach ($name in $roster.Keys) {
    $tools = @("$($roster[$name]['tools'])" -split '\s*,\s*' | Where-Object { $_ })
    if ($name -in $reviewers) { foreach ($t in 'Edit', 'Write', 'NotebookEdit', 'Agent') { if ($tools -contains $t) { $problems.Add("$name.md: a read-only reviewer must not have the $t tool") } } }
    elseif ($name -in $writers) { foreach ($t in 'Edit', 'Write') { if ($tools -notcontains $t) { $problems.Add("$name.md: a writer needs the $t tool") } }; if ($tools -contains 'Agent') { $problems.Add("$name.md: only project-lead starts agents") } }
    elseif ($name -ne 'project-lead') { $problems.Add("CLAUDE.md lists $name neither as a writer nor as a reviewer") }
}

# --- 3. model and effort in the frontmatter equal what the tiering paragraph says --------------------------------------
$defaults = Get-RuleLine '^\s*- \*\*Defaults:\*\*' $tierLines
if (-not $defaults) { $problems.Add('the rules: the model tiering "Defaults" line was not found (it lives in rules/lead-team.md)') } else {
    $tier = $null; $named = @{}
    $tierPart = ($defaults -split 'Effort is')[0] -replace '\([^)]*\)', ''                       # words in parentheses are remarks, not tiers
    foreach ($word in (Get-Ticked $tierPart)) {
        if ($word -in 'fable', 'opus', 'sonnet', 'haiku') { $tier = $word; continue }
        if ($roster.ContainsKey($word) -and $tier) { $named[$word] = $tier }
    }
    $effortPart = if ($defaults -match 'Effort is(.*)$') { $Matches[1] } else { '' }
    $level = $null; $effortNamed = @{}                                                           # a level word, then the agents it names: "`xhigh` for `a` and `b`; `high` for ... `c`; `medium` for the rest"
    foreach ($word in (Get-Ticked ($effortPart -replace '\([^)]*\)', ''))) {
        if ($word -in 'low', 'medium', 'high', 'xhigh') { $level = $word; continue }
        if ($roster.ContainsKey($word) -and $level) { $effortNamed[$word] = $level }
    }
    foreach ($name in $roster.Keys) {
        if ($name -eq 'project-lead') { continue }
        if (-not $named.ContainsKey($name)) { $problems.Add("rules/lead-team.md: the tiering line does not place $name on a model"); continue }
        if ($named[$name] -ne $roster[$name]['model']) { $problems.Add("the tiering line (rules/lead-team.md) says $name runs on $($named[$name]), its frontmatter says $($roster[$name]['model'])") }
        $want = if ($effortNamed.ContainsKey($name)) { $effortNamed[$name] } elseif ($roster[$name]['model'] -in 'fable', 'opus') { 'high' } else { 'medium' }
        if ($effortPart -and $roster[$name]['effort'] -ne $want) { $problems.Add("the tiering line (rules/lead-team.md) gives $name effort $want, its frontmatter says $($roster[$name]['effort'])") }
    }
}

# --- 4. text an agent file must no longer carry: each line is a lesson that already cost something --------------------
$retired = [ordered]@{
    'real test device once green'         = 'only project-lead installs on the owner''s device (section 4)'
    'for owner approval'                  = 'a sub-agent cannot reach the owner: it returns to project-lead and stops (section 4)'
    'owner''s approval before coding'     = 'a sub-agent cannot reach the owner: it returns to project-lead and stops (section 4)'
    'for user approval'                   = 'deletions and overlaps are decided by project-lead (section 2)'
    'user-approved removal'               = 'deletions and overlaps are decided by project-lead (section 2)'
    '-build\.lock'                        = 'locks are taken through the shared lock tool, not described per agent (rules/builds-and-locks.md)'
    '<device>\.lock'                      = 'locks are taken through the shared lock tool, not described per agent (rules/builds-and-locks.md)'
    'wipes data on a physical phone'      = 'a sub-agent only reads from the owner''s device (rules/builds-and-locks.md)'
    'lock tool[ ,(]+CLAUDE\.md section 4' = 'the lock rules moved to ~/.claude/rules/builds-and-locks.md: name that file'
    'Verification \(CLAUDE\.md section 6' = 'the Five-Layer Pre-Delivery Verification moved to ~/.claude/rules/features-and-screens.md: name that file'
    '(?:check|tiering rule) in CLAUDE\.md section 4' = 'the copy check moved to ~/.claude/rules/copies-and-claims.md and the tiering rule to ~/.claude/rules/lead-team.md'
}
foreach ($file in $agents) {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    if (-not $text) { continue }
    foreach ($pattern in $retired.Keys) { if ($text -match $pattern) { $problems.Add("$($file.Name): still says '$($Matches[0])' -> $($retired[$pattern])") } }
    if ($file.BaseName -eq 'project-lead' -and $text -match 'with changed files') { $problems.Add("$($file.Name): reports to the owner never carry file names (section 1, Plain Words)") }
    if ($file.BaseName -in $writers -and $text -match 'via `docs/notes/<task>\.md`') { $problems.Add("$($file.Name): a writer reaches the notes file by the absolute path in its brief (a copy has no docs/notes, section 4)") }
}
if ($rules -match '(?m)^\s*\d+\.\s+Install on the real test device') { $problems.Add('CLAUDE.md: the Finish Order install step must name project-lead as the one who installs') }
foreach ($name in $roster.Keys) { if ($rules -notmatch [regex]::Escape("``$name``")) { $problems.Add("CLAUDE.md never mentions the roster agent $name") } }

# --- 5. tools and guards the rules point to exist and parse; settings parse; the guards are registered so that they run ---
foreach ($tool in 'tools\lock.ps1', 'tools\rules-check.ps1', 'tools\source-snapshot.ps1', 'tools\env-check.ps1', 'tools\backup.ps1', 'tools\copy-home.ps1') {
    if (-not (Test-Path -LiteralPath (Join-Path $Root $tool))) { $problems.Add("missing tool: ~/.claude/$($tool -replace '\\', '/')") }
}
foreach ($folder in 'tools', 'hooks') {      # a script with a syntax error never starts: a guard like that lets everything through without a word
    foreach ($script in @(Get-ChildItem -LiteralPath (Join-Path $Root $folder) -Filter *.ps1 -File -ErrorAction SilentlyContinue)) {
        $parseErrors = $null
        [void][Management.Automation.Language.Parser]::ParseFile($script.FullName, [ref]$null, [ref]$parseErrors)
        if ($parseErrors) { $problems.Add("$folder/$($script.Name) does not parse (line $($parseErrors[0].Extent.StartLineNumber): $($parseErrors[0].Message)), so it cannot run at all") }
    }
}
$localPath = Join-Path $Root 'settings.local.json'
if (Test-Path -LiteralPath $localPath -PathType Leaf) {
    try {
        $local = Get-Content -LiteralPath $localPath -Raw | ConvertFrom-Json -AsHashtable
        if ($local -is [Collections.IDictionary] -and $local.ContainsKey('disableAllHooks') -and $local['disableAllHooks']) { $problems.Add('settings.local.json: disableAllHooks is on, so no guard runs at all') }
    } catch { $problems.Add("settings.local.json does not parse as JSON: $($_.Exception.Message)") }
}
$settingsPath = Join-Path $Root 'settings.json'
if (-not (Test-Path -LiteralPath $settingsPath)) { $problems.Add('settings.json is missing') } else {
    try {
        $settings = $null; $unreadable = ''
        try { $settings = Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json -AsHashtable -NoEnumerate } catch { $unreadable = "settings.json does not parse as JSON: $($_.Exception.Message)" }
        if (-not $unreadable -and $settings -isnot [Collections.IDictionary]) { $unreadable = 'settings.json must hold one JSON object ({ ... }) at its top, not a list, a single value or nothing: no hook would be read from it' }
        if ($unreadable) { throw $unreadable }
        $commands = [Collections.Generic.List[object]]::new()
        if ($settings.ContainsKey('disableAllHooks') -and $settings['disableAllHooks']) { $problems.Add('settings.json: disableAllHooks is on, so no guard runs at all') }
        # Every registered command hook, with the script it really runs (Get-HookTarget). A mention of the script in
        # another hook's text, another event, another folder or a narrower matcher is not a registration.
        $registered = [Collections.Generic.List[object]]::new()
        $refused = [Collections.Generic.List[object]]::new()         # handlers that do not provably start anything, each with the reason
        if ($settings.ContainsKey('hooks') -and $settings['hooks'] -is [Collections.IDictionary]) {
            $eventAt = 0
            foreach ($hookEvent in $settings.hooks.Keys) {
                $eventAt++
                $groups = $settings.hooks[$hookEvent]
                # Only the name of a known event is repeated in a message; any other key is named by its position.
                $eventName = if (Test-OneOf $hookEvent $eventNames) { $hookEvent } else { "(key number $eventAt)" }
                if ($groups -is [string] -or $groups -is [Collections.IDictionary]) { $problems.Add("settings.json: hooks.$eventName must be a list of groups, so Claude Code may skip it or reject the file"); continue }
                $groupAt = -1                                        # a handler is named by its place, never by what it holds
                foreach ($group in @($groups)) {
                    $groupAt++
                    $place = 'hooks.{0}[{1}]' -f $eventName, $groupAt
                    if ($group -isnot [Collections.IDictionary]) { $problems.Add("settings.json: $place is not a group (an object with a ""hooks"" list)"); continue }
                    if (-not $group.ContainsKey('hooks') -or $group['hooks'] -is [string] -or $group['hooks'] -is [Collections.IDictionary]) {
                        $problems.Add("settings.json: $place must hold a list under ""hooks"" (also for a single handler), so Claude Code may skip it or reject the file"); continue
                    }
                    $hookAt = -1
                    foreach ($hook in @($group['hooks'])) {
                        $hookAt++
                        if ($hook -isnot [Collections.IDictionary]) { continue }
                        $words = @(@($hook['command']) + @($hook['args']) | Where-Object { $_ -is [string] -and $_ })
                        $commands.Add([pscustomobject]@{ Handler = "$place.hooks[$hookAt]"; Text = ($words -join "`n") })
                        $start = Get-HookTarget $hook
                        if ($start.Why) {
                            # Everything the handler says (whatever the keys are called), only to see which guard it names.
                            $said = @(foreach ($value in $hook.Values) { if ($value -is [string]) { $value } elseif ($value -is [array]) { $value | Where-Object { $_ -is [string] } } }) -join "`n"
                            $refused.Add([pscustomobject]@{ Event = [string]$hookEvent; Handler = "$place.hooks[$hookAt]"; Text = $said; Why = $start.Why }); continue
                        }
                        $limit = if ($hook.ContainsKey('timeout') -and $hook['timeout'] -is [ValueType] -and $hook['timeout'] -isnot [bool]) { [double]$hook['timeout'] } else { $null }
                        # A matcher that is no text stays unreadable (it lets nothing through); an "if" that is empty or no text is a filter nothing passes.
                        $matcher = if (-not $group.ContainsKey('matcher')) { '' } else { $group['matcher'] }
                        $filter = if (-not $hook.ContainsKey('if')) { '' } elseif ($hook['if'] -is [string] -and $hook['if']) { $hook['if'] } else { '?' }
                        $registered.Add([pscustomobject]@{ Event = [string]$hookEvent; Group = $place; Handler = "$place.hooks[$hookAt]"; Matcher = $matcher; Filter = $filter
                                Script = $start.Path.Replace([IO.Path]::AltDirectorySeparatorChar, [IO.Path]::DirectorySeparatorChar)
                                Async = [bool](($hook.ContainsKey('async') -and $hook['async']) -or ($hook.ContainsKey('asyncRewake') -and $hook['asyncRewake'])); Timeout = $limit
                                Once = [bool]($hook.ContainsKey('once') -and $hook['once']); OnFailure = $(if ($hook.ContainsKey('onFailure') -and $hook['onFailure'] -is [string]) { $hook['onFailure'] } else { '' }) })
                    }
                }
            }
        }
        # Script files a hook points to and that are not there. The handler is named, never the path: it comes from the settings.
        foreach ($c in $commands) {
            if ($c.Text.Length -gt 4 * $textLimit) { $notes.Add("settings.json: $($c.Handler) is too long to look for missing script files in it"); continue }
            $gone = 0
            try {
                $expanded = [regex]::Replace($c.Text, '\$\{?HOME\}?|\$env:USERPROFILE|%USERPROFILE%|(?<![\w.])~(?=[\\/])', ($HOME -replace '\\', '/').Replace('$', '$$'), 'IgnoreCase', $regexLimit)
                foreach ($m in [regex]::Matches($expanded, '[A-Za-z]:[\\/][^"''\n]*?\.(?:ps1|sh)', 'IgnoreCase', $regexLimit)) { if (-not [IO.File]::Exists($m.Value)) { $gone++ } }
            } catch [Text.RegularExpressions.RegexMatchTimeoutException], [Management.Automation.MethodInvocationException] { $notes.Add("settings.json: $($c.Handler) could not be searched for missing script files within the time limit"); continue }
            if ($gone) { $problems.Add("settings.json: $($c.Handler) points to $gone script file(s) (.ps1 or .sh) that do not exist") }
        }
        $rowsOpen = [ordered]@{}             # per script: its table rows that are not proven (a script counts when none is left)
        $lets = [Collections.Specialized.OrderedDictionary]::new([StringComparer]::Ordinal)      # per group and kind of call: does its matcher let it through (asked once)
        foreach ($row in $hookTable) {
            $file = Join-Path $Root "hooks\$($row.File)"
            if (-not (Test-Path -LiteralPath $file)) { continue }
            $full = [IO.Path]::GetFullPath($file)
            $rowsOpen[$row.File] = 1 + $(if ($rowsOpen.Contains($row.File)) { $rowsOpen[$row.File] } else { 0 })
            # Only the full path, written out, counts (either slash; on Windows any case of A to Z): a roundabout or
            # network spelling of the same file is not proof that it starts.
            $mine = @($registered | Where-Object { [string]::Equals($_.Event, $row.Event, [StringComparison]::Ordinal) -and ([string]::Equals($_.Script, $full, [StringComparison]::Ordinal) -or ($IsWindows -and (Test-Same $_.Script $full -AnyCase))) })
            if (-not $mine.Count) {
                # Why not: every handler of this event that names the script and was refused, one line per reason.
                $write = "write ""$($full -replace '\\', '/')"" as its script path, best in the args form that rules-check.ps1 -ExpectedHooks prints"
                foreach ($reason in @($refused | Where-Object { (Test-Same $_.Event $row.Event) -and (Test-Mention $_.Text $row.File) } | Group-Object -Property Why)) {
                    $more = if ($reason.Count -gt 1) { " (and $($reason.Count - 1) more)" } else { '' }
                    $problems.Add("settings.json: $($reason.Group[0].Handler)$more names hooks/$($row.File) but does not provably start it: $($reason.Name); $write")
                }
                $near = @($registered | Where-Object { (Test-Same $_.Event $row.Event) -and (Test-Same (Get-Leaf $_.Script) $row.File -AnyCase) })
                if ($near.Count) {
                    $more = if ($near.Count -gt 1) { " (and $($near.Count - 1) more)" } else { '' }
                    $problems.Add("settings.json: $($near[0].Handler)$more starts a $($row.File) in another folder or by another spelling of its path, which does not count; $write")
                }
                $problems.Add("settings.json: hooks/$($row.File) exists but no $($row.Event) hook runs it, so it does nothing"); continue
            }
            if ($mine | Where-Object { $_.Async }) { $problems.Add("settings.json: the $($row.Event) hook for hooks/$($row.File) is marked async or asyncRewake, so it runs in the background and can neither stop a call nor tell the session anything in time: take that field out"); continue }
            $once = @($mine | Where-Object { $_.Once })
            if ($once.Count) { $problems.Add("settings.json: $($once[0].Handler), the $($row.Event) hook for hooks/$($row.File), carries ""once"": that field belongs to skill hooks, where it removes a hook after its first run, so the guard is not counted as switched on until the field is taken out"); continue }
            if ($mine | Where-Object { $null -eq $_.Timeout -or $_.Timeout -lt $row.Timeout -or $_.Timeout -gt 60 }) {
                $problems.Add("settings.json: the $($row.Event) hook for hooks/$($row.File) needs a ""timeout"" of $($row.Timeout) to 60 seconds (without one a stuck guard holds a call for ten minutes; a shorter one ends the guard before it has answered)"); continue
            }
            if ($row.OnFailure -and ($mine | Where-Object { -not [string]::Equals($_.OnFailure, $row.OnFailure, [StringComparison]::Ordinal) })) {
                $problems.Add("settings.json: the $($row.Event) hook for hooks/$($row.File) needs ""onFailure"": ""$($row.OnFailure)"" on every handler (without it a guard that cannot start or is cut off at its time limit lets the call through unchecked)"); continue
            }
            # A row that names no kind of call (an event such as Stop, or a start row without kinds): on such an event a
            # handler with "if" never runs, and the row asks for no matcher, so only a handler without both counts.
            $covers = @($row.Covers | Where-Object { $_ })
            if (-not $covers.Count -and -not ($mine | Where-Object { -not $_.Filter -and $_.Matcher -is [string] -and -not $_.Matcher.Length })) {
                $problems.Add("settings.json: the $($row.Event) hook for hooks/$($row.File) ($($mine[0].Handler)) carries an ""if"", or its group a ""matcher"": on this event a handler with ""if"" never runs, and this guard has to see every occurrence, so take both out"); continue
            }
            # Each kind of call is judged by the handlers whose matcher lets that kind through: a filter for one tool
            # that sits under another tool's matcher is never asked.
            $uncovered = [Collections.Generic.List[string]]::new(); $lost = [Collections.Generic.List[string]]::new(); $narrowed = $false
            foreach ($need in $covers) {
                $forNeed = @($mine | Where-Object { $asked = "$($_.Group) $need"; if (-not $lets.Contains($asked)) { $lets[$asked] = [bool](Test-Matcher -Matcher $_.Matcher -Need $need) }; $lets[$asked] })
                if (-not $forNeed.Count) { $uncovered.Add($need); continue }
                if ($forNeed | Where-Object { -not $_.Filter }) { continue }                            # a handler without a filter sees every call of this kind
                if (-not $row.Filters) { $narrowed = $true; continue }
                $have = @($forNeed | ForEach-Object { $_.Filter })
                foreach ($filter in $row.Filters) { if ($filter.StartsWith("$need(", [StringComparison]::Ordinal) -and [array]::IndexOf($have, $filter) -lt 0) { $lost.Add($filter) } }
            }
            if ($uncovered.Count) {
                foreach ($odd in @($mine | Where-Object { -not (Get-MatcherKind $_.Matcher) } | ForEach-Object { $_.Group } | Sort-Object -Unique)) {
                    $problems.Add("settings.json: the matcher of $odd is not one that provably lets a call through (plain names joined by |, or a simple pattern; no comma, no blank, no empty name, no (?i), no [ ] { } \): write ""$($row.Matcher)""")
                }
                $problems.Add("settings.json: hooks/$($row.File) is not registered for $($uncovered -join ' and ') (a matcher is case-sensitive)"); continue
            }
            if ($narrowed) { $problems.Add("settings.json: the $($row.Event) hook for hooks/$($row.File) is narrowed by a filter, but it must see every call"); continue }
            # A guard that must see every call is registered through handlers without "if" and nothing else: old filtered
            # handlers left next to the new one would start again all at once for a command Claude Code cannot split.
            $filtered = @($mine | Where-Object { $_.Filter })
            if (-not $row.Filters -and $filtered.Count) { $problems.Add("settings.json: hooks/$($row.File) is also started by $($filtered.Count) handler(s) that carry an ""if"" ($($filtered[0].Handler)$(if ($filtered.Count -gt 1) { " and $($filtered.Count - 1) more" })): take them out, a handler without ""if"" is its whole registration (a command Claude Code cannot split starts every filtered handler at once)"); continue }
            if ($lost.Count) { $problems.Add("settings.json: hooks/$($row.File) is not started for $($lost.Count) kind(s) of command it must see, for example $(@($lost | Select-Object -First 4) -join ', ') (rules-check.ps1 -ExpectedHooks prints the full block)"); continue }
            $rowsOpen[$row.File]--
        }
        $switchedOn = @($rowsOpen.Keys | Where-Object { $rowsOpen[$_] -eq 0 })      # each script once, and only when every one of its rows holds
        $guards = if ($switchedOn.Count) { $switchedOn -join ', ' } else { 'none' }
        $overrides = @()
        if ($settings.ContainsKey('env') -and $settings['env'] -is [Collections.IDictionary]) { $overrides = @('CLAUDE_CODE_EFFORT_LEVEL', 'CLAUDE_CODE_SUBAGENT_MODEL', 'CLAUDE_CODE_SUBAGENT_EFFORT' | Where-Object { $settings['env'].ContainsKey($_) }) }
        foreach ($o in $overrides) { $problems.Add("settings.json: env.$o overrides the model or effort written in every agent file") }
        $deny = if ($settings.ContainsKey('permissions') -and $settings.permissions.ContainsKey('deny')) { @($settings.permissions.deny).Count } else { 0 }
        $ask = if ($settings.ContainsKey('permissions') -and $settings.permissions.ContainsKey('ask')) { @($settings.permissions.ask).Count } else { 0 }
        $notes.Add("settings.json parses; guards switched on: $guards; deny rules: $deny; ask rules: $ask")
    } catch { $problems.Add($(if ($unreadable) { $unreadable } else { "settings.json could not be checked to its end: an entry in it has a form this check does not know ($($_.Exception.GetType().Name) at line $($_.InvocationInfo.ScriptLineNumber) of rules-check.ps1)" })) }
}

# --- 6. the core stays short, every rule file is on the core's map, and no rule is lost, moved or changed unseen --------
# The core is loaded by every session and every sub-agent; a rule file only where its "paths:" match. Before the split the
# single file held 57,433 characters: the core's budget is under half of that, so that it cannot grow back.
$coreBudget = 26000; $ruleFileBudget = 12000
if ($rules.Length -gt $coreBudget) { $problems.Add("CLAUDE.md: the core holds $($rules.Length) characters, over its budget of $coreBudget; what not every session and sub-agent needs every time belongs in a rule file (~/.claude/rules/)") }
$mapRows = @($ruleLines | Where-Object { $_ -match '^\s*\|' }) -join "`n"
$ruleTotal = 0
foreach ($file in $ruleFiles) {
    $size = [IO.File]::ReadAllText($file.FullName).Length          # the form of its "paths:" block is checked by the inventory tool below
    $ruleTotal += $size
    if ($size -gt $ruleFileBudget) { $problems.Add("rules/$($file.Name): $size characters, over the budget of $ruleFileBudget for one rule file; split it by topic") }
    if ($mapRows -notmatch [regex]::Escape("``$($file.Name)``")) { $problems.Add("rules/$($file.Name) is not on the core's map (the table at the top of CLAUDE.md), so nobody is told when to read it") }
}
$namedBy = @{}                                                     # every rule file the rules or an agent file name must exist
$plainNames = 'lessons.md', 'readme.md', 'changelog.md', 'claude.md', 'agents.md', 'skill.md', 'memory.md'      # document names a sentence may quote
foreach ($m in [regex]::Matches(($allRuleLines -join "`n"), '`([a-z][a-z0-9-]*\.md)`')) { if ($m.Groups[1].Value -notin $plainNames) { $namedBy[$m.Groups[1].Value] = 'the rules name' } }
foreach ($file in $agents) { foreach ($m in [regex]::Matches("$(Get-Content -LiteralPath $file.FullName -Raw)", '\.claude/rules/([a-z][a-z0-9-]*\.md)')) { $namedBy[$m.Groups[1].Value] = "$($file.Name) names" } }
foreach ($name in $namedBy.Keys) { if ($name -notin @($ruleFiles | ForEach-Object { $_.Name })) { $problems.Add("$($namedBy[$name]) the rule file $name, which is not in ~/.claude/rules/") } }
$inventoryTool = Join-Path $Root 'tools\rules-inventory.ps1'       # one entry per rule sentence: none lost, none in two places
if (-not (Test-Path -LiteralPath $inventoryTool -PathType Leaf)) { $problems.Add('missing tool: ~/.claude/tools/rules-inventory.ps1 (it proves that no rule sentence was lost)') } else {
    try {
        foreach ($line in @(& $inventoryTool -Root $Root 2>&1 | ForEach-Object { "$_" })) {
            if ($line -match '^FIX\s+(.*)$') { $problems.Add($Matches[1]) } elseif ($line -match '^note\s+(.*)$') { $notes.Add($Matches[1]) }
        }
    } catch { $problems.Add("tools/rules-inventory.ps1 failed, so nothing proves that no rule sentence was lost: $($_.Exception.Message)") }
}
# The whole inventory is pinned here, outside the inventory and its tool: every entry's number, text, file, place,
# rewording and removal. Whatever is added, reworded, moved, retired, deleted or typed in by hand shows at the next check,
# at every session start, until the lead puts the new line here (rules-inventory.ps1 -Pin prints it): a recorded change
# is therefore seen, not only stored.
$inventoryAnchor = @{ Count = 620; Sha256 = 'B23295BC5A16A516CE59026583DB0174530E4AE2910352C7BFF9E6E6150DD185'; Set = '2027-01-01' }
$inventoryPath = Join-Path $Root 'tools\rules-inventory.json'
if (Test-Path -LiteralPath $inventoryPath -PathType Leaf) {
    try {
        $pinned = @([IO.File]::ReadAllText($inventoryPath) | ConvertFrom-Json -AsHashtable | Where-Object { $_ -is [Collections.IDictionary] } | Sort-Object { [int]$_['id'] })
        $joined = @($pinned | ForEach-Object { "$($_['id'])`t$($_['text'])`t$($_['in'])`t$($_['under'])`t$($_['now'])`t$($_['retired'])" }) -join "`n"
        $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($joined)))
        if ($pinned.Count -ne $inventoryAnchor.Count -or $digest -ne $inventoryAnchor.Sha256) { $problems.Add("tools/rules-inventory.json is not the state pinned on $($inventoryAnchor.Set) ($($inventoryAnchor.Count) entries then, $($pinned.Count) now): since then an entry was added, reworded, moved, retired, deleted or typed in by hand. rules-inventory.ps1 -Changes lists what is on record; when the lead intends every change, the line that rules-inventory.ps1 -Pin prints replaces the inventoryAnchor line in section 6 of rules-check.ps1; otherwise restore the rules and the inventory from ~/.claude/backups or the last backup package") }
    } catch { $problems.Add("tools/rules-inventory.json could not be compared with its pinned state: $($_.Exception.Message)") }
}
$notes.Add("CLAUDE.md (the core): $($rules.Length) of $coreBudget characters, $($ruleLines.Count) lines; $($ruleFiles.Count) rule files with $ruleTotal characters, each loaded only where it applies")

$notes | ForEach-Object { "note  $_" }
if ($problems.Count) { $problems | ForEach-Object { "FIX   $_" }; "RULES CHECK: $($problems.Count) problem(s)"; exit 1 }
"RULES CHECK PASSED ($($agents.Count) agents)"
exit 0
