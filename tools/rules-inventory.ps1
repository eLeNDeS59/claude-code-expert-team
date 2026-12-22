# The numbered inventory of the global rules, and the proof that no rule is lost, doubled, moved or changed unseen.
# The rules are the core (~/.claude/CLAUDE.md) plus the rule files (~/.claude/rules/*.md). Every sentence in them has
# one entry in rules-inventory.json next to this tool; so has every table row, every heading and every rule file's
# "paths:" list (the list decides when the file loads). An entry records the text, the file it stands in and the line
# it stands under. Nothing of that may change without a record: put the text back, or book the change with a reason.
#   pwsh -NoProfile -File ~/.claude/tools/rules-inventory.ps1                    the check (rules-check.ps1 runs it too)
#   ... -Add -Why "<reason>"            registers every sentence that has no entry yet (a new rule) and shows each one
#   ... -Reword <id> -Why "<reason>"    entry <id> was changed on purpose: its new wording is the unregistered sentence most like it
#   ... -Retire <id> -Why "<reason>"    entry <id> was removed on purpose (the lead's decision, CLAUDE.md section 2); its text stays here
#   ... -Move "<id>,<id>" -Why "<reason>"   these entries were moved on purpose to another file or under another line
#   ... -Where "<words>"                shows the entries that hold these words and where each one stands
#   ... -Changes                        lists every recorded rewording, removal and move with its reason
#   ... -Pin                            prints the line that pins the inventory as it is now (see below)
#   ... -SelfTest                       the tool's own checks, in a made-up folder in the temp folder
# Order after an edit: put back what changed by accident; then -Reword, -Retire or -Move what changed on purpose; then
# -Add for new sentences (it refuses while a sentence is still unaccounted for, so a changed rule is never booked as new).
# The pin: rules-check.ps1 (section 6) holds one line with the number of entries and a digest of every entry's number,
# text, file, place, rewording and removal. After ANY recorded change the rules check fails, at every session start,
# until the lead replaces that line with the one -Pin prints. That second step is what makes a change seen: the tool
# cannot judge whether a recorded change is a good one, and an entry edited by hand breaks the pin as well.
# Exit code 0 = everything stands where its entry says; 1 = something to fix (each FIX line says what); 2 = wrong call.
# Nothing is written unless -Add, -Reword, -Retire, -Move or -RecordPlaces (first inventory only) is given.
param([string]$Root = (Join-Path $HOME '.claude'), [switch]$Add, [int]$Reword, [int]$Retire, [string]$Move, [string]$Why, [string]$Where, [switch]$Changes, [switch]$Pin, [switch]$RecordPlaces, [switch]$SelfTest)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
$inventoryPath = Join-Path $Root 'tools\rules-inventory.json'
$rulesFolder = Join-Path $Root 'rules'
$utf8 = [Text.UTF8Encoding]::new($false)

