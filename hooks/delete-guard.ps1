# PreToolUse guard for Bash and PowerShell: no command deletes a project folder, a folder above one, or one of the
# owner's own folders (CLAUDE.md section 2, Deletions).
#
# It reads the tool call as JSON on stdin and denies, for the lead and every sub-agent alike, a delete command
# (rm, Remove-Item and its short names, rd, rmdir, del, erase, rimraf, git rm, find ... -delete / -exec rm, xargs rm,
# [IO.Directory]::Delete, .Delete() on a folder object, a literal shutil.rmtree / fs.rmSync; also behind sudo, wsl,
# busybox, npx, cmd /c, bash -c, Start-Process)
#   1. whose target is
#      - a whole drive, the user folder or one of its own folders (Documents, Desktop, Downloads, ...), the Claude
#        setup folder or a main folder in it, the folder of the backup packages and project copies;
#      - a folder listed in ~/.claude/protected-folders.txt (one path per line), what holds it, and two levels below it;
#        a single FILE listed there is protected too, also against a pattern that would take it (*.txt);
#      - a project root (a folder with .git, or without git one with CLAUDE.md or .claude in it) or a project's .git
#        folder; the project the session works in (without git: the nearest folder at or above it with a build file);
#      - a folder that holds a project (one this guard has seen a session work in, or one a few levels below), or one
#        too large to look through for projects in time;
#      "x/*", "x/*/" and "x/**" count as x;
#   2. or which deletes, folders and all, items that reach it through a pipeline the guard cannot follow
#      (cat list | xargs rm -rf) while the command stands in such a folder.
# A variable is what the command itself sets, else what the session's environment sets, else EMPTY, which is what a
# shell does with an unset one, and the worst case is judged: "$OUT"/* is /*, and after cd "$WORK" the command still
# stands where it stood. "$OUT" alone, or "app/build/$VARIANT", deletes nothing protected when the variable is empty
# and is let through. Calls whose answer the guard can tell are followed: $(pwd), $(dirname x), ${X%/*}, ${X:-default},
# $(git rev-parse --show-toplevel), Resolve-Path / Get-Item / Split-Path / Join-Path, [Environment]::GetFolderPath.
# What stays free, because it is the lead's decision and not this guard's: a single file, a folder inside a project
# (build output, a module, a downloaded reference, another agent's copy under .claude/worktrees), a narrower pattern
# (*.tmp, find -name '*.log', a Where-Object stage), anything under the temp folder, a folder that holds no project.
# The copy a session itself works in counts as its project: it is not emptied from inside.
# It is a backstop, not a wall. Not seen: targets read from a file or made by another program (while read d; do rm
# -rf "$d"), a filter stage that filters nothing, a script file that deletes, a move, code in another language that
# does not name its folder literally, many files deleted one by one (git ls-files | xargs rm, rm dir/*.md).
# "git clean" is refused by the permission rules in settings.json, not here. A project without git, without Claude's
# files and that no session has worked in is not known as a project.
# It fails open: a call it cannot read gets no decision. If the owner wants such a folder gone, the owner deletes it.
# -TestHome / -TestTemp exist for the tests only (the hook registration passes nothing after the script).
# Tests: pwsh -NoProfile -File ~/.claude/hooks/delete-guard.tests.ps1   (run them after any change here)
param([string]$TestHome, [string]$TestTemp)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture   # tr-TR would break case-insensitive matching on I/i

function Send-Deny([string]$Reason) {
    [ordered]@{ hookSpecificOutput = [ordered]@{ hookEventName = 'PreToolUse'; permissionDecision = 'deny'; permissionDecisionReason = $Reason } } |
        ConvertTo-Json -Compress -Depth 4 -EscapeHandling EscapeNonAscii
    exit 0
}

$call = $null
try {
    try { [Console]::InputEncoding = [Text.UTF8Encoding]::new($false) } catch { $call = $null }   # a redirected stdin may refuse it
    $call = [Console]::In.ReadToEnd() | ConvertFrom-Json -AsHashtable
} catch { exit 0 }
if ($call -isnot [Collections.IDictionary]) { exit 0 }

$deleteVerbs = 'rm', 'ri', 'del', 'erase', 'rd', 'rmdir', 'remove-item', 'rimraf'
$listVerbs = 'get-childitem', 'gci', 'ls', 'dir', 'get-item', 'gi'
$filterVerbs = 'where-object', 'where', '?', 'grep', 'egrep', 'fgrep', 'select-string', 'sls', 'findstr'      # stages that pick only some items (select, head, sed, awk and sort pass everything on)
$eachVerbs = 'foreach-object', 'foreach', '%'
$moveVerbs = 'cd', 'chdir', 'set-location', 'sl', 'pushd', 'push-location', 'popd', 'pop-location'
$wrappers = 'sudo', 'doas', 'command', 'builtin', 'exec', 'time', 'nohup', 'env', 'nice', 'stdbuf', 'timeout', 'winpty', 'wsl', 'busybox', 'npx', 'bunx', 'pnpx', 'shx', 'do', 'then', 'else', 'elif', 'if', 'while', 'until', 'call', 'start', 'export', 'local', '!'
$valuedSwitch = @{      # the switches of a wrapper that take a value of their own (timeout -s KILL 60, nice -n 10, sudo -u name); "sudo -n" takes none
    sudo = '^(-u|-g|-h|-p|-C|-D|-R|-T|-U|--user|--group|--host|--prompt|--chdir)$'; doas = '^(-u|-C)$'; nice = '^(-n|--adjustment)$'; timeout = '^(-s|-k|--signal|--kill-after)$'
    env = '^(-u|-C|--unset|--chdir)$'; stdbuf = '^(-i|-o|-e)$'; wsl = '^(-d|-u|--distribution|--user|--cd)$'; npx = '^(-p|--package)$'; bunx = '^(-p|--package)$'; pnpx = '^(-p|--package)$'; time = '^(-f|-o|--format|--output)$'; exec = '^-a$'
}
$projectFiles = 'CLAUDE.md', 'settings.gradle', 'settings.gradle.kts', 'build.gradle', 'build.gradle.kts', 'package.json', 'pubspec.yaml', 'Cargo.toml', 'pyproject.toml', 'go.mod', 'composer.json', 'project.godot', 'Package.swift'      # what marks the folder a session works in as its project when there is no git
$longPrefix = '^(?:\\\\|//)[?.][\\/]'                    # \\?\C:\x and //?/C:/x are C:\x
$dataItems = [string][char]1                             # stands for what a loop variable goes through when the names come from a file or another program
$script:dataFed = $false                                 # a delete was seen whose whole target is such a name
$ownFolders = 'Documents', 'Desktop', 'Downloads', 'Pictures', 'Videos', 'Music', 'OneDrive', 'AppData', 'AppData\Local', 'AppData\Roaming', 'source', 'Projects'
$heavyFolders = 'node_modules', '.gradle', '.idea', '.venv', 'venv', '__pycache__', 'Pods'      # never a place for a project; "build" or "out" may well hold one
$narrowFind = 'name', 'iname', 'path', 'ipath', 'wholename', 'regex', 'iregex', 'mtime', 'mmin', 'newer', 'size', 'empty', 'user', 'perm'
$deleteWord = '(?i)(^|[^\w-])(rm|ri|del|erase|rd|rmdir|remove-item|find|rimraf)(\.exe)?(?![\w-])|Directory\]::Delete|\.Delete\(|rmtree|rmSync|rmdirSync'
$userHome = if ($TestHome) { $TestHome } else { $HOME }
$tempRoot = if ($TestTemp) { $TestTemp } else { [IO.Path]::GetTempPath() }
$knownFile = Join-Path $userHome '.claude\known-projects.txt'
$safeFile = Join-Path $userHome '.claude\protected-folders.txt'      # more folders the owner keeps safe (one path per line): the folder, what holds it, and two levels below it
$script:scan = [Diagnostics.Stopwatch]::new()            # one budget for looking below folders, however many targets a command names
$script:why = @{}
$script:session = @{}