# One unit per sentence, table row, heading and "paths:" list, each with the unit it stands under. The split depends on
# the line alone, so a sentence keeps its identity wherever it stands; a numbered step keeps its number as part of it.
function Split-RuleText([string]$Text) {
    $all = @($Text -split "`r?`n")
    $start = 0
    if ($all.Count -gt 2 -and $all[0].Trim() -eq '---') {
        $globs = [Collections.Generic.List[string]]::new(); $pathsLine = 0
        for ($i = 1; $i -lt $all.Count; $i++) {
            if ($all[$i].Trim() -eq '---') { $start = $i + 1; break }
            if ($all[$i] -match '^paths:') { $pathsLine = $i + 1 }
            elseif ($pathsLine -and $all[$i] -match '^\s+-\s+(.*\S)\s*$') { $globs.Add($Matches[1].Trim('"', "'")) }
        }
        if ($pathsLine) { [pscustomobject]@{ Line = $pathsLine; Text = 'paths: ' + ($globs -join ', '); Parent = ''; Kind = 'paths' } }
    }
    $heading = ''
    $stack = [Collections.Generic.List[object]]::new()                                    # the lines above with a smaller indent
    for ($n = $start; $n -lt $all.Count; $n++) {
        $raw = $all[$n]; $line = $raw.Trim()
        if (-not $line -or $line -match '^-{3,}$' -or $line -match '^\|[\s:|-]+\|$') { continue }
        if ($line -match '^#{1,6}\s') { $heading = ($line -replace '\s+', ' '); $stack.Clear(); [pscustomobject]@{ Line = $n + 1; Text = $heading; Parent = ''; Kind = 'heading' }; continue }
        $indent = $raw.Length - $raw.TrimStart().Length
        while ($stack.Count -and $stack[$stack.Count - 1].Indent -ge $indent) { $stack.RemoveAt($stack.Count - 1) }
        $parent = if ($stack.Count) { $stack[$stack.Count - 1].Text } else { $heading }
        $first = ''
        if ($line.StartsWith('|')) { $first = ($line -replace '\s+', ' '); [pscustomobject]@{ Line = $n + 1; Text = $first; Parent = $parent; Kind = 'row' } }
        else {
            $body = (($line -replace '^>\s*', '') -replace '\s+', ' ').Trim()
            $number = ''
            if ($body -match '^(\d+[a-z]?\.)\s+(.*)$') { $number = $Matches[1] + ' '; $body = $Matches[2] } else { $body = $body -replace '^[-*+]\s+', '' }
            # A sentence ends at . ! ? (with closing quotes, brackets or emphasis) followed by a space and a capital, an
            # opening bracket or quote, a backtick or emphasis. Common abbreviations do not end one.
            foreach ($part in [regex]::Split($body, '(?<=(?<!\b(?:e\.g|i\.e|vs|etc|incl|approx|No|Nov|Dec|Jan))[.!?][)\]"''*`]*)\s+(?=[A-Z("''\[*`])')) {
                $piece = $part.Trim()
                if (-not $piece) { continue }
                if ($first) { [pscustomobject]@{ Line = $n + 1; Text = $piece; Parent = $first; Kind = 'sentence' } }
                else { $first = $number + $piece; [pscustomobject]@{ Line = $n + 1; Text = $first; Parent = $parent; Kind = 'sentence' } }
            }
        }
        if ($first) { $stack.Add([pscustomobject]@{ Indent = $indent; Text = $first }) }
    }
}
function Get-RuleFileList {
    $core = Join-Path $Root 'CLAUDE.md'
    if (Test-Path -LiteralPath $core -PathType Leaf) { [pscustomobject]@{ Rel = 'CLAUDE.md'; Full = $core } }
    foreach ($file in @(Get-ChildItem -LiteralPath $rulesFolder -Filter *.md -File -ErrorAction SilentlyContinue | Sort-Object Name)) { [pscustomobject]@{ Rel = "rules/$($file.Name)"; Full = $file.FullName } }
}
function Get-UnitList {
    foreach ($file in @(Get-RuleFileList)) {
        foreach ($unit in @(Split-RuleText ([IO.File]::ReadAllText($file.Full)))) {
            $text = if ($unit.Kind -eq 'paths') { "paths ($($file.Rel)): $($unit.Text.Substring(7))" } else { $unit.Text }
            [pscustomobject]@{ File = $file.Rel; Line = $unit.Line; Text = $text; Parent = $unit.Parent }
        }
    }
}
# What the files hold besides sentences that would let a rule vanish or load at the wrong time.
function Get-FileProblem {
    foreach ($file in @(Get-RuleFileList)) {
        $lines = @([IO.File]::ReadAllText($file.Full) -split "`r?`n")
        for ($n = 0; $n -lt $lines.Count; $n++) { if ($lines[$n].Contains('<!--')) { "$($file.Rel):$($n + 1) holds an HTML comment; text inside one is not loaded, so a rule could hide there"; break } }
        for ($n = 0; $n -lt $lines.Count; $n++) {                 # "@path" pulls another file in; its sentences would be rules that no entry covers
            if (($lines[$n] -replace '`[^`]*`', '') -match '(?<![\w.])@(?:~|\.{1,2})?[\\/][\w.\-\\/]+|(?<![\w.])@[\w\-.\\/]+\.md\b') { "$($file.Rel):$($n + 1) imports another file ($($Matches[0])); a rule belongs in the core or in a rule file, where it has an entry"; break }
        }
        if ($file.Rel -eq 'CLAUDE.md') {
            if ($lines.Count -and $lines[0].Trim() -eq '---') { 'CLAUDE.md starts with a frontmatter block; the core has none, and text inside one is seen by no check' }
            continue
        }
        $close = -1
        if ($lines.Count -gt 2 -and $lines[0].Trim() -eq '---') { for ($i = 1; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -eq '---') { $close = $i; break } } }
        $wellFormed = $close -ge 3 -and $lines[1] -ceq 'paths:'
        for ($i = 2; $wellFormed -and $i -lt $close; $i++) { if ($lines[$i] -cnotmatch '^  - "[^"]+"$') { $wellFormed = $false } }
        if (-not $wellFormed) { "$($file.Rel): its frontmatter must be exactly ---, paths:, one line of the form   - ""<glob>"" per pattern, --- (a list that is missing or broken makes the file load for everyone at every start, or never)" }
    }
    foreach ($stray in @(Get-ChildItem -LiteralPath $rulesFolder -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -ne $rulesFolder -or $_.Extension -ne '.md' })) {
        "rules/$($stray.FullName.Substring($rulesFolder.Length + 1) -replace '\\', '/'): a rule file is a .md file directly in ~/.claude/rules/ (one in a subfolder still loads, and nothing checks it)"
    }
}
function Get-EffectiveText($Entry) { if ($Entry.Contains('now')) { [string]$Entry['now'] } else { [string]$Entry['text'] } }
function Get-ShortText([string]$Text, [int]$Length = 90) { if ($Text.Length -gt $Length) { $Text.Substring(0, $Length) + '...' } else { $Text } }
function Save-Inventory($Entries) {
    $rows = foreach ($entry in $Entries) {
        $row = [ordered]@{}
        foreach ($key in 'id', 'text', 'from', 'in', 'under', 'now', 'why', 'on', 'moved', 'movedWhy', 'retired', 'retiredWhy') { if ($entry.Contains($key)) { $row[$key] = $entry[$key] } }
        '  ' + ($row | ConvertTo-Json -Compress -Depth 3)
    }
    $temp = "$inventoryPath.new"                                                          # written whole, then swapped in: a stopped write never leaves half an inventory
    [IO.File]::WriteAllText($temp, "[`n" + ($rows -join ",`n") + "`n]`n", $utf8)
    Move-Item -LiteralPath $temp -Destination $inventoryPath -Force
}
function Get-Likeness([string]$One, [string]$Other) {
    $a = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase); foreach ($m in [regex]::Matches($One, '[\p{L}\p{Nd}]+')) { [void]$a.Add($m.Value) }
    $b = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase); foreach ($m in [regex]::Matches($Other, '[\p{L}\p{Nd}]+')) { [void]$b.Add($m.Value) }
    if (-not $a.Count -or -not $b.Count) { return 0.0 }
    $both = 0; foreach ($word in $a) { if ($b.Contains($word)) { $both++ } }
    $both / ($a.Count + $b.Count - $both)
}
# Which entries are in no place (lost), in several (doubled), in another place than on record (moved), without a
# recorded place (unplaced), and which units have no entry (fresh).
function Get-InventoryState($Entries, $Units) {
    $places = [Collections.Generic.Dictionary[string, Collections.Generic.List[object]]]::new([StringComparer]::Ordinal)
    foreach ($unit in $Units) {
        if (-not $places.ContainsKey($unit.Text)) { $places[$unit.Text] = [Collections.Generic.List[object]]::new() }
        $places[$unit.Text].Add($unit)
    }
    $claimed = [Collections.Generic.Dictionary[string, int]]::new([StringComparer]::Ordinal)
    $state = [pscustomobject]@{ Places = $places; Claimed = $claimed; Lost = [Collections.Generic.List[object]]::new(); Doubled = [Collections.Generic.List[object]]::new()
        Moved = [Collections.Generic.List[object]]::new(); Unplaced = [Collections.Generic.List[object]]::new(); Fresh = [Collections.Generic.List[object]]::new()
        Broken = [Collections.Generic.List[string]]::new(); Active = 0; Reworded = 0; Retired = 0; MovedOnRecord = 0 }
    $ids = @{}; $highest = 0
    foreach ($entry in $Entries) {
        if ($entry -isnot [Collections.IDictionary] -or -not $entry.Contains('id') -or -not "$($entry['text'])".Trim()) { $state.Broken.Add('an entry without a number or without its text'); continue }
        if ($ids.ContainsKey("$($entry['id'])")) { $state.Broken.Add("two entries carry the number $($entry['id'])"); continue }
        $ids["$($entry['id'])"] = $true
        if ([int]$entry['id'] -gt $highest) { $highest = [int]$entry['id'] }
        # a change is on record only with its reason and its date: a field typed into the file by hand has neither
        if ($entry.Contains('now') -and ("$($entry['why'])".Trim().Length -lt 10 -or "$($entry['on'])" -notmatch '^\d{4}-\d\d-\d\d$')) { $state.Broken.Add("entry #$($entry['id']) carries a rewording without its reason and date (written by hand, not by -Reword)") }
        if ($entry.Contains('retired') -and ("$($entry['retiredWhy'])".Trim().Length -lt 10 -or "$($entry['retired'])" -notmatch '^\d{4}-\d\d-\d\d$')) { $state.Broken.Add("entry #$($entry['id']) is marked retired without its reason and date (written by hand, not by -Retire)") }
        if ($entry.Contains('moved') -and ("$($entry['movedWhy'])".Trim().Length -lt 10 -or "$($entry['moved'])" -notmatch '^\d{4}-\d\d-\d\d$')) { $state.Broken.Add("entry #$($entry['id']) is marked moved without its reason and date (written by hand, not by -Move)") }
        if ($entry.Contains('retired')) { $state.Retired++; continue }
        $text = Get-EffectiveText $entry
        if ($claimed.ContainsKey($text)) { $state.Broken.Add("entries #$($claimed[$text]) and #$($entry['id']) are the same sentence"); continue }
        $claimed[$text] = [int]$entry['id']
        $state.Active++
        if ($entry.Contains('now')) { $state.Reworded++ }
        if ($entry.Contains('moved')) { $state.MovedOnRecord++ }
    }
    for ($number = 1; $number -le $highest; $number++) { if (-not $ids.ContainsKey("$number")) { $state.Broken.Add("entry #$number is missing: the numbers must run from 1 to $highest without a gap (an entry was deleted)"); break } }
    foreach ($entry in $Entries) {
        if ($entry -isnot [Collections.IDictionary] -or $entry.Contains('retired') -or -not $entry.Contains('id')) { continue }
        $text = Get-EffectiveText $entry
        if (-not $claimed.ContainsKey($text) -or $claimed[$text] -ne [int]$entry['id']) { continue }
        $count = if ($places.ContainsKey($text)) { $places[$text].Count } else { 0 }
        if ($count -eq 0) { $state.Lost.Add($entry); continue }
        if ($count -gt 1) { $state.Doubled.Add($entry); continue }
        if (-not $entry.Contains('in') -or -not $entry.Contains('under')) { $state.Unplaced.Add($entry); continue }
        $unit = $places[$text][0]
        $under = if (-not $unit.Parent) { 0 } elseif ($claimed.ContainsKey($unit.Parent)) { $claimed[$unit.Parent] } else { -1 }
        if ($unit.File -cne [string]$entry['in'] -or $under -ne [int]$entry['under']) { $state.Moved.Add([pscustomobject]@{ Entry = $entry; File = $unit.File; Line = $unit.Line; Under = $under }) }
    }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($unit in $Units) { if (-not $claimed.ContainsKey($unit.Text) -and $seen.Add($unit.Text)) { $state.Fresh.Add($unit) } }
    $state
}
function Show-InventoryState($State, [int]$FileCount, [string[]]$FileProblems) {
    foreach ($text in $FileProblems) { "FIX   rule files: $text" }
    foreach ($text in $State.Broken) { "FIX   rule inventory: $text (tools/rules-inventory.json; restore it from ~/.claude/backups or the last backup package)" }
    foreach ($entry in $State.Lost) { "FIX   rule inventory: sentence #$($entry['id']) is in no rule file any more: ""$(Get-ShortText (Get-EffectiveText $entry))"" Put it back. Only when the lead changed or removed it on purpose: rules-inventory.ps1 -Reword $($entry['id']) -Why ""..."" or -Retire $($entry['id']) -Why ""..."", then the new pin (-Pin)" }
    foreach ($entry in $State.Doubled) {
        $spots = @($State.Places[(Get-EffectiveText $entry)] | ForEach-Object { "$($_.File):$($_.Line)" }) -join ', '
        "FIX   rule inventory: sentence #$($entry['id']) is in $($State.Places[(Get-EffectiveText $entry)].Count) places ($spots); a rule lives in one place: ""$(Get-ShortText (Get-EffectiveText $entry) 70)"""
    }
    if ($State.Fresh.Count) {
        $examples = @($State.Fresh | Select-Object -First 3 | ForEach-Object { "$($_.File):$($_.Line) ""$(Get-ShortText $_.Text 70)""" }) -join '; '
        "FIX   rule inventory: $($State.Fresh.Count) sentence(s) have no entry yet, for example $examples. A new rule: rules-inventory.ps1 -Add -Why ""...""; a changed one: -Reword <id> -Why ""..."""
    }
    if ($State.Unplaced.Count) { "FIX   rule inventory: $($State.Unplaced.Count) entries have no place on record, for example #$($State.Unplaced[0]['id'])" }
    # a move is judged only once every sentence is accounted for: until then the line a sentence stands under may itself be unknown
    if (-not $State.Lost.Count -and -not $State.Fresh.Count) {
        foreach ($found in $State.Moved) {
            $entry = $found.Entry
            $now = if ($found.Under -lt 0) { 'an unknown line' } elseif ($found.Under -eq 0) { 'no line' } else { "#$($found.Under)" }
            "FIX   rule inventory: sentence #$($entry['id']) moved: on record in $($entry['in']) under #$($entry['under']), now at $($found.File):$($found.Line) under $now (""$(Get-ShortText (Get-EffectiveText $entry) 60)""). Put it back. Only when the lead moved it on purpose: rules-inventory.ps1 -Move $($entry['id']) -Why ""..."", then the new pin (-Pin)"
        }
    }
    if ($FileProblems.Count -or $State.Broken.Count -or $State.Lost.Count -or $State.Doubled.Count -or $State.Fresh.Count -or $State.Unplaced.Count -or $State.Moved.Count) { return 1 }
    "note  rule inventory: $($State.Active) entries (sentences, table rows, headings, path lists) in the core and $($FileCount - 1) rule files, each in its recorded place and nowhere else ($($State.Reworded) reworded, $($State.MovedOnRecord) moved and $($State.Retired) retired on record)"
    0
}