function Get-Clean([string]$Path) {                       # one spelling per folder: full, without a trailing separator (a drive root keeps it)
    $full = [IO.Path]::GetFullPath(($Path -replace $longPrefix, ''))
    if ($full.Length -gt 3) { $full = $full.TrimEnd('\', '/') }
    $full
}
function Test-Same([string]$One, [string]$Other) { (Get-Clean $One).Equals((Get-Clean $Other), [StringComparison]::OrdinalIgnoreCase) }
function Test-Inside([string]$Path, [string]$Folder) {    # $Path is $Folder or lies in it
    $inner = Get-Clean $Path; $outer = Get-Clean $Folder
    $inner.Equals($outer, [StringComparison]::OrdinalIgnoreCase) -or $inner.StartsWith($outer.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)
}
function Test-ProjectRoot([string]$Folder) { [IO.Directory]::Exists((Join-Path $Folder '.git')) -or [IO.File]::Exists((Join-Path $Folder '.git')) }
function Get-ProjectAbove([string]$Folder, [bool]$Self) { # the nearest project root at or above a folder, or nothing
    $at = if ($Self) { Get-Clean $Folder } else { Split-Path -Parent (Get-Clean $Folder) }
    for ($n = 0; $at -and $n -lt 40; $n++) {
        if (Test-Inside $userHome $at) { return '' }      # the user folder and what lies above it are never "a project", whatever sits in them
        if (Test-ProjectRoot $at) { return $at }
        $at = Split-Path -Parent $at
    }
    ''
}
function Test-OwnProject([string]$Folder) {               # a project root, or a folder that carries Claude's own project files: a project without git has no history to come back from
    if (Test-ProjectRoot $Folder) { return $true }
    if (Test-Inside $Folder (Join-Path $userHome '.claude')) { return $false }      # plugins and skills carry such files as their documentation
    [IO.File]::Exists((Join-Path $Folder 'CLAUDE.md')) -or [IO.Directory]::Exists((Join-Path $Folder '.claude'))
}
function Get-MarkedAbove([string]$Folder) {               # for a session that works where there is no git: the nearest folder at or above it that holds a project file, or nothing
    $at = Get-Clean $Folder
    for ($n = 0; $at -and $n -lt 40; $n++) {
        if (Test-Inside $userHome $at) { return '' }
        if ((Test-Inside $at $tempRoot) -or (Test-Inside $at (Join-Path $userHome '.claude'))) { return '' }
        if ([IO.Directory]::Exists((Join-Path $at '.claude'))) { return $at }
        foreach ($name in $projectFiles) { if ([IO.File]::Exists((Join-Path $at $name))) { return $at } }
        $at = Split-Path -Parent $at
    }
    ''
}
function Get-SessionProject([string]$Folder) {            # the project a session works in: its git root, or without git the nearest folder with a project file
    if (-not $Folder) { return '' }
    if ($script:session.ContainsKey($Folder)) { return $script:session[$Folder] }
    $root = Get-ProjectAbove $Folder $true
    if (-not $root) { $root = Get-MarkedAbove $Folder }
    $script:session[$Folder] = $root
    $root
}
function Get-ListedFolder([string]$File) {                # the folders a list file names (one path per line)
    if (-not [IO.File]::Exists($File)) { return }
    foreach ($line in [IO.File]::ReadAllLines($File)) { if ($line.Trim() -and -not $line.StartsWith('#')) { $line.Trim() } }
}
function Get-KnownProject { Get-ListedFolder $knownFile }  # project roots a session was seen to work in
function Find-ProjectBelow([string]$Folder) {             # a project a few levels below, nothing, or '?' when the folder is too large to look through in time; bounded, so that it never holds a call up
    if (-not $script:scan.IsRunning) { $script:scan.Start() }
    $seen = 0
    $queue = [Collections.Generic.Queue[object]]::new(); $queue.Enqueue([pscustomobject]@{ Path = $Folder; Depth = 0 })
    while ($queue.Count -and $seen -lt 3000 -and $script:scan.ElapsedMilliseconds -lt 800) {
        $item = $queue.Dequeue(); $seen++
        $children = try { [IO.Directory]::GetDirectories($item.Path) } catch { @() }
        $looked = 0
        foreach ($child in $children) {
            if ((++$looked % 50) -eq 0 -and $script:scan.ElapsedMilliseconds -ge 800) { return '?' }     # a folder with thousands of children must not eat the budget either
            $name = [IO.Path]::GetFileName($child)
            if ($name -in $heavyFolders -or $name -eq '.git') { continue }
            if (Test-OwnProject $child) { return $child }
            if ($item.Depth -lt 3) { $queue.Enqueue([pscustomobject]@{ Path = $child; Depth = $item.Depth + 1 }) }
        }
    }
    if ($queue.Count) { '?' } else { '' }
}
# Why a folder must not be deleted or emptied as a whole, in words for the refusal; nothing when it may.
function Get-ProtectedReason([string]$Path, [string]$SessionFolder) {
    if ($script:why.ContainsKey($Path)) { return $script:why[$Path] }
    $reason = Get-ProtectedReasonNow $Path $SessionFolder
    $script:why[$Path] = $reason
    $reason
}
function Get-ProtectedReasonNow([string]$Path, [string]$SessionFolder) {
    if ($Path -match '^\\\\(?![?.]\\)') { return $(if ($Path -match '^\\\\[^\\]+\\[^\\]+\\?$') { 'it is a whole network share' } else { '' }) }      # a network path is never asked: an unreachable one would hold the call for long
    if (-not [IO.Directory]::Exists($Path)) { return '' }                                   # a file, or nothing there: not this guard's business
    $full = Get-Clean $Path
    if (Test-Inside $full $tempRoot) { return '' }                                          # the temp folder is free
    if ($full -match '^[A-Za-z]:\\?$') { return 'it is a whole drive' }
    if ($full -match '^[A-Za-z]:\\(Users|Windows|Program Files|Program Files \(x86\)|ProgramData)$') { return 'it is a system folder' }
    if (Test-Inside $userHome $full) { return "it is, or holds, the owner's user folder" }
    $own = [Collections.Generic.List[string]]::new()
    foreach ($name in $ownFolders) { $own.Add((Join-Path $userHome $name)) }
    if (-not $TestHome) { foreach ($special in 'MyDocuments', 'Desktop', 'MyPictures', 'MyVideos', 'MyMusic') { $place = [Environment]::GetFolderPath($special); if ($place) { $own.Add($place) } } }
    foreach ($place in $own) { if (Test-Same $full $place) { return "it is one of the owner's own folders" } }
    $setup = Join-Path $userHome '.claude'
    if ((Test-Same $full $setup) -or (Test-Same (Split-Path -Parent $full) $setup)) { return 'it is the Claude setup or one of its main folders' }
    foreach ($place in $own) {
        $packs = Join-Path $place 'Claude-Backup'
        if (Test-Inside $full $packs) {
            $below = $full.Substring((Get-Clean $packs).Length).Trim('\')
            if (-not $below -or @($below -split '\\').Count -le 2) { return 'it holds the backup packages or a project copy' }
        }
    }
    foreach ($place in @(Get-ListedFolder $safeFile)) {
        if (Test-Inside $place $full) { return 'it is, or holds, a folder the owner keeps safe' }
        if (Test-Inside $full $place) {
            $below = $full.Substring((Get-Clean $place).Length).Trim('\')
            if (@($below -split '\\').Count -le 2) { return 'it is a main part of a folder the owner keeps safe' }
        }
    }
    $mine = Get-SessionProject $SessionFolder
    if ($mine -and (Test-Inside $mine $full)) { return $(if (Test-Same $mine $full) { "it is the project '$([IO.Path]::GetFileName($mine))' this session works in" } else { "it holds the project '$([IO.Path]::GetFileName($mine))' this session works in" }) }
    if ([IO.Path]::GetFileName($full) -eq '.git') { return $(if ($full -match '\\node_modules\\') { '' } else { "it is a project's whole history (.git)" }) }
    $knownRoots = @(Get-KnownProject)
    foreach ($known in $knownRoots) { if ((Test-Inside $known $full) -and [IO.Directory]::Exists($known) -and ((Test-OwnProject $known) -or (Test-Same (Get-MarkedAbove $known) $known))) { return $(if (Test-Same $known $full) { "it is the project '$([IO.Path]::GetFileName($known))'" } else { "it holds the project '$([IO.Path]::GetFileName($known))'" }) } }      # a project a session was seen to work in, also when it lies inside another project
    if (Get-ProjectAbove $full $false) { return '' }                                        # a folder inside a project (an agent's copy, a submodule, a downloaded reference): the lead's decision
    if (Test-OwnProject $full) { return "it is the project '$([IO.Path]::GetFileName($full))'" }
    $below = Find-ProjectBelow $full
    if ($below -eq '?') { return 'it is too large to look through for projects in time (delete it one named folder at a time)' }
    if ($below) { return "it holds the project '$([IO.Path]::GetFileName($below))'" }
    ''
}
function Get-Whole([string]$Operand) {                    # "x/*", "x/*/", "x/**" and "*" mean everything in x; a narrower pattern (*.tmp) is not a wholesale delete
    $all = [regex]::Match($Operand, '^(?<base>.*?)(?<sep>[\\/]?)(?<leaf>(?:\{\*,\.\*\}|\*\.\*|\.\*|\.\[!\.\]\*|\*{1,2})(?:[\\/]\*{0,2})*[\\/]?)$')
    if ($all.Success) {
        if ($all.Groups['base'].Value) { return $all.Groups['base'].Value }
        if ($all.Groups['sep'].Value) { return $all.Groups['sep'].Value }
        return '.'
    }
    if ($Operand -match '[*?\[]') { return $null }
    $Operand
}
function Expand-Brace([string]$Word) {                    # a{b,c}d -> abd acd (bash); a word without such a group comes back as it is
    $group = [regex]::Match($Word, '(?<!\$)\{([^{}]*,[^{}]*)\}')
    if (-not $group.Success) { return $Word }
    foreach ($part in ($group.Groups[1].Value -split ',')) { Expand-Brace ($Word.Substring(0, $group.Index) + $part + $Word.Substring($group.Index + $group.Length)) }
}
# A word with everything the guard knows filled in. What it cannot know (an unset variable, the answer of a call) is
# taken as EMPTY: that is what a shell does with an unset variable, and the worst case is what gets judged
# ("$OUT"/* becomes /*). $null: nothing is left to judge ("$OUT" alone deletes nothing when OUT is empty).
function Get-KnownValue([string]$Name, $State) {          # what a variable holds as far as the guard can know, or $null
    if ($State.Vars.ContainsKey($Name)) { return [string]$State.Vars[$Name] }
    if ($Name -match '^(HOME|USERPROFILE)$') { return $userHome }
    if ($Name -match '^(TMPDIR|TEMP|TMP)$') { return $tempRoot.TrimEnd('\', '/') }
    if ($Name -eq 'PWD') { return $(if ($State.Current) { $State.Current } else { $null }) }
    if ($Name -eq 'OLDPWD') { return $(if ($State.Previous) { $State.Previous } else { $null }) }
    if ($Name -eq 'LOCALAPPDATA') { return (Join-Path $userHome 'AppData\Local') }
    if ($Name -eq 'APPDATA') { return (Join-Path $userHome 'AppData\Roaming') }
    if ($Name -eq '__GITTOP') { $top = Get-ProjectAbove $(if ($State.Current) { $State.Current } else { $State.Session }) $true; return $(if ($top) { $top } else { $null }) }
    if ($Name -eq '_') { return $null }
    $given = [Environment]::GetEnvironmentVariable($Name)      # what the session's own environment sets is what the command will see too
    if ($given) { $given } else { $null }
}
function Expand-Word([string]$Word, $State) {
    $w = $Word.Trim()
    if (-not $w) { return $null }
    $w = [regex]::Replace($w, '\$\{([A-Za-z_]\w*)(:?[-=+]|%%?|##?)([^{}]*)\}', {      # ${X:-default}  ${X%/*}  ${X##*/}: what bash makes of a variable, as far as X is known
            param($found)
            $value = Get-KnownValue $found.Groups[1].Value $State
            $op = $found.Groups[2].Value; $arg = $found.Groups[3].Value
            if ($op -match '^:?[-=]$') { if ($value) { return $value }; return $arg }        # the default is what counts when the variable is not known
            if ($op -match '^:?\+$') { return $arg }
            if (-not $value) { return '' }
            if ($op -match '^%' -and $arg -match '^[\\/]\*$') { return ($value -replace '[\\/][^\\/]*$', '') }      # ${X%/*}: the folder above
            if ($op -match '^#' -and $arg -match '^\*[\\/]$') { return ($value -replace '^.*[\\/]', '') }           # ${X##*/}: the last name
            $value
        })
    for ($round = 0; $round -lt 5; $round++) {                                                # what the command itself set comes first, also over a name the environment knows (tmp=...)
        $before = $w
        foreach ($found in [regex]::Matches($w, '\$\{?([A-Za-z_]\w*)\}?')) { $name = $found.Groups[1].Value; if ($State.Vars.ContainsKey($name)) { $w = $w.Replace($found.Value, [string]$State.Vars[$name]) } }
        if ($w -ceq $before) { break }
    }
    $w = $w -replace '^~(?=$|[\\/])', $userHome.Replace('$', '$$')
    $w = $w -replace '(?i)\$env:USERPROFILE(?!\w)|%USERPROFILE%|\$\{?(HOME|USERPROFILE)\}?(?!\w)|\$env:HOMEDRIVE\$env:HOMEPATH', $userHome.Replace('$', '$$')
    $w = $w -replace '(?i)\$env:LOCALAPPDATA(?!\w)|%LOCALAPPDATA%', (Join-Path $userHome 'AppData\Local').Replace('$', '$$')
    $w = $w -replace '(?i)\$env:APPDATA(?!\w)|%APPDATA%', (Join-Path $userHome 'AppData\Roaming').Replace('$', '$$')
    $w = $w -replace '(?i)\$env:TE?MP(?!\w)|%TE?MP%|\$\{?(TMPDIR|TEMP|TMP)\}?(?!\w)', $tempRoot.TrimEnd('\', '/').Replace('$', '$$')
    if ($State.Current) { $w = $w -replace '(?i)\$\{?PWD\}?(?!\w)', $State.Current.Replace('$', '$$') }
    if ($State.Previous) { $w = $w -replace '(?i)\$\{?OLDPWD\}?(?!\w)', $State.Previous.Replace('$', '$$') }
    if ($w -match '\$\{\w+:\?[^}]*\}') { return $null }                                       # ${X:?}: the shell itself stops when X is empty
    if ($w -match '\$\{?__GITTOP\}?') { $top = Get-KnownValue '__GITTOP' $State; $w = $w -replace '\$\{?__GITTOP\}?', $(if ($top) { $top.Replace('$', '$$') } else { '' }) }
    $fromEnvironment = { param($found) $name = $found.Groups[1].Value + $found.Groups[2].Value; $given = if ($name -in '_', 'PWD', 'OLDPWD') { '' } else { [Environment]::GetEnvironmentVariable($name) }; if ($given) { $given } else { $found.Value } }      # where the command stands is followed here, not taken from the guard's own start
    if ($State.Bash) { $w = [regex]::Replace($w, '\$\{([A-Za-z_]\w*)\}|\$([A-Za-z_]\w*)(?![\w:])', $fromEnvironment) }      # a name the session's environment sets (in PowerShell "$name" is no environment variable)
    $w = [regex]::Replace($w, '(?i)\$env:(\w+)|%(\w+)%', $fromEnvironment)
    $w = [regex]::Replace($w, '\$\([^()]*\)|\$\{[^}]*\}|\$[A-Za-z_][\w:.]*|\$[0-9@*#?!_]|`[^`]*`|%\w+%', '')
    if (-not $w.Trim() -or $w -match '[$`]') { return $null }
    $w
}
# What an expanded word names: Path (a full path), or nothing (not a folder of this PC that the guard knows).
function Resolve-Target([string]$Word, $State) {
    $w = $Word.Trim()
    $nothing = [pscustomobject]@{ Path = ''; Unknown = $false }
    if (-not $w) { return $nothing }
    $w = $w -replace $longPrefix, ''
    if ($w -eq '/') { return [pscustomobject]@{ Path = [IO.Path]::GetPathRoot($(if ($State.Current) { $State.Current } else { $userHome })); Unknown = $false } }      # the root of everything a POSIX shell can reach
    if ($w -match '^/([A-Za-z])(/.*)?$') { $drive = $Matches[1]; $rest = $Matches[2]; $w = $drive.ToUpperInvariant() + ':' + $(if ($rest) { $rest } else { '/' }) }      # /c/Users -> C:/Users
    elseif ($w -match '^/tmp(/.*)?$') { $rest = $Matches[1]; $w = $tempRoot.TrimEnd('\', '/') + $rest }
    elseif ($w -match '^/(?![/\\])') { return $nothing }                                      # another POSIX root: not a folder this guard knows
    $w = $w -replace '/', '\'
    if ($w -match '^[A-Za-z]:$') { $w += '\' }                                                # "C:" alone is taken as the whole drive, the worst it can mean
    try {
        if ($w -match '^[A-Za-z]:' -or $w.StartsWith('\\')) { return [pscustomobject]@{ Path = [IO.Path]::GetFullPath($w); Unknown = $false } }
        if (-not $State.Current) { return [pscustomobject]@{ Path = ''; Unknown = $true } }                    # a relative name after a "cd" the guard could not follow
        [pscustomobject]@{ Path = [IO.Path]::GetFullPath((Join-Path $State.Current $w)); Unknown = $false }
    } catch { $nothing }
}
# The text as simple commands, in order. Words: quotes dropped, a quoted part keeps its spaces, $(...) and ${...}
# stay inside their word. Sep: ';' or '|' (what stood before the command). Mark: '(' ')' '{' '}' for a marker instead of a command.
function Get-CommandList([string]$Text, [bool]$Bash) {
    $words = [Collections.Generic.List[string]]::new(); $sb = [Text.StringBuilder]::new(); $has = $false; $sep = ';'
    $waiting = [Collections.Generic.List[string]]::new()      # here-document end marks whose bodies start after this line
    $n = $Text.Length; $i = 0
    while ($i -le $n) {
        $c = if ($i -lt $n) { $Text[$i] } else { [char]10 }
        $next = if ($i + 1 -lt $n) { $Text[$i + 1] } else { [char]0 }
        if ($c -eq "'") {                                                                    # '...': as written ('' is one ' in PowerShell)
            $has = $true; $i++
            while ($i -lt $n) { if ($Text[$i] -eq "'") { if (-not $Bash -and $i + 1 -lt $n -and $Text[$i + 1] -eq "'") { [void]$sb.Append("'"); $i += 2; continue }; break }; [void]$sb.Append($Text[$i]); $i++ }
            $i++; continue
        }
        if ($c -eq '"') {                                                                    # "...": \" (bash) and `" or "" (PowerShell) are a quote inside it
            $has = $true; $i++
            while ($i -lt $n) {
                $q = $Text[$i]
                if ($q -eq '"') { if (-not $Bash -and $i + 1 -lt $n -and $Text[$i + 1] -eq '"') { [void]$sb.Append('"'); $i += 2; continue }; break }
                if ($Bash -and $q -eq '\' -and $i + 1 -lt $n -and '"\$`'.IndexOf($Text[$i + 1]) -ge 0) { [void]$sb.Append($Text[$i + 1]); $i += 2; continue }      # in bash only these four are escaped inside "..."; "C:\Users" keeps its backslashes
                if ($Bash -and $q -eq '\' -and $i + 1 -lt $n -and ($Text[$i + 1] -eq [char]10 -or $Text[$i + 1] -eq [char]13)) { $i += 2; continue }
                if (-not $Bash -and $q -eq '`' -and $i + 1 -lt $n) { if ($Text[$i + 1] -ne [char]10 -and $Text[$i + 1] -ne [char]13) { [void]$sb.Append($Text[$i + 1]) }; $i += 2; continue }
                [void]$sb.Append($q); $i++
            }
            $i++; continue
        }
        if (-not $Bash -and $c -eq '@' -and ($next -eq "'" -or $next -eq '"')) {             # a PowerShell here-string: its lines are text
            $end = $Text.IndexOf("`n" + $next + '@', $i + 2)
            if ($end -ge 0) { $has = $true; [void]$sb.Append('text'); $i = $end + 3; continue }
        }
        if ($c -eq '#' -and -not $has) { while ($i -lt $n -and $Text[$i] -ne [char]10) { $i++ }; continue }      # a comment runs to the end of its line
        if ((($Bash -and $c -eq '\') -or (-not $Bash -and $c -eq '`')) -and ($next -eq [char]10 -or $next -eq [char]13)) {      # the line goes on
            $i += 2; if ($next -eq [char]13 -and $i -lt $n -and $Text[$i] -eq [char]10) { $i++ }
            if ($has) { $words.Add($sb.ToString()); [void]$sb.Clear(); $has = $false }
            continue
        }
        if ((($Bash -and $c -eq '\') -or (-not $Bash -and $c -eq '`')) -and $i + 1 -lt $n) { [void]$sb.Append($next); $has = $true; $i += 2; continue }      # an escaped character is itself (My\ App)
        if ($c -eq '$' -and ($next -eq '(' -or $next -eq '{')) {                             # $(...) and ${...} stay inside the word
            $open = $next; $close = if ($next -eq '(') { ')' } else { '}' }; $depth = 0; $j = $i + 1
            while ($j -lt $n) { if ($Text[$j] -eq $open) { $depth++ } elseif ($Text[$j] -eq $close) { $depth--; if ($depth -eq 0) { break } }; $j++ }
            [void]$sb.Append($Text, $i, [math]::Min($j, $n - 1) - $i + 1); $has = $true; $i = $j + 1; continue
        }
        if ($Bash -and $c -eq '<' -and $next -eq '<' -and -not ($i + 2 -lt $n -and $Text[$i + 2] -eq '<')) {      # << MARK: the lines up to MARK are text
            $mark = [regex]::Match($Text.Substring($i), '^<<[-~]?\s*(["'']?)([\w.-]+)\1')
            if ($mark.Success) { $waiting.Add($mark.Groups[2].Value); if ($has) { $words.Add($sb.ToString()); [void]$sb.Clear(); $has = $false }; $i += $mark.Length; continue }
        }
        if ($c -eq '>' -or $c -eq '<') {                                                     # a redirection and its target are not words of the command
            if ($has -and $sb.ToString() -match $(if ($Bash) { '^[0-9&]+$' } else { '^[0-9*]+$' })) { [void]$sb.Clear(); $has = $false }      # 2> (and *> in PowerShell) name a stream, not a target; in bash "*>" is a target followed by an arrow
            elseif ($has) { $words.Add($sb.ToString()); [void]$sb.Clear(); $has = $false }
            $arrow = [regex]::Match($Text.Substring($i), '^[<>]{1,3}(&\d+|&-)?')
            $i += $arrow.Length
            if (-not $arrow.Groups[1].Success) {
                while ($i -lt $n -and ($Text[$i] -eq ' ' -or $Text[$i] -eq [char]9)) { $i++ }
                if ($i -lt $n -and ($Text[$i] -eq '"' -or $Text[$i] -eq "'")) { $quote = $Text[$i]; $i++; while ($i -lt $n -and $Text[$i] -ne $quote) { $i++ }; $i++ }
                else { while ($i -lt $n -and -not [char]::IsWhiteSpace($Text[$i]) -and ';|&()'.IndexOf($Text[$i]) -lt 0) { $i++ } }
            }
            continue
        }
        if ($c -eq '&' -and $next -eq '>') { $i++; continue }                                # &> file: the arrow is handled next
        if ($Bash -and $c -eq '(' -and $next -eq '(' -and -not $has) {                       # (( 1 << 2 )): arithmetic, so "<<" inside it starts no here-document
            $close = $Text.IndexOf('))', $i + 2)
            if ($close -gt 0) { $sum = $Text.Substring($i + 2, $close - $i - 2); if ($sum -notmatch $deleteWord -and $sum.IndexOf([char]10) -lt 0) { $i = $close + 2; continue } }
        }
        if ($c -eq '{' -and $next -eq '}') { [void]$sb.Append('{}'); $has = $true; $i += 2; continue }      # {} is a word of find -exec and xargs -I
        if ($c -eq '{') {                                                                    # a{b,c} is one word (bash); otherwise a block starts
            $j = $i + 1; $comma = $false; $plain = $true; $inside = [char]0
            while ($j -lt $n -and ($inside -ne [char]0 -or $Text[$j] -ne '}')) {
                $b = $Text[$j]
                if ($inside -ne [char]0) { if ($b -eq $inside) { $inside = [char]0 } }
                elseif ($b -eq '"' -or $b -eq "'") { $inside = $b }
                elseif ($b -eq ',') { $comma = $true }
                elseif ([char]::IsWhiteSpace($b) -or $b -eq '{' -or $b -eq ';') { $plain = $false; break }
                $j++
            }
            if ($j -lt $n -and $comma -and $plain) { [void]$sb.Append((($Text.Substring($i, $j - $i + 1)) -replace '["'']', '')); $has = $true; $i = $j + 1; continue }
        }
        $ends = $c -eq ';' -or $c -eq '|' -or $c -eq '&' -or $c -eq [char]10 -or $c -eq [char]13 -or $c -eq '(' -or $c -eq ')' -or $c -eq '{' -or $c -eq '}'
        if ($ends -or [char]::IsWhiteSpace($c)) {
            if ($has) { $words.Add($sb.ToString()); [void]$sb.Clear(); $has = $false }
            if ($ends) {
                $hadWords = [bool]$words.Count
                if ($hadWords) { [pscustomobject]@{ Words = $words.ToArray(); Sep = $sep; Mark = '' }; $words.Clear() }
                if ($c -eq '|' -and $next -ne '|' -and -not ($i -gt 0 -and $Text[$i - 1] -eq '|')) { $sep = '|' }
                elseif ($c -eq [char]10 -or $c -eq [char]13) { if ($hadWords) { $sep = ';' } }                 # a line end right after a pipe does not end the pipeline
                else { $sep = ';' }
                if ('(){}'.IndexOf($c) -ge 0) { [pscustomobject]@{ Words = @(); Sep = ';'; Mark = [string]$c } }
                if ($c -eq [char]10 -and $waiting.Count) {                                   # the bodies of here-documents opened on this line are text, not commands of this line
                    foreach ($mark in $waiting) {
                        $from = $i + 1; $bodyStart = $from; $bodyEnd = $n; $found = $false
                        while ($from -lt $n) { $to = $Text.IndexOf([char]10, $from); if ($to -lt 0) { $to = $n }; $line = $Text.Substring($from, $to - $from).Trim(); if ($line -eq $mark) { $bodyEnd = $from; $from = $to + 1; $found = $true; break }; $from = $to + 1 }
                        [pscustomobject]@{ Words = @(); Sep = ';'; Mark = '<<'; Body = $Text.Substring($bodyStart, [math]::Max(0, $bodyEnd - $bodyStart)) }      # judged as commands only when a shell reads it
                        $i = if ($found) { $from - 1 } else { $n }
                    }
                    $waiting.Clear()
                }
            }
            $i++; continue
        }
        [void]$sb.Append($c); $has = $true; $i++
    }
}
function Get-VerbName([string]$Word) { ([IO.Path]::GetFileName(($Word -replace '\\', '/'))).ToLowerInvariant() -replace '\.exe$', '' }
function Get-PathOperand([string[]]$Words, [string]$Verb) {     # the words of a delete, list or move command that name what it works on
    $skip = $false
    for ($i = 1; $i -lt $Words.Count; $i++) {
        $w = $Words[$i]
        if ($skip) { $skip = $false; continue }
        if ($w -eq '--') { continue }
        if ($w -match '^-(Path|LiteralPath|lp|pa):(.+)$') { $Matches[2]; continue }
        if ($w -match '^-(Include|Exclude|Filter|Depth|ErrorAction|ea|ErrorVariable|ev|WarningAction|wa|InformationAction|Stream|Credential|StackName)$') { $skip = $true; continue }     # their value is not a target
        if ($w -match '^-' -and $w -ne '-') { continue }                                     # a flag ("cd -" is a place, not a flag)
        if ($Verb -in 'rd', 'rmdir', 'del', 'erase' -and $w -match '^/[A-Za-z?](:[A-Za-z-]+)?$') { continue }                                                  # cmd switches: /s /q /f /a:h
        if ($w -match '^@\(?$|^\)$') { continue }
        if ($w -match '\{') { $w; continue }                                                 # a{b,c}: the commas belong to the brace list
        foreach ($piece in ($w -split ',')) { if ($piece.Trim()) { $piece.Trim() } }
    }
}
function Test-Narrowed([string[]]$Words, [string]$Verb) {     # does the command pick only some of what is there?
    if ($Verb -eq 'find') {
        for ($i = 1; $i -lt $Words.Count; $i++) {
            if ($Words[$i] -cmatch '^-(\w+)$' -and $Matches[1] -cin $narrowFind) {
                $negated = $Words[$i - 1] -in '!', '-not'
                $value = if ($i + 1 -lt $Words.Count) { $Words[$i + 1] } else { '' }
                if (-not $negated -and $value -notin '*', '*.*', '.*') { return $true }
            }
        }
        return $false
    }
    for ($i = 1; $i -lt $Words.Count; $i++) { if ($Words[$i] -match '^-(Include|Filter)$' -and $i + 1 -lt $Words.Count -and $Words[$i + 1] -notin '*', '*.*') { return $true } }
    $false
}
function Copy-State($State) {
    @{ Current = $State.Current; Previous = $State.Previous; Stack = [Collections.Generic.List[string]]::new([string[]]@($State.Stack)); Vars = $State.Vars.Clone(); Loops = $State.Loops.Clone(); Session = $State.Session; Bash = $State.Bash }
}
function Get-StandRisk($State) {                          # why nothing may be emptied where the command stands, or nothing
    $stand = if ($State.Current) { $State.Current } else { $State.Session }
    if (-not $stand) { return '' }
    $why = Get-ProtectedReason $stand $State.Session
    if ($why) { "$stand|$why" } else { '' }
}
function Get-KeptFile([string]$Word, $State) {            # the single file from the owner's safe list that this name or pattern would delete, or nothing
    $listed = @(Get-ListedFolder $safeFile | Where-Object { [IO.File]::Exists($_) })
    if (-not $listed.Count) { return '' }
    $cut = [regex]::Match($Word, '^(?<dir>.*?)[\\/]?(?<leaf>[^\\/]*)$')
    $dir = $cut.Groups['dir'].Value; $leaf = $cut.Groups['leaf'].Value
    if (-not $leaf -or $dir -match '[*?\[]') { return '' }
    $folder = (Resolve-Target $(if ($dir) { $dir } else { '.' }) $State).Path
    if (-not $folder) { return '' }
    foreach ($file in $listed) { if ((Test-Same (Split-Path -Parent $file) $folder) -and ([IO.Path]::GetFileName($file) -like $leaf)) { return $file } }
    ''
}
# One target word of a delete: "<folder>|<reason>|target" (or "<file>|<reason>|file") when it must be refused, or nothing.
function Get-WordRefusal([string]$Word, $State, [int]$Depth) {
    foreach ($one in @(Expand-Brace $Word)) {
        $loop = $null
        foreach ($found in [regex]::Matches($one, '\$\{?([A-Za-z_]\w*)\}?(\.(FullName|Name|Path|PSPath))?')) { if ($State.Loops.ContainsKey($found.Groups[1].Value) -and -not $State.Vars.ContainsKey($found.Groups[1].Value)) { $loop = $found; break } }
        if ($loop -and $Depth -lt 3) {                                                       # the variable of a loop stands for each thing the loop goes through
            foreach ($item in @($State.Loops[$loop.Groups[1].Value])) {
                if ([string]$item -ceq $dataItems) {                                         # names from a file or another program
                    if ($one.Trim() -ceq $loop.Value) { $script:dataFed = $true; continue }  # the whole target is such a name: the caller decides by where the command stands
                    $item = ''                                                               # with something written around it, the written part is what gets judged
                }
                $inner = Get-WordRefusal -Word ($one.Replace($loop.Value, [string]$item)) -State $State -Depth ($Depth + 1); if ($inner) { return $inner }
            }
            continue
        }
        $filled = Expand-Word $one $State
        if ($null -eq $filled) { continue }                                                  # nothing left to judge
        $whole = Get-Whole ($filled -replace $longPrefix, '')                                 # \\?\C:\x is C:\x
        if ($null -eq $whole) {                                                              # a narrower pattern: free, unless it takes a file the owner keeps safe with it
            $kept = Get-KeptFile ($filled -replace $longPrefix, '') $State
            if ($kept) { return "$kept|it is a file the owner keeps safe|file" }
            continue
        }
        $target = Resolve-Target $whole $State
        if ($target.Path) {
            $kept = Get-KeptFile $target.Path $State
            if ($kept) { return "$kept|it is a file the owner keeps safe|file" }
            $why = Get-ProtectedReason $target.Path $State.Session; if ($why) { return "$($target.Path)|$why|target" }
        }
    }
    ''
}
function Test-Recursive([string[]]$Words, [bool]$Bash) {      # does the delete go into folders?
    foreach ($w in $Words) {
        if ($w -match '^/s$' -or $w -ceq '--recursive' -or $w -match '^-r(ec\w*)?$') { return $true }
        if ($Bash -and $w -cmatch '^-[A-Za-z]*[rR][A-Za-z]*$') { return $true }
    }
    $false
}
function Get-ListTarget([string[]]$Words, [string]$Verb) {    # what a listing command hands on, as delete targets: every item of a folder is the folder itself
    if ($Verb -eq 'find') {
        if (Test-Narrowed $Words 'find') { return }
        $firstFlag = -1
        for ($i = 1; $i -lt $Words.Count; $i++) { if ($Words[$i] -match '^[-!(]') { $firstFlag = $i; break } }
        $from = if ($firstFlag -gt 1) { @($Words[1..($firstFlag - 1)]) } elseif ($firstFlag -lt 0 -and $Words.Count -gt 1) { @($Words | Select-Object -Skip 1) } else { @() }
        if ($from.Count) { foreach ($one in $from) { "$one/*" } } else { './*' }
        return
    }
    if (Test-Narrowed $Words $Verb) { return }
    $from = @(Get-PathOperand $Words $Verb)
    if ($from.Count) { foreach ($one in $from) { if ($Verb -in 'get-item', 'gi') { $one } else { "$one/*" } } } else { './*' }
}
# The refusal for a command text ("<folder>|<reason>|<kind>"), or nothing. $State follows "cd" and what the text sets.
function Get-Refusal([string]$Text, [bool]$Bash, $State, [int]$Depth) {
    $Text = [regex]::Replace($Text, '(?i)\$\(\s*(pwd|Get-Location|gl|Resolve-Path\s+\.)\s*\)(\.Path)?|`pwd`|\(\s*(Get-Location|pwd|gl|Resolve-Path\s+\.)\s*\)(\.Path)?|\$PWD\.Path|\$\(\s*\$PWD\s*\)|%CD%', '$$PWD')
    $Text = [regex]::Replace($Text, '(?i)\$\(\s*(\$env:\w+)\s*\)|\$\{(env:\w+)\}', { param($found) if ($found.Groups[1].Success) { $found.Groups[1].Value } else { '$' + $found.Groups[2].Value } })
    $State.Bash = $Bash
    $named = '(?:"([^"()]+)"|''([^''()]+)''|([^\s"''()]+))'                                  # one path argument: "x y", 'x y' or x
    # calls whose answer the guard can tell: the folder above, the same folder spelled out, the top of the project
    $Text = [regex]::Replace($Text, '\$\(\s*dirname\s+(?:--\s+)?' + $named + '\s*\)', '$1$2$3/..')
    $Text = [regex]::Replace($Text, '\$\(\s*(?:realpath|readlink\s+-f|cygpath(?:\s+-\w+)*)\s+(?:--\s+)?' + $named + '\s*\)', '$1$2$3')
    $Text = [regex]::Replace($Text, '\$\(\s*git\s+rev-parse\s+--show-toplevel\s*\)|`git\s+rev-parse\s+--show-toplevel`', '$$__GITTOP')
    if (-not $Bash) {
        # deletes that are a method call on a folder object: (Get-Item x).Delete($true), [IO.DirectoryInfo]::new('x').Delete($true)
        foreach ($found in [regex]::Matches($Text, '(?i)\(\s*(Get-Item|gi|Get-ChildItem|gci|ls|dir)\s+(?:-(?:Literal)?Path\s+)?' + $named + '[^()]*\)\.Delete\(')) {
            $what = $found.Groups[2].Value + $found.Groups[3].Value + $found.Groups[4].Value
            if ($found.Groups[1].Value -notmatch '^(?i)(Get-Item|gi)$') { $what = "$what/*" }
            $inner = Get-WordRefusal -Word $what -State $State -Depth 0
            if ($inner) { return $inner }
        }
        foreach ($found in [regex]::Matches($Text, '(?i)IO\.DirectoryInfo\]?\s*(?:::new\s*\(\s*|\(\s*)?["'']([^"'']+)["''][^;|\r\n]*?\.Delete\(')) {
            $inner = Get-WordRefusal -Word $found.Groups[1].Value -State $State -Depth 0
            if ($inner) { return $inner }
        }
        $Text = [regex]::Replace($Text, '(?i)\$?\(\s*(?:Resolve-Path|rvpa|Convert-Path|cvpa|Get-Item|gi)\s+(?:-(?:Literal)?Path\s+)?' + $named + '\s*\)(?:\.(?:Path|FullName|ProviderPath))?', '"$1$2$3"')
        $Text = [regex]::Replace($Text, '(?i)\[(?:System\.)?Environment\]::GetFolderPath\(\s*(?:\[(?:System\.)?Environment\+SpecialFolder\]::(\w+)|["''](\w+)["''])\s*\)', {
                param($found)
                $below = switch -Regex ($found.Groups[1].Value + $found.Groups[2].Value) {
                    '^(MyDocuments|Personal)$' { 'Documents'; break } '^Desktop(Directory)?$' { 'Desktop'; break } '^UserProfile$' { ''; break } '^ApplicationData$' { 'AppData\Roaming'; break }
                    '^LocalApplicationData$' { 'AppData\Local'; break } '^MyPictures$' { 'Pictures'; break } '^MyMusic$' { 'Music'; break } '^MyVideos$' { 'Videos'; break } default { $null }
                }
                if ($null -eq $below) { $found.Value } else { '"' + $(if ($below) { Join-Path $userHome $below } else { $userHome }) + '"' }
            })
    }
    if ($Depth -lt 3) {                                                                      # a command inside $( ) runs too
        foreach ($found in [regex]::Matches($Text, '\$\(([^()]+)\)')) {
            if ($found.Groups[1].Value -match $deleteWord) { $inner = Get-Refusal -Text $found.Groups[1].Value -Bash $Bash -State (Copy-State $State) -Depth ($Depth + 1); if ($inner) { return $inner } }
        }
    }
    foreach ($found in [regex]::Matches($Text, '(?i)\[(?:System\.)?IO\.Directory\]::Delete\(\s*(?:["'']([^"'']+)["'']|([^,)\s]+))')) {
        $inner = Get-WordRefusal -Word ($found.Groups[1].Value + $found.Groups[2].Value) -State $State -Depth 0
        if ($inner) { return $inner }
    }
    foreach ($found in [regex]::Matches($Text, '(?:rmtree|rmSync|rmdirSync)\(\s*[rRbB]?["'']([^"'']+)["'']')) {      # another language deleting a folder it names literally: shutil.rmtree('.'), fs.rmSync("x", ...)
        $inner = Get-WordRefusal -Word $found.Groups[1].Value -State $State -Depth 0
        if ($inner) { return $inner }
    }
    $head = $null; $narrowed = $false          # the first command of the pipeline we are in, and whether a later stage picks only some of its items
    $items = [Collections.Generic.Stack[object]]::new()      # per open { }: what "$_" stands for inside it, and the pipeline to go back to
    $shells = [Collections.Generic.Stack[object]]::new()     # per open ( ) in bash: the folder to come back to
    $last = $null; $feed = $false              # $feed: the bracket that follows a PowerShell delete is its target
    foreach ($command in @(Get-CommandList $Text $Bash)) {
        if ($command.Mark) {
            switch ($command.Mark) {
                '(' { if ($Bash) { $shells.Push((Copy-State $State)) } elseif ($last -and $last.Deletes) { $feed = $true } }
                ')' { if ($Bash -and $shells.Count) { $back = $shells.Pop(); $State.Current = $back.Current; $State.Previous = $back.Previous; $State.Stack = $back.Stack }; $feed = $false }
                '{' {      # a block: inside it "$_" stands for what the pipeline before it lists; the pipeline outside goes on after it
                    $each = $last -and $last.Verb -in $eachVerbs -and $head
                    $items.Push([pscustomobject]@{ Item = $(if (-not $each) { $null } elseif ($narrowed) { 'narrowed' } else { $head }); Head = $head; Narrowed = $narrowed })
                    $head = $null; $narrowed = $false
                }
                '}' { if ($items.Count) { $outer = $items.Pop(); $head = $outer.Head; $narrowed = $outer.Narrowed } }
                '<<' {     # a here-document is a script only when a shell reads it
                    if ($last -and $last.Verb -in 'bash', 'sh', 'zsh', 'dash', 'powershell', 'pwsh' -and $Depth -lt 3) {
                        $inner = Get-Refusal -Text ([string]$command.Body) -Bash ($last.Verb -notin 'powershell', 'pwsh') -State (Copy-State $State) -Depth ($Depth + 1)
                        if ($inner) { return $inner }
                    }
                }
            }
            continue
        }
        $words = [Collections.Generic.List[string]]::new([string[]]$command.Words)
        while ($words.Count -and ($words[0] -cmatch '^[A-Za-z_]\w*=' -or (Get-VerbName $words[0]) -in $wrappers)) {
            if ($words[0] -cmatch '^([A-Za-z_]\w*)=(.*)$') { $State.Vars[$Matches[1]] = $Matches[2]; $words.RemoveAt(0); continue }      # kept as text: it is resolved where it is used
            $wrapper = Get-VerbName $words[0]; $words.RemoveAt(0)
            while ($words.Count -and $wrapper -notin 'do', 'then', 'else', 'elif', 'if', 'while', 'until', '!' -and ($words[0] -match '^-' -or ($wrapper -eq 'timeout' -and $words[0] -match '^\d+(\.\d+)?[smhd]?$'))) {
                $valued = $valuedSwitch.ContainsKey($wrapper) -and $words[0] -cmatch $valuedSwitch[$wrapper]      # timeout -s KILL 60, nice -n 10, sudo -u name: the switch has a value of its own
                $words.RemoveAt(0)
                if ($valued -and $words.Count) { $words.RemoveAt(0) }
            }
        }
        $comeBack = $null                                                                    # "git -C x rm ...": where the command stood, to return there after it
        if ($words.Count -ge 2 -and (Get-VerbName $words[0]) -eq 'git') {                    # git rm -r x deletes x from the folder as well
            $at = 1; $elsewhere = ''
            while ($at -lt $words.Count -and $words[$at] -match '^-') {
                if ($words[$at] -cmatch '^(-C|-c|--git-dir|--work-tree|--namespace|--exec-path)$') { if ($words[$at] -ceq '-C' -and $at + 1 -lt $words.Count) { $elsewhere = $words[$at + 1] }; $at++ }
                $at++
            }
            if ($at -lt $words.Count -and $words[$at] -ceq 'rm' -and ($words -notcontains '--cached')) {
                if ($elsewhere) { $filled = Expand-Word $elsewhere $State; $there = if ($null -ne $filled) { (Resolve-Target $filled $State).Path } else { '' }; if ($there) { $comeBack = [string]$State.Current; $State.Current = [string]$there } }
                $words.RemoveRange(0, $at)
            }
        }
        if ($words.Count -ge 3 -and $words[0] -match '^\$(?:script:|global:|env:)?([A-Za-z_]\w*)$' -and $words[1] -eq '=') {      # PowerShell: $name = 'value'   $name = command   $null = command ...
            $name = $Matches[1]
            if ($words.Count -eq 3) {
                $value = $words[2]
                if ($value -match '^(Get-Location|pwd|gl)$') { $value = '$PWD' } elseif ($value -match '^[A-Za-z]+-[A-Za-z]+$') { $value = '$(a-command)' }      # the answer of a command is not known
                $State.Vars[$name] = $value; [void]$State.Loops.Remove($name)
                $last = [pscustomobject]@{ Words = $words.ToArray(); Verb = ''; Deletes = $false }
                continue
            }
            $words.RemoveRange(0, 2)
            $asked = $words.ToArray(); $asker = Get-VerbName $asked[0]                        # $d = Resolve-Path .   $items = Get-ChildItem x: the variable stands for the folder, or for everything in it
            $place = ''
            if ($asker -in 'resolve-path', 'rvpa', 'convert-path', 'cvpa', 'get-item', 'gi') { $place = "$(@(Get-PathOperand $asked $asker | Select-Object -First 1))" }
            elseif ($asker -eq 'split-path') { $first = "$(@(Get-PathOperand $asked $asker | Select-Object -First 1))"; if ($first) { $place = "$first/.." } }
            elseif ($asker -eq 'join-path') { $parts = @(Get-PathOperand $asked $asker); if ($parts.Count -ge 2) { $place = "$($parts[0])/$($parts[1])" } }
            elseif ($asker -in 'get-childitem', 'gci', 'ls', 'dir') { $State.Loops[$name] = @(Get-ListTarget $asked $asker); [void]$State.Vars.Remove($name) }
            if ($place) {
                $filled = Expand-Word $place $State; $there = if ($null -ne $filled) { (Resolve-Target $filled $State).Path } else { '' }
                $State.Vars[$name] = $(if ($there) { [string]$there } else { $place }); [void]$State.Loops.Remove($name)      # as a full path where the guard can tell it: a later "cd" does not move it
            }
        }
        if (-not $words.Count) { continue }
        $all = $words.ToArray(); $verb = Get-VerbName $all[0]
        if ($feed) {                                                                         # Remove-Item (Get-ChildItem x) ...: what the bracket lists or names is what gets deleted
            $feed = $false
            $named = if ($verb -in $listVerbs) { @(Get-ListTarget $all $verb) }
            elseif ($verb -in 'resolve-path', 'rvpa', 'convert-path', 'cvpa') { @(Get-PathOperand $all $verb) }
            elseif ($verb -eq 'split-path') { @(Get-PathOperand $all $verb | Select-Object -First 1 | ForEach-Object { "$_/.." }) }
            elseif ($verb -eq 'join-path') { $parts = @(Get-PathOperand $all $verb); if ($parts.Count -ge 2) { @("$($parts[0])/$($parts[1])") } else { @() } }
            elseif ($verb -notmatch '^[a-z]+-[a-z]+$' -and -not @($all | Where-Object { $_ -match '^[-+*/=]' }).Count) { @($all | ForEach-Object { $_ -split ',' } | Where-Object { $_.Trim() }) }      # ("x")  ($d)  @('a', 'b'): the names themselves
            else { @() }
            foreach ($one in $named) { $result = Get-WordRefusal -Word $one -State $State -Depth 0; if ($result) { return $result } }
            $last = [pscustomobject]@{ Words = $all; Verb = $verb; Deletes = $false }
            continue
        }
        if ($command.Sep -ne '|') { $head = [pscustomobject]@{ Words = $all }; $narrowed = $false }
        $targets = [Collections.Generic.List[string]]::new(); $deletes = $false
        if ($verb -eq 'for' -and $all.Count -ge 4 -and $all[2] -eq 'in') {                                                                                         # for d in *; do ...   for d in $(ls -A); do ...
            $State.Loops[$all[1]] = @(foreach ($one in @($all | Select-Object -Skip 3)) {
                    $sub = [regex]::Match($one, '^(?:\$\((.+)\)|`(.+)`)$')
                    $inside = if ($sub.Success) { @(@(Get-CommandList ($sub.Groups[1].Value + $sub.Groups[2].Value) $Bash | Where-Object { -not $_.Mark } | Select-Object -First 1).Words | Where-Object { $_ }) } else { @() }
                    $lister = if ($inside.Count) { Get-VerbName $inside[0] } else { '' }
                    if ($lister -eq 'find' -or $lister -in $listVerbs) { Get-ListTarget $inside $lister }      # what a listing hands on is everything in the folder it lists
                    elseif ($lister -in 'echo', 'printf') { $inside | Select-Object -Skip 1 | Where-Object { $_ -notmatch '^-' } }
                    elseif ($lister) { $dataItems }                                          # $(cat list.txt), $(git ls-files ...): names the guard cannot know
                    else { $one }
                })
            [void]$State.Vars.Remove($all[1])
        }
        elseif ($Bash -and $verb -eq 'read') {                                               # while read d; do ...; done < list.txt
            foreach ($name in @($all | Select-Object -Skip 1 | Where-Object { $_ -cmatch '^[A-Za-z_]\w*$' })) { $State.Loops[$name] = @($dataItems); [void]$State.Vars.Remove($name) }
        }
        elseif ($all.Count -ge 3 -and $all[0] -match '^\$([A-Za-z_]\w*)$' -and $all[1] -eq 'in') {                                                               # foreach ($i in Get-ChildItem .)   foreach ($m in 'app','core')
            $name = $Matches[1]; $rest = @($all | Select-Object -Skip 2); $lister = Get-VerbName $rest[0]
            $State.Loops[$name] = if ($lister -in $listVerbs) { @(Get-ListTarget $rest $lister) } elseif ($lister -match '^[a-z]+-[a-z]+$') { @($dataItems) } else { @($rest | ForEach-Object { $_ -split ',' } | Where-Object { $_ }) }      # Get-Content list.txt: names the guard cannot know
        }
        elseif ($verb -in $moveVerbs) {
            $to = @(Get-PathOperand $all $verb | Where-Object { $_ -notmatch '^/[dD]$' })      # cmd: cd /d X
            if ($verb -in 'popd', 'pop-location') { if ($State.Stack.Count) { $State.Previous = $State.Current; $State.Current = $State.Stack[$State.Stack.Count - 1]; $State.Stack.RemoveAt($State.Stack.Count - 1) } }
            else {
                if ($verb -in 'pushd', 'push-location') { $State.Stack.Add([string]$State.Current) }
                $there = ''
                if (-not $to.Count) { if ($verb -notin 'pushd', 'push-location') { $there = $userHome } }
                elseif ($to[0] -eq '-') { $there = $State.Previous }
                else { $filled = Expand-Word $to[0] $State; if ($null -ne $filled) { $there = (Resolve-Target $filled $State).Path } }
                if ($there) { $State.Previous = $State.Current; $State.Current = [string]$there }      # a place the guard cannot tell leaves the command where it stood: that is where "cd" with an empty variable leaves it
            }
        }
        elseif ($verb -in 'bash', 'sh', 'zsh', 'dash', 'cmd', 'powershell', 'pwsh', 'eval', 'invoke-expression', 'iex') {
            $inner = ''
            if ($verb -in 'eval', 'invoke-expression', 'iex') { $inner = (@($all | Select-Object -Skip 1) -join ' ') }
            else {
                $power = $verb -in 'powershell', 'pwsh'
                for ($i = 1; $i -lt $all.Count; $i++) {
                    if ($power -and $all[$i] -match '^-(ex\w*|ep|wd|workingdirectory|windowstyle|w|inputformat|outputformat|config\w*|settingsfile|custompipename)$') { $i++; continue }      # a switch with a value of its own
                    if ($power -and $all[$i] -match '^-(File|f|EncodedCommand|e|ec|enc\w*)$') { break }
                    if ($power -and $all[$i] -match '^-(c|co\w*)$') { $inner = (@($all | Select-Object -Skip ($i + 1)) -join ' '); break }
                    if ($power -and $all[$i] -notmatch '^-' -and $all[$i] -notmatch '\.ps1$') { $inner = (@($all | Select-Object -Skip $i) -join ' '); break }      # powershell "command"
                    if (-not $power -and $all[$i] -match '^(-[A-Za-z]*c|/{1,2}[ck])$') { $inner = (@($all | Select-Object -Skip ($i + 1)) -join ' '); break }                    # bash -c, sh -ec, cmd /c, cmd //c
                }
            }
            if ($inner -and $inner -ne '-' -and $Depth -lt 3) {
                $bashInside = if ($verb -in 'bash', 'sh', 'zsh', 'dash') { $true } elseif ($verb -eq 'eval') { $Bash } else { $false }
                $result = Get-Refusal -Text $inner -Bash $bashInside -State (Copy-State $State) -Depth ($Depth + 1)
                if ($result) { return $result }
            }
        }
        elseif ($verb -in $deleteVerbs) {
            if ($all -notcontains '-WhatIf' -and -not (Test-Narrowed $all $verb)) {
                $deletes = $true
                foreach ($one in @(Get-PathOperand $all $verb)) { $targets.Add($one) }
            }
        }
        elseif ($verb -eq 'xargs') {
            $at = 1
            while ($at -lt $all.Count -and $all[$at] -match '^-') { if ($all[$at] -cmatch '^-[nILPdEs]$') { $at++ }; $at++ }
            if ($at -lt $all.Count -and (Get-VerbName $all[$at]) -in $deleteVerbs) { $deletes = $true }      # what it deletes comes through the pipe
        }
        elseif ($verb -eq 'find') {
            $runs = $false
            for ($i = 1; $i -lt $all.Count; $i++) { if ($all[$i] -ceq '-delete' -or ($all[$i] -cmatch '^-(exec|execdir|ok|okdir)$' -and $i + 1 -lt $all.Count -and (Get-VerbName $all[$i + 1]) -in $deleteVerbs)) { $runs = $true } }
            if ($runs) { foreach ($one in @(Get-ListTarget $all 'find')) { $deletes = $true; $targets.Add($one) } }
            $execAt = -1
            for ($i = 1; $i -lt $all.Count; $i++) { if ($all[$i] -cmatch '^-(exec|execdir|ok|okdir)$') { $execAt = $i; break } }
            if ($runs -and $execAt -gt 0 -and (Test-Recursive @($all | Select-Object -Skip $execAt) $true)) {      # find .. -name App -exec rm -rf {} +   deletes the folder of that name, whole
                $firstFlag = -1
                for ($i = 1; $i -lt $all.Count; $i++) { if ($all[$i] -match '^[-!(]') { $firstFlag = $i; break } }
                $starts = if ($firstFlag -gt 1) { @($all[1..($firstFlag - 1)]) } else { @('.') }
                for ($i = 2; $i -lt $execAt -and $i + 1 -lt $all.Count; $i++) {
                    if ($all[$i] -cmatch '^-i?name$' -and $all[$i - 1] -notin '!', '-not' -and $all[$i + 1] -notmatch '[*?\[]') { foreach ($from in $starts) { $deletes = $true; $targets.Add("$from/$($all[$i + 1])") } }
                }
            }
        }
        elseif (-not $Bash -and $all[0] -match '^\$([A-Za-z_]\w*)\.Delete$') { $deletes = $true; $targets.Add('$' + $Matches[1]) }      # $d.Delete($true) where $d was set from Get-Item or Resolve-Path
        elseif ($verb -in 'start-process', 'saps') {                                         # Start-Process cmd -ArgumentList '/c', 'rd /s /q .'
            $file = ''; $where = ''; $given = [Collections.Generic.List[string]]::new()
            for ($i = 1; $i -lt $all.Count; $i++) {
                $w = $all[$i]
                if ($w -match '^-(FilePath|fp)$') { if ($i + 1 -lt $all.Count) { $file = $all[++$i] }; continue }
                if ($w -match '^-(WorkingDirectory|wd)$') { if ($i + 1 -lt $all.Count) { $where = $all[++$i] }; continue }
                if ($w -match '^-(ArgumentList|Args|al)$') { do { $i++; if ($i -lt $all.Count) { $given.Add($all[$i]) } } while ($i -lt $all.Count -and $all[$i].EndsWith(',')); continue }
                if ($w -match '^-(Verb|WindowStyle|RedirectStandardInput|RedirectStandardOutput|RedirectStandardError|Credential|Environment)$') { $i++; continue }
                if ($w -match '^-[A-Za-z]') { continue }
                if (-not $file) { $file = $w } else { $given.Add($w) }
            }
            if ($file -and $Depth -lt 3) {
                $innerState = Copy-State $State
                if ($where) { $filled = Expand-Word $where $State; $there = if ($null -ne $filled) { (Resolve-Target $filled $State).Path } else { '' }; if ($there) { $innerState.Current = [string]$there } }
                $inner = (@($file) + @($given | ForEach-Object { $_ -split ',' } | Where-Object { $_.Trim() })) -join ' '
                $result = Get-Refusal -Text $inner -Bash $false -State $innerState -Depth ($Depth + 1)
                if ($result) { return $result }
            }
        }
        elseif ($command.Sep -eq '|' -and $verb -in $filterVerbs) { $narrowed = $true }
        if ($deletes) {
            $given = @($targets | Where-Object { $_ -notmatch '^\$(_|PSItem)(\.\w+)*$' })
            $item = if ($items.Count) { $items.Peek().Item } else { $null }
            $fed = $command.Sep -eq '|' -or $verb -eq 'xargs' -or $null -ne $item              # a delete without any target that nothing feeds deletes nothing (rm --help, command -v rm)
            if ($given.Count -ne $targets.Count -or (-not $targets.Count -and $fed)) {       # the targets come through a pipeline or are "$_" in a block
                $targets.Clear(); foreach ($one in $given) { $targets.Add($one) }
                $source = $null; $picked = $false
                if ($command.Sep -eq '|') { if ($narrowed) { $picked = $true } else { $source = $head } }
                elseif ($item -is [string]) { $picked = $true }
                elseif ($item) { $source = $item }
                $sourceVerb = if ($source) { Get-VerbName $source.Words[0] } else { '' }
                if ($picked) { $targets.Clear(); foreach ($one in $given) { $targets.Add($one) } }      # a stage before it picks only some items: not a wholesale delete
                elseif ($sourceVerb -eq 'find' -or $sourceVerb -in $listVerbs) { foreach ($one in @(Get-ListTarget $source.Words $sourceVerb)) { $targets.Add($one) } }
                elseif ($sourceVerb -in 'echo', 'printf', 'write-output') { foreach ($one in @($source.Words | Select-Object -Skip 1 | Where-Object { $_ -notmatch '^-' })) { $targets.Add($one) } }
                elseif (Test-Recursive $all $Bash) {                                         # items the guard cannot follow, deleted with their folders: refused where a mistake would empty a protected folder
                    $risk = Get-StandRisk $State
                    if ($risk) { return "$risk|unknown:the items that reach '$($all[0])'" }
                }
            }
            $script:dataFed = $false
            foreach ($one in $targets) { $result = Get-WordRefusal -Word $one -State $State -Depth 0; if ($result) { return $result } }
            if ($script:dataFed -and (Test-Recursive $all $Bash)) {                           # names read from a file or another program, deleted with their folders: refused where a mistake would empty a protected folder
                $risk = Get-StandRisk $State
                if ($risk) { return "$risk|unknown:names it reads from a file or from another program" }
            }
        }
        if ($null -ne $comeBack) { $State.Current = $comeBack }
        $last = [pscustomobject]@{ Words = $all; Verb = $verb; Deletes = [bool]($verb -in $deleteVerbs -and $deletes) }
    }
    ''
}

try {
    $tool = [string]$call['tool_name']
    if ($tool -cnotin 'Bash', 'PowerShell') { exit 0 }
    $toolInput = $call['tool_input']
    if ($toolInput -isnot [Collections.IDictionary]) { exit 0 }
    $text = [string]$toolInput['command']
    if (-not $text.Trim()) { exit 0 }
    if ($text -notmatch $deleteWord) { exit 0 }                                              # no delete word in it: nothing to judge
    $start = [string]$call['cwd']
    if ($start -match '^/([A-Za-z])(/.*)?$') { $drive = $Matches[1]; $rest = $Matches[2]; $start = $drive.ToUpperInvariant() + ':' + $(if ($rest) { $rest } else { '/' }) }
    if (-not $start -or -not [IO.Directory]::Exists($start)) { $start = (Get-Location).ProviderPath }
    $start = Get-Clean $start
    try {                                                                                    # remember the project this session works in: a later delete of a folder far above it is then known to hold it
        $mine = Get-SessionProject $start
        if ($mine -and -not [IO.File]::Exists((Join-Path $mine '.git')) -and -not (Test-Inside $mine $tempRoot) -and -not (@(Get-KnownProject) | Where-Object { Test-Same $_ $mine })) {      # a project of its own, not a writer's copy of one
            if (-not [IO.Directory]::Exists((Split-Path -Parent $knownFile))) { [void][IO.Directory]::CreateDirectory((Split-Path -Parent $knownFile)) }
            [IO.File]::AppendAllText($knownFile, $mine + "`n")
        }
    } catch { [Console]::Error.WriteLine("delete-guard.ps1 could not note the session's project: $($_.Exception.Message)") }
    $state = @{ Current = $start; Previous = ''; Stack = [Collections.Generic.List[string]]::new(); Vars = @{}; Loops = @{}; Session = $start }
    $refusal = Get-Refusal -Text $text -Bash ($tool -ceq 'Bash') -State $state -Depth 0
    if ($refusal) {
        $folder, $why, $kind = $refusal -split '\|', 3
        if ($kind -eq 'file') {
            Send-Deny ("Blocked by the owner's project guard (CLAUDE.md section 2, Deletions): this command would delete '$folder', and $why. No agent deletes it: if the owner wants it gone, the owner deletes it. Do not re-word the command to get past it.")
        }
        if ("$kind".StartsWith('unknown:')) {
            Send-Deny ("Blocked by the owner's project guard (CLAUDE.md section 2, Deletions): this delete names its target through $($kind.Substring(8)), which the guard cannot follow, and it runs in '$folder': $why, so a mistake here would empty it. " +
                'In such a folder a delete names its target literally (for example: rm -rf app/build), or lists what it deletes with a narrower pattern. Do not re-word the command to get past this; if the folder itself must go, the owner deletes it.')
        }
        Send-Deny ("Blocked by the owner's project guard (CLAUDE.md section 2, Deletions): this command would delete '$folder' with everything in it, and $why. No agent deletes a project folder, a folder above one, or one of the owner's own folders: " +
            'if the owner wants it gone, the owner deletes it. To clear build output or one module, name that folder inside the project; a single file or a narrower pattern is not stopped by this guard. Do not re-word the command to get past it.')
    }
} catch {
    [Console]::Error.WriteLine("delete-guard.ps1 could not judge this call and let it through: $($_.Exception.Message)")
}
exit 0