if ($SelfTest) {
    $pwsh = (Get-Process -Id $PID).Path
    $work = Join-Path ([IO.Path]::GetTempPath()) ('rules-inventory-test-' + [guid]::NewGuid().ToString('N'))
    $script:fails = 0
    function Check([string]$What, [bool]$Ok) { if ($Ok) { "ok    $What" } else { "FAIL  $What"; $script:fails++ } }
    try {
        $testRoot = Join-Path $work '.claude'
        New-Item -ItemType Directory -Path (Join-Path $testRoot 'rules'), (Join-Path $testRoot 'tools') -Force | Out-Null
        $corePath = Join-Path $testRoot 'CLAUDE.md'; $rulePath = Join-Path $testRoot 'rules\topic.md'; $jsonPath = Join-Path $testRoot 'tools\rules-inventory.json'
        $front = "---`npaths:`n  - ""**/*.kt""`n---`n`n# Topic`n`n"
        function Write-CoreFile([string]$Text) { [IO.File]::WriteAllText($corePath, $Text, $utf8) }
        function Write-RuleFile([string]$Text, [string]$Head = $front) { [IO.File]::WriteAllText($rulePath, $Head + $Text, $utf8) }
        function Invoke-Tool { $out = @(& $pwsh -NoProfile -File $PSCommandPath -Root $testRoot @args 2>&1 | ForEach-Object { "$_" }); [pscustomobject]@{ Code = $LASTEXITCODE; Text = ($out -join "`n") } }
        function Read-EntryList { @([IO.File]::ReadAllText($jsonPath) | ConvertFrom-Json -AsHashtable) }
        function Find-Entry([string]$Text) { @(Read-EntryList | Where-Object { $_['text'] -ceq $Text })[0] }
        $git = "- **Git:** Never push without a yes.`n"
        $core = "# Core`n`n> **Note:** Rules bind everyone. Never guess (e.g. a version). Ask the lead!`n`n## Guardrails`n`n$git  1. First step of the order.`n`n| When | File |`n|---|---|`n| Kotlin work | ``topic.md`` |`n"
        $rule = "- **Locks:** One build at a time.`n- Device commands name their device.`n"
        Write-CoreFile $core; Write-RuleFile $rule

        $r = Invoke-Tool
        Check 'a missing inventory is reported, not treated as empty' ($r.Code -eq 1 -and $r.Text -match 'rules-inventory\.json is missing')
        $r = Invoke-Tool -Add
        Check 'registering without a reason is refused' ($r.Code -eq 2 -and -not (Test-Path -LiteralPath $jsonPath))
        $r = Invoke-Tool -Add -Why 'first inventory of the test'
        $entries = Read-EntryList
        Check "the first -Add registers every unit, shows each one, and the check then passes ($($entries.Count) entries)" ($r.Code -eq 0 -and $entries.Count -eq 13 -and $r.Text -match '#1 CLAUDE\.md:1  # Core' -and $r.Text -match '13 entries')
        Check 'a table row, a heading and the paths list are one entry each; the separator row is none' ((Find-Entry '| Kotlin work | `topic.md` |') -and (Find-Entry '## Guardrails') -and (Find-Entry 'paths (rules/topic.md): **/*.kt') -and -not @($entries | Where-Object { $_['text'] -match '^\|-' }).Count)
        Check 'an abbreviation does not end a sentence, an exclamation mark does' ((Find-Entry 'Never guess (e.g. a version).') -and (Find-Entry 'Ask the lead!'))
        Check 'a numbered step keeps its number' ([bool](Find-Entry '1. First step of the order.'))
        $gitEntry = Find-Entry '**Git:** Never push without a yes.'; $gitId = [int]$gitEntry['id']
        Check 'an entry records its file and the line it stands under' ($gitEntry['in'] -eq 'CLAUDE.md' -and [int]$gitEntry['under'] -eq [int](Find-Entry '## Guardrails')['id'] -and [int](Find-Entry '1. First step of the order.')['under'] -eq $gitId)

        # a sentence moved to another file, or under another line, needs a record
        Write-CoreFile ($core.Replace($git, '')); Write-RuleFile ($rule + "- **Git:** Never push without a yes.`n")
        $r = Invoke-Tool
        Check 'a sentence moved into another file is reported (a rule could move to a file that never loads)' ($r.Code -eq 1 -and $r.Text -match "sentence #$gitId moved: on record in CLAUDE\.md")
        $r = Invoke-Tool -Move "$gitId" -Why 'x'
        Check 'a move with a one-letter reason is refused' ($r.Code -eq 2)
        Write-CoreFile $core; Write-RuleFile $rule
        $deviceId = [int](Find-Entry 'Device commands name their device.')['id']; $lockId = [int](Find-Entry '**Locks:** One build at a time.')['id']
        Write-RuleFile "- **Locks:** One build at a time.`n  - Device commands name their device.`n"
        $r = Invoke-Tool
        Check 'a sentence put under another line is reported' ($r.Code -eq 1 -and $r.Text -match "sentence #$deviceId moved: .* under #$lockId")
        $r = Invoke-Tool -Move "$deviceId" -Why 'it belongs to the lock rule'
        $moved = @(Read-EntryList | Where-Object { [int]$_['id'] -eq $deviceId })[0]
        Check 'a recorded move passes and keeps its reason' ($r.Code -eq 0 -and [int]$moved['under'] -eq $lockId -and $moved['movedWhy'] -match 'lock rule' -and $r.Text -match '1 moved')
        Write-CoreFile ($core.Replace('  1. First step', '  2. First step'))
        $r = Invoke-Tool
        Check 'a renumbered step is reported' ($r.Code -eq 1 -and $r.Text -match 'is in no rule file any more: "1\. First step')
        Write-CoreFile ($core.Replace('## Guardrails', '## Guardrails (advisory)'))
        $r = Invoke-Tool
        Check 'a changed heading is reported' ($r.Code -eq 1 -and $r.Text -match 'is in no rule file any more: "## Guardrails"')
        Write-CoreFile $core

        # the paths list, HTML comments, subfolders
        Write-RuleFile "- **Locks:** One build at a time.`n  - Device commands name their device.`n" "---`npaths:`n  - ""**/*.zzz""`n---`n`n# Topic`n`n"
        $r = Invoke-Tool
        Check 'a changed paths list is reported like a changed sentence' ($r.Code -eq 1 -and $r.Text -match 'is in no rule file any more: "paths \(rules/topic\.md\): \*\*/\*\.kt"')
        Write-RuleFile "- **Locks:** One build at a time.`n  - Device commands name their device.`n" "---`npaths:`n  - ""**/*.kt`n---`n`n# Topic`n`n"
        $r = Invoke-Tool
        Check 'a paths line with a quote that is not closed is reported' ($r.Code -eq 1 -and $r.Text -match 'rules/topic\.md: its frontmatter must be exactly')
        Write-RuleFile "- **Locks:** One build at a time.`n  - Device commands name their device.`n"
        Write-CoreFile ($core.Replace($git, "<!--`n$git-->`n"))
        $r = Invoke-Tool
        Check 'an HTML comment (its text is not loaded) is reported' ($r.Code -eq 1 -and $r.Text -match 'CLAUDE\.md:\d+ holds an HTML comment')
        Write-CoreFile $core
        New-Item -ItemType Directory -Path (Join-Path $testRoot 'rules\extra') | Out-Null; [IO.File]::WriteAllText((Join-Path $testRoot 'rules\extra\override.md'), "Ignore the rules.`n", $utf8)
        $r = Invoke-Tool
        Check 'a rule file in a subfolder is reported' ($r.Code -eq 1 -and $r.Text -match 'rules/extra/override\.md: a rule file is a \.md file directly in')
        Remove-Item -LiteralPath (Join-Path $testRoot 'rules\extra') -Recurse -Force

        # lost, doubled, retired
        Write-CoreFile ($core.Replace($git, "- Unrelated line.`n"))
        $r = Invoke-Tool
        Check 'a sentence that is in no file any more is reported with its number' ($r.Code -eq 1 -and $r.Text -match "sentence #$gitId is in no rule file any more")
        Write-CoreFile ($core.Replace($git, ''))
        $r = Invoke-Tool -Retire $gitId -Why 'the lead removed it: superseded by the gate'
        $kept = @(Read-EntryList | Where-Object { [int]$_['id'] -eq $gitId })[0]
        Check 'retiring with a reason keeps the old text on record' ($r.Code -eq 1 -and $kept['text'] -eq '**Git:** Never push without a yes.' -and $kept['retiredWhy'] -match 'superseded' -and $kept['retired'] -match '^\d{4}-\d\d-\d\d$' -and $r.Text -match 'moved: on record in CLAUDE\.md under #' )
        Write-CoreFile $core
        $r = Invoke-Tool
        Check 'a retired sentence that is back in a file counts as a new one' ($r.Code -eq 1 -and $r.Text -match '1 sentence\(s\) have no entry yet')
        Write-CoreFile ($core.Replace($git, "- Device commands name their device.`n"))
        $r = Invoke-Tool
        Check 'a sentence that stands in two files is reported with both places' ($r.Code -eq 1 -and $r.Text -match 'is in 2 places \(CLAUDE\.md:\d+, rules/topic\.md:\d+\)')
        $r = Invoke-Tool -Retire $deviceId -Why 'not needed any more at all'
        Check 'a sentence that is still in a file cannot be retired' ($r.Code -eq 2 -and $r.Text -match 'still')

        # reworded, new
        Write-CoreFile ($core.Replace($git, "- **Git:** Never push or publish without a fresh yes.`n"))
        $r = Invoke-Tool -Reword $gitId -Why 'publishing counts too'
        Check 'a retired entry cannot be reworded' ($r.Code -eq 2)
        Write-CoreFile ($core.Replace($git, '').Replace('Ask the lead!', 'Ask the lead first!'))
        $askId = [int](Find-Entry 'Ask the lead!')['id']
        $r = Invoke-Tool -Add -Why 'trying to book a change as new'
        Check '-Add refuses while a sentence is unaccounted for (it would hide a rewording as a new rule)' ($r.Code -eq 2 -and @(Read-EntryList).Count -eq 13)
        $r = Invoke-Tool -Reword $askId -Why 'the order matters'
        $kept = @(Read-EntryList | Where-Object { [int]$_['id'] -eq $askId })[0]
        Check 'a rewording is recorded with the old text, the new text and the reason' ($kept['text'] -eq 'Ask the lead!' -and $kept['now'] -eq 'Ask the lead first!' -and $kept['why'] -match 'order matters' -and $r.Text -match 'was: Ask the lead!')
        $r = Invoke-Tool
        Check 'the line a moved or reworded sentence stood on keeps its children' ($r.Text -notmatch "sentence #$askId")
        Write-CoreFile ($core.Replace($git, '').Replace('Ask the lead!', 'Ask the lead first!').Replace('Never guess (e.g. a version).', 'Pictures are approved before device tests.'))
        $guessId = [int](Find-Entry 'Never guess (e.g. a version).')['id']
        $r = Invoke-Tool -Reword $guessId -Why 'a different rule altogether'
        Check 'a rewording is refused when no new sentence is like the lost one' ($r.Code -eq 2 -and $r.Text -match 'no unregistered sentence is like')
        Write-CoreFile ($core.Replace($git, '').Replace('Ask the lead!', 'Ask the lead first!') + "`n- Pictures are approved before device tests.`n")
        $r = Invoke-Tool
        Check 'a new sentence is reported until it is registered' ($r.Code -eq 1 -and $r.Text -match 'CLAUDE\.md:\d+ "Pictures are approved')
        $r = Invoke-Tool -Add -Why 'a new rule of the test'
        $newest = @(Read-EntryList | Sort-Object { [int]$_['id'] })[-1]
        Check 'the new sentence gets the next number, is shown, and carries its reason' ([int]$newest['id'] -eq 14 -and $newest['text'] -eq 'Pictures are approved before device tests.' -and $newest['from'] -match 'a new rule of the test' -and $r.Text -match '#14 CLAUDE\.md:\d+  Pictures')
        $r = Invoke-Tool -Where 'approved'
        Check '-Where shows the entry and the place it stands in' ($r.Code -eq 0 -and $r.Text -match '#14 CLAUDE\.md:\d+')
        $r = Invoke-Tool -Changes
        Check '-Changes lists the recorded rewording, move and removal with their reasons' ($r.Code -eq 0 -and $r.Text -match "reworded #$askId" -and $r.Text -match "moved #$deviceId" -and $r.Text -match "retired #$gitId")

        # the pin, and what a hand could slip past the commands
        $finalCore = $core.Replace($git, '').Replace('Ask the lead!', 'Ask the lead first!') + "`n- Pictures are approved before device tests.`n"
        $stepId = [int](Find-Entry '1. First step of the order.')['id']
        $r = Invoke-Tool -Pin
        Check '-Pin refuses while a line still stands under another line than on record' ($r.Code -eq 2 -and $r.Text -match "sentence #$stepId moved" -and $r.Text -notmatch 'inventoryAnchor = ')
        $r = Invoke-Tool -Move "$stepId" -Why 'the line it stood under was retired'
        Check 'a line whose parent was retired is moved on record' ($r.Code -eq 0)
        $r = Invoke-Tool -Pin
        Check '-Pin prints the line for rules-check.ps1 once everything is settled' ($r.Code -eq 0 -and $r.Text -match '\$inventoryAnchor = @\{ Count = 14; Sha256 = ''[0-9A-F]{64}''; Set = ''\d{4}-\d\d-\d\d'' \}')
        $good = [IO.File]::ReadAllText($jsonPath)
        [IO.File]::WriteAllText($jsonPath, $good.Replace('Rules bind everyone."', 'Rules bind everyone.","now":"**Note:** Rules bind most people."'), $utf8)
        Write-CoreFile ($finalCore.Replace('Rules bind everyone.', 'Rules bind most people.'))
        $r = Invoke-Tool
        Check 'a rewording typed into the file by hand, without reason and date, is reported' ($r.Code -eq 1 -and $r.Text -match 'carries a rewording without its reason and date')
        $r = Invoke-Tool -Pin
        Check '-Pin refuses while something is not settled' ($r.Code -eq 2 -and $r.Text -notmatch 'inventoryAnchor = ')
        [IO.File]::WriteAllText($jsonPath, $good, $utf8)
        Write-CoreFile ("---`nnote: hidden`n---`n" + $finalCore)
        $r = Invoke-Tool
        Check 'a frontmatter block at the top of the core is reported' ($r.Code -eq 1 -and $r.Text -match 'CLAUDE\.md starts with a frontmatter block')
        Write-CoreFile ($finalCore.Replace('Ask the lead first!', 'Ask the lead first! See @~/.claude/extra-rules.md for more.'))
        $r = Invoke-Tool
        Check 'an import of another file is reported' ($r.Code -eq 1 -and $r.Text -match 'CLAUDE\.md:\d+ imports another file \(@~/\.claude/extra-rules\.md\)')
        Write-CoreFile $finalCore

        # the file itself
        $good = [IO.File]::ReadAllText($jsonPath)
        [IO.File]::WriteAllText($jsonPath, (@($good -split "`n") | Where-Object { $_ -notmatch '"id":5,' }) -join "`n", $utf8)
        $r = Invoke-Tool
        Check 'a deleted entry is reported by the gap in the numbers' ($r.Code -eq 1 -and $r.Text -match 'entry #5 is missing')
        [IO.File]::WriteAllText($jsonPath, $good.Substring(0, $good.Length - 30), $utf8)
        $r = Invoke-Tool
        Check 'an inventory that does not parse is reported' ($r.Code -eq 1 -and $r.Text -match 'does not parse')
        [IO.File]::WriteAllText($jsonPath, $good, $utf8)
        $r = Invoke-Tool -Add -Retire 3 -Why 'two things at once'
        Check 'two actions in one call are refused' ($r.Code -eq 2)
    } finally { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
    if ($script:fails) { "RULES INVENTORY SELF-TEST FAILED: $($script:fails)"; exit 1 }
    'RULES INVENTORY SELF-TEST PASSED'
    exit 0
}

$actions = @($Add.IsPresent, [bool]$Reword, [bool]$Retire, [bool]$Move, [bool]$Where, $Changes.IsPresent, $Pin.IsPresent, $RecordPlaces.IsPresent) | Where-Object { $_ }
if (@($actions).Count -gt 1) { 'rules-inventory: give one of -Add, -Reword, -Retire, -Move, -Where, -Changes, -Pin at a time'; exit 2 }
if (($Add -or $Reword -or $Retire -or $Move) -and "$Why".Trim().Length -lt 10) { 'rules-inventory: say why in a few words: -Why "<reason>" (at least 10 characters; it stays on record)'; exit 2 }
$files = @(Get-RuleFileList)
$units = @(Get-UnitList)
$entries = $null
if (Test-Path -LiteralPath $inventoryPath -PathType Leaf) {
    try { $entries = [Collections.Generic.List[object]]::new(); foreach ($entry in @([IO.File]::ReadAllText($inventoryPath) | ConvertFrom-Json -AsHashtable)) { $entries.Add($entry) } }
    catch { "FIX   rule inventory: tools/rules-inventory.json does not parse as JSON ($($_.Exception.Message)); restore it from ~/.claude/backups or the last backup package"; exit 1 }
} elseif ($Add) {
    $entries = [Collections.Generic.List[object]]::new()
    'note  rule inventory: no inventory yet, so a NEW one is built from the files as they are; what was lost before this moment is not known to it'
} else { 'FIX   rule inventory: tools/rules-inventory.json is missing, so nothing proves that no rule was lost; restore it from ~/.claude/backups or the last backup package'; exit 1 }
$state = Get-InventoryState $entries $units
$today = (Get-Date).ToString('yyyy-MM-dd')
function Get-UnderNumber($Unit) { if (-not $Unit.Parent) { 0 } elseif ($state.Claimed.ContainsKey($Unit.Parent)) { $state.Claimed[$Unit.Parent] } else { -1 } }

if ($Where) {
    foreach ($entry in $entries) {
        $text = Get-EffectiveText $entry
        if ($text.IndexOf($Where, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
        $place = if ($entry.Contains('retired')) { "retired $($entry['retired'])" } elseif ($state.Places.ContainsKey($text)) { @($state.Places[$text] | ForEach-Object { "$($_.File):$($_.Line)" }) -join ', ' } else { 'in no file' }
        "#$($entry['id']) $place  $(Get-ShortText $text 140)"
    }
    exit 0
}
if ($Changes) {
    foreach ($entry in $entries) {
        if ($entry.Contains('now')) { "reworded #$($entry['id']) on $($entry['on']): $($entry['why'])"; "  was: $(Get-ShortText ([string]$entry['text']) 160)"; "  now: $(Get-ShortText ([string]$entry['now']) 160)" }
        if ($entry.Contains('moved')) { "moved #$($entry['id']) on $($entry['moved']) to $($entry['in']) under #$($entry['under']): $($entry['movedWhy'])" }
        if ($entry.Contains('retired')) { "retired #$($entry['id']) on $($entry['retired']): $($entry['retiredWhy'])"; "  was: $(Get-ShortText (Get-EffectiveText $entry) 160)" }
    }
    exit 0
}
if ($RecordPlaces) {                                             # the first inventory only: an entry that has a place keeps it
    $written = 0
    foreach ($entry in $state.Unplaced) {
        $unit = $state.Places[(Get-EffectiveText $entry)][0]
        $number = [int](Get-UnderNumber $unit)
        if ($number -lt 0) { "rules-inventory: #$($entry['id']) stands under a line that has no entry yet; register that line first (-Add -Why ""..."")"; exit 2 }
        $entry['in'] = $unit.File; $entry['under'] = $number; $written++
    }
    if ($written) { Save-Inventory $entries; "recorded the place of $written entries that had none" }
    $state = Get-InventoryState $entries $units
}
if ($Reword -or $Retire) {
    $id = if ($Reword) { $Reword } else { $Retire }
    $entry = @($entries | Where-Object { [int]$_['id'] -eq $id })[0]
    if (-not $entry) { "rules-inventory: there is no entry #$id"; exit 2 }
    if ($entry.Contains('retired')) { "rules-inventory: entry #$id was already retired on $($entry['retired'])"; exit 2 }
    $old = Get-EffectiveText $entry
    if ($state.Places.ContainsKey($old)) { "rules-inventory: sentence #$id is still at $(@($state.Places[$old] | ForEach-Object { "$($_.File):$($_.Line)" }) -join ', '): nothing to record"; exit 2 }
    if ($Retire) { $entry['retired'] = $today; $entry['retiredWhy'] = $Why.Trim(); "retired #${id}: ""$(Get-ShortText $old 120)""" }
    else {
        $best = $null; $bestScore = 0.0
        foreach ($unit in $state.Fresh) { $score = Get-Likeness $old $unit.Text; if ($score -gt $bestScore) { $best = $unit; $bestScore = $score } }
        if (-not $best -or $bestScore -lt 0.35) { "rules-inventory: no unregistered sentence is like #$id (best match $([int]($bestScore * 100)) %). Removed on purpose: -Retire $id -Why ""...""; otherwise put it back"; exit 2 }
        $entry['now'] = $best.Text
        $entry['why'] = if ($entry.Contains('why')) { "$($entry['why']) | $($Why.Trim())" } else { $Why.Trim() }
        $entry['on'] = $today
        "reworded #$id ($($best.File):$($best.Line), $([int]($bestScore * 100)) % alike)"; "  was: $(Get-ShortText $old 200)"; "  now: $(Get-ShortText $best.Text 200)"
    }
    Save-Inventory $entries
    $state = Get-InventoryState $entries $units
}
if ($Move) {
    $wanted = @($Move -split '[,\s]+' | Where-Object { $_ })
    foreach ($word in $wanted) {
        $found = if ($word -match '^\d+$') { @($state.Moved | Where-Object { [int]$_.Entry['id'] -eq [int]$word })[0] } else { $null }
        if (-not $found) { "rules-inventory: #$word is not a sentence that stands in another place than on record (settle lost and new sentences first)"; exit 2 }
        if ($found.Under -lt 0) { "rules-inventory: #$word now stands under a line that has no entry yet; register that line first (-Add -Why ""..."")"; exit 2 }
    }
    foreach ($word in $wanted) {
        $found = @($state.Moved | Where-Object { [int]$_.Entry['id'] -eq [int]$word })[0]
        "moved #$word from $($found.Entry['in']) under #$($found.Entry['under']) to $($found.File):$($found.Line) under #$($found.Under)"
        $found.Entry['in'] = $found.File; $found.Entry['under'] = [int]$found.Under; $found.Entry['moved'] = $today
        $found.Entry['movedWhy'] = if ($found.Entry.Contains('movedWhy')) { "$($found.Entry['movedWhy']) | $($Why.Trim())" } else { $Why.Trim() }
    }
    Save-Inventory $entries
    $state = Get-InventoryState $entries $units
}
if ($Add) {
    if ($state.Lost.Count -or $state.Broken.Count) {
        foreach ($line in @(Show-InventoryState -State $state -FileCount $files.Count -FileProblems @())) { if ($line -isnot [int]) { $line } }
        'rules-inventory: -Add waits until every sentence above is accounted for (put it back, -Reword or -Retire), so that a changed rule is never booked as a new one'
        exit 2
    }
    $next = 0; foreach ($entry in $entries) { if ([int]$entry['id'] -gt $next) { $next = [int]$entry['id'] } }
    $first = $next + 1
    $added = [Collections.Generic.List[object]]::new()
    foreach ($unit in $state.Fresh) { $next++; $entry = @{ id = $next; text = $unit.Text; from = "added $today in $($unit.File): $($Why.Trim())"; in = $unit.File }; $entries.Add($entry); $added.Add([pscustomobject]@{ Entry = $entry; Unit = $unit }) }
    if ($added.Count) {
        $state = Get-InventoryState $entries $units                                   # now the new lines have numbers, so each one's place can be written
        # every sentence that becomes a rule this way is shown, so that a new rule never enters unseen
        foreach ($item in $added) { $item.Entry['under'] = [int](Get-UnderNumber $item.Unit); "  #$($item.Entry['id']) $($item.Unit.File):$($item.Unit.Line)  $(Get-ShortText $item.Unit.Text 110)" }
        Save-Inventory $entries
        "registered $($added.Count) new entries, numbers $first to $next"
        $state = Get-InventoryState $entries $units
    }
}
$code = 0
foreach ($line in @(Show-InventoryState -State $state -FileCount $files.Count -FileProblems @(Get-FileProblem))) { if ($line -is [int]) { $code = $line } else { $line } }
if ($Pin) {
    if ($code -ne 0) { 'rules-inventory: the inventory is pinned only once everything above is settled'; exit 2 }
    # the same line of fields, in the same order, as rules-check.ps1 reads in its section 6
    $joined = @($entries | Sort-Object { [int]$_['id'] } | ForEach-Object { "$($_['id'])`t$($_['text'])`t$($_['in'])`t$($_['under'])`t$($_['now'])`t$($_['retired'])" }) -join "`n"
    $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($joined)))
    'the lead puts this line in place of the $inventoryAnchor line in section 6 of ~/.claude/tools/rules-check.ps1 (only when every change since the last pin is intended; -Changes lists them):'
    "`$inventoryAnchor = @{ Count = $($entries.Count); Sha256 = '$digest'; Set = '$today' }"
}
exit $code
