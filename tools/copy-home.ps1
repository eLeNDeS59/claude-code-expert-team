<#
.SYNOPSIS
  Brings one copy's work home into the main tree (~/.claude/rules/copies-and-claims.md, "Writers in their own copy", step 4) in one
  checked step instead of a hand-typed recipe. Only the lead runs it, holding the build lock.

.DESCRIPTION
  Look first (changes nothing):
    pwsh -NoProfile -File ~/.claude/tools/copy-home.ps1 -Look -Copy <copy folder> -Main <main tree folder>
  Bring it home:
    ... -Copy <copy folder> -Main <main tree folder> -Patches <folder outside both trees>
        -LockFolder <shared lock folder> -LockName <project>-build -LockToken <token of the build lock you hold>
  Self-test:
    ... -SelfTest      (throw-away repositories in the temp folder only; no real repository is touched)

  What it does, in this order:
    1. checks, before anything is changed: -Main is the repository's main work tree and -Copy one of its copies; the
       copy holds no commits of its own and no git repository inside it; the main tree is not in the middle of a
       merge or rebase, has no unresolved conflict and no unstaged deletion in a file the copy touches; no touched
       file is held open by another program; this copy has not come home before; the build lock file carries the
       given token (a reminder that the lock is needed, not proof that it is yours);
    2. in the copy: names what git ignores (it never travels), stages everything (git add -A) and lets git write the
       patch itself, byte for byte (no text conversion of documents, no shell in between);
    3. in the main tree: stages the main tree's own open edits in the files the patch touches, then applies the
       patch with a three-way merge;
    4. reads the result from git's exit code, the index and git status, never from git's messages, and checks that
       every file the main tree had not changed arrived exactly as it is in the copy.
  It never commits, pushes, creates or deletes a branch, removes a copy, or forces a patch. The only files it ever
  writes back are its own part-written ones after an apply that failed half way: they are put back from the index,
  which holds every edit at that moment.

  Exit codes:
    0  all of it is home and staged (or there was nothing to bring)
    2  the rest is home; the named files need the lead's decision (a conflict, or a file that arrived different)
    3  nothing was applied (the cause is named; fix it and run again)
    4  the work tree was left part-written and could not be put back: nothing is repeated until project-lead has
       checked the main tree by hand
    1  wrong use or a refused pre-check
  Keep the patch file until the work is committed. A copy comes home once: a later fix is a small edit in the main
  tree or a new copy. Remove the copy only after the main tree builds and passes the affected tests.
  Git on Windows does not see a rename that only changes the case of letters; such a rename does not travel.
#>
param(
    [switch]$Look, [switch]$SelfTest,
    [string]$Copy, [string]$Main, [string]$Patches,
    [string]$LockFolder, [string]$LockName, [string]$LockToken
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch { Write-Debug "the console keeps its own encoding: $($_.Exception.Message)" }     # git prints file names as UTF-8
$gitCommand = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gitCommand) { throw 'git was not found.' }
$git = $gitCommand.Source
$unmergedCodes = 'DD', 'AU', 'UD', 'UA', 'DU', 'AA', 'UU'

function Invoke-Git([string]$Tree, [string[]]$A) {
    $previous = $ErrorActionPreference; $ErrorActionPreference = 'Continue'      # git's warnings on stderr are not failures; the exit code is
    try {
        $all = @(& $git -C $Tree -c core.quotepath=false @A 2>&1)
        $code = $LASTEXITCODE
        [pscustomobject]@{
            Code = $code
            Out  = @($all | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] } | ForEach-Object { "$_" })      # only this is ever parsed
            Err  = @($all | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | ForEach-Object { "$_" })
        }
    } finally { $ErrorActionPreference = $previous }
}
function Split-Zero($Lines) { @((($Lines -join "`n") -split "`0") | Where-Object { $_ }) }
# git status --porcelain -z : one object per entry (Code = the two status letters, Path and Old with forward slashes)
function Get-Entry([string]$Tree, [string[]]$A) {
    $result = Invoke-Git $Tree (@('status', '--porcelain', '-z') + $A)
    if ($result.Code -ne 0) { throw "git status failed in ${Tree}: $($result.Err -join ' ')" }
    $fields = @(($result.Out -join "`n") -split "`0")
    for ($i = 0; $i -lt $fields.Count; $i++) {
        $field = [string]$fields[$i]
        if ($field.Length -lt 4) { continue }
        $code = $field.Substring(0, 2); $old = $null
        if ($code[0] -eq 'R' -or $code[0] -eq 'C') { $i++; if ($i -lt $fields.Count) { $old = [string]$fields[$i] } }      # a rename is followed by its old name
        [pscustomobject]@{ Code = $code; Path = $field.Substring(3); Old = $old }
    }
}
function Get-StatusText([string]$Tree) { (Invoke-Git $Tree @('status', '--porcelain', '-z', '-uall')).Out -join "`n" }
# path -> blob id, read from the index (ls-files -s) or from a commit (ls-tree); $Pattern: group 1 = blob, group 2 = path
function Get-BlobMap([string]$Tree, [string[]]$Command, $Paths, [string]$Pattern) {
    $map = [Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)
    for ($i = 0; $i -lt $Paths.Count; $i += 40) {
        $part = @($Paths[$i..([math]::Min($Paths.Count, $i + 40) - 1)])
        $result = Invoke-Git $Tree (@('--literal-pathspecs') + $Command + @('--') + $part)
        foreach ($field in (Split-Zero $result.Out)) { $found = [regex]::Match($field, $Pattern); if ($found.Success) { $map[$found.Groups[2].Value] = $found.Groups[1].Value } }
    }
    , $map
}
function Get-MapValue($Map, [string]$Key) { if ($Map.ContainsKey($Key)) { $Map[$Key] } else { '' } }
function Test-Held([string]$Path) {                    # another program holds the file open
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    for ($attempt = 0; $attempt -lt 3; $attempt++) {
        try { [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None).Dispose(); return $false } catch { Start-Sleep -Milliseconds 150 }
    }
    $true
}
function Exit-Refused([string]$Why) { [Console]::Error.WriteLine("REFUSED: $Why"); exit 1 }
function Get-FullPath([string]$Tree, [string]$Value) { [IO.Path]::GetFullPath($(if ([IO.Path]::IsPathRooted($Value)) { $Value } else { Join-Path $Tree $Value })).TrimEnd('\', '/') }
function Get-Shown([string]$Path) { if ($Path.StartsWith('-')) { "./$Path" } else { $Path } }      # a name that starts with a dash would be read as an option

if (-not $SelfTest) {
    if (-not $Copy -or -not $Main) { throw 'Give -Copy <copy folder> and -Main <main tree folder> (and -Look to change nothing).' }
    foreach ($folder in $Copy, $Main) { if (-not (Test-Path -LiteralPath $folder -PathType Container)) { Exit-Refused "folder not found: $folder. Nothing was changed." } }
    $copyTree = (Resolve-Path -LiteralPath $Copy).ProviderPath.TrimEnd('\', '/')
    $mainTree = (Resolve-Path -LiteralPath $Main).ProviderPath.TrimEnd('\', '/')
    if ($copyTree -eq $mainTree) { Exit-Refused 'the copy and the main tree are the same folder. Nothing was changed.' }
    $common = @{}; $gitDir = @{}
    foreach ($tree in $copyTree, $mainTree) {
        $top = Invoke-Git $tree @('rev-parse', '--show-toplevel')
        if ($top.Code -ne 0 -or -not $top.Out.Count -or (Get-FullPath $tree ([string]$top.Out[0])) -ne $tree) { Exit-Refused "$tree is not the top folder of a git work tree. Nothing was changed." }
        $shared = Invoke-Git $tree @('rev-parse', '--git-common-dir'); $private = Invoke-Git $tree @('rev-parse', '--git-dir')
        if ($shared.Code -ne 0 -or $private.Code -ne 0) { Exit-Refused "$tree is not a git work tree. Nothing was changed." }
        $common[$tree] = Get-FullPath $tree ([string]$shared.Out[0]); $gitDir[$tree] = Get-FullPath $tree ([string]$private.Out[0])
    }
    if ($common[$copyTree] -ne $common[$mainTree]) { Exit-Refused 'the two folders are not work trees of the same repository. Nothing was changed.' }
    if ($gitDir[$mainTree] -ne $common[$mainTree]) { Exit-Refused "-Main must be the repository's main work tree, but $mainTree is a copy. Were -Copy and -Main swapped? Nothing was changed." }
    if ($gitDir[$copyTree] -eq $common[$copyTree]) { Exit-Refused "-Copy must be a copy (a linked work tree), but $copyTree is the main work tree. Were -Copy and -Main swapped? Nothing was changed." }
    foreach ($name in 'MERGE_HEAD', 'CHERRY_PICK_HEAD', 'REVERT_HEAD', 'rebase-merge', 'rebase-apply') {
        if (Test-Path -LiteralPath (Join-Path $gitDir[$mainTree] $name)) { Exit-Refused "the main tree is in the middle of a merge, cherry-pick, revert or rebase ($name). Finish that first. Nothing was changed." }
    }
    $copyHead = Invoke-Git $copyTree @('rev-parse', 'HEAD')
    if ($copyHead.Code -ne 0) { Exit-Refused 'the copy has no commit to compare with. Nothing was changed.' }
    $headId = [string]$copyHead.Out[0]
    $ancestor = Invoke-Git $mainTree @('merge-base', '--is-ancestor', $headId, 'HEAD')
    if ($ancestor.Code -ne 0) { Exit-Refused 'the copy holds commits the main tree does not have. A writer never commits in a copy; this tool carries uncommitted work only. Look at the copy with project-lead before anything else. Nothing was changed.' }

    $copyEntries = @(Get-Entry $copyTree @('-uall', '--ignored'))
    $ignored = @($copyEntries | Where-Object { $_.Code -eq '!!' })
    $changes = @($copyEntries | Where-Object { $_.Code -ne '!!' })
    $embedded = @($changes | Where-Object { ($_.Code -eq '??' -and $_.Path.EndsWith('/')) -or (Test-Path -LiteralPath (Join-Path (Join-Path $copyTree ($_.Path.TrimEnd('/') -replace '/', '\')) '.git')) })      # untracked or already staged by the writer
    if ($embedded.Count) { Exit-Refused "the copy holds a git repository of its own in $($embedded[0].Path) ; git would bring it home as an empty folder. Remove the .git folder inside it (and unstage that folder if it was staged), or keep it out of the task. Nothing was changed." }
    $mainEntries = @(Get-Entry $mainTree @('-uall'))
    if ($mainEntries | Where-Object { $_.Code -in $unmergedCodes }) { Exit-Refused 'the main tree already holds an unresolved conflict. Resolve it first. Nothing was changed.' }
    $changed = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($entry in $changes) { [void]$changed.Add($entry.Path); if ($entry.Old) { [void]$changed.Add($entry.Old) } }
    $open = @($mainEntries | Where-Object { $changed.Contains($_.Path) -and ($_.Code -eq '??' -or $_.Code[1] -ne ' ') })

    $ignoredGroups = @($ignored | Group-Object { ($_.Path -split '/')[0] } | Sort-Object Count -Descending | ForEach-Object { if ($_.Count -gt 1 -or $_.Group[0].Path.EndsWith('/')) { "$($_.Name)/ ($($_.Count))" } else { $_.Group[0].Path } })
    "copy: $copyTree"
    "main: $mainTree"
    "in the copy: $($changes.Count) changed file(s); git-ignored, never travelling: $(if ($ignoredGroups.Count) { $ignoredGroups -join ', ' } else { 'nothing' })"
    "in the main tree: $($open.Count) of those file(s) hold open edits of the main tree itself$(if ($open.Count) { ': ' + ((@($open | Select-Object -First 8 | ForEach-Object { $_.Path }) -join ', ')) } else { '' })"
    if ($Look) {
        foreach ($entry in @($changes | Select-Object -First 80)) { "  $($entry.Code) $($entry.Path)$(if ($entry.Old) { "   (was $($entry.Old))" })" }
        if ($changes.Count -gt 80) { "  ... and $($changes.Count - 80) more" }
        'LOOK ONLY: nothing was changed.'
        exit 0
    }

    if (-not $Patches -or -not $LockFolder -or -not $LockName -or -not $LockToken) { Exit-Refused 'give -Patches, -LockFolder, -LockName and -LockToken. Take the build lock first: lock.ps1 -Acquire prints the token. Nothing was changed.' }
    if (-not (Test-Path -LiteralPath $Patches -PathType Container)) { Exit-Refused "patch folder not found: $Patches. Nothing was changed." }
    $patchFolder = (Resolve-Path -LiteralPath $Patches).ProviderPath.TrimEnd('\', '/')
    foreach ($tree in $copyTree, $mainTree) { if ($patchFolder -eq $tree -or $patchFolder.StartsWith($tree + '\', [StringComparison]::OrdinalIgnoreCase)) { Exit-Refused 'the patch folder must lie outside both trees. Nothing was changed.' } }
    $lockLeaf = ($LockName -replace '\.lock$', '')
    if ($lockLeaf -notmatch '-build$') { Exit-Refused "home-coming is done under the BUILD lock (<project>-build); '$LockName' is not one. Nothing was changed." }
    $lockFile = Join-Path $LockFolder "$lockLeaf.lock"
    if (-not (Test-Path -LiteralPath $lockFile -PathType Leaf)) { Exit-Refused "the build lock $lockLeaf.lock is not held. Take it first with lock.ps1 -Acquire. Nothing was changed." }
    if (@([IO.File]::ReadAllLines($lockFile)) -cnotcontains "owner=$LockToken") { Exit-Refused "the build lock $lockLeaf.lock is held by another session. Nothing was changed." }
    $leaf = Split-Path $copyTree -Leaf
    $homeMark = Join-Path $patchFolder "$leaf.home"; $halfMark = Join-Path $patchFolder "$leaf.part-written"
    if (Test-Path -LiteralPath $halfMark -PathType Leaf) { Exit-Refused "an earlier home-coming of this copy stopped part-way ($halfMark). project-lead checks the main tree by hand and removes that file before anything else. Nothing was changed." }
    if (Test-Path -LiteralPath $homeMark -PathType Leaf) {
        $mark = @([IO.File]::ReadAllLines($homeMark))
        if ($mark.Count -ge 2 -and $mark[0] -eq $copyTree -and $mark[1] -ceq $headId) { Exit-Refused "this copy already came home ($homeMark). A copy comes home once: a later fix is a small edit in the main tree or a new copy. (Only if this is a NEW copy that happens to have the same folder and starting commit: remove that file first.) Nothing was changed." }
    }
    if (-not $changes.Count) { 'NOTHING TO BRING HOME: the copy has no changes.'; exit 0 }
    $gone = @($mainEntries | Where-Object { $changed.Contains($_.Path) -and $_.Code[1] -eq 'D' })
    if ($gone.Count) { Exit-Refused "the main tree has deleted $(Get-Shown $gone[0].Path) from its work tree without staging that, and the copy touches the same file. This tool never stages a deletion by itself: stage it or bring the file back first. Nothing was changed." }
    foreach ($path in $changed) {
        $parts = @($path.TrimEnd('/') -split '/')
        for ($i = 1; $i -lt $parts.Count; $i++) {
            $parent = ($parts[0..($i - 1)]) -join '\'
            if ($changed.Contains(($parent -replace '\\', '/'))) { continue }                        # the copy itself turns that file into a folder: git handles it
            if (Test-Path -LiteralPath (Join-Path $mainTree $parent) -PathType Leaf) { Exit-Refused "in the main tree '$($parent -replace '\\', '/')' is a file, but the copy needs it as a folder (for $path). Nothing was changed." }
        }
        if (Test-Held (Join-Path $mainTree ($path -replace '/', '\'))) { Exit-Refused "another program holds $path open in the main tree. Close it (an editor, a preview, a running build) and run this again. Nothing was changed." }
    }

    # the copy: stage everything, git writes the patch itself, byte for byte (no text conversion of documents)
    $staged = Invoke-Git $copyTree @('add', '-A')
    if ($staged.Code -ne 0) { Exit-Refused "git add failed in the copy: $($staged.Err -join ' ') The main tree was not touched." }
    $plain = @('diff', '--cached', '--no-textconv', '--no-ext-diff', '--no-color')
    $patch = Join-Path $patchFolder ("$leaf-$(Get-Date -Format 'yyyyMMdd-HHmmss').patch")
    $gitlink = @((Invoke-Git $copyTree ($plain + @('--raw', '--no-renames', 'HEAD'))).Out | Where-Object { $_ -match '^:\d{6} 160000 ' })
    if ($gitlink.Count) { Exit-Refused "the copy's changes contain a git repository as an entry of its own ($(($gitlink[0] -split "`t")[-1])); it would arrive as an empty folder. Take it out of the copy's staged changes. The copy's changes are staged in the copy; the main tree was not touched." }
    $written = Invoke-Git $copyTree ($plain + @('--binary', '--unified=3', '--src-prefix=a/', '--dst-prefix=b/', 'HEAD', "--output=$patch"))
    if ($written.Code -ne 0 -or -not (Test-Path -LiteralPath $patch -PathType Leaf)) {
        if (Test-Path -LiteralPath $patch -PathType Leaf) { Remove-Item -LiteralPath $patch -Force }
        Exit-Refused "git could not write the patch: $($written.Err -join ' ') The copy's changes are staged in the copy; the main tree was not touched."
    }
    if ((Get-Item -LiteralPath $patch).Length -eq 0) { Remove-Item -LiteralPath $patch -Force; 'NOTHING TO BRING HOME: the copy equals its starting commit.'; exit 0 }
    $names = Invoke-Git $copyTree ($plain + @('--name-only', '--no-renames', '-z', 'HEAD'))      # --no-renames: the old name of a renamed file is touched too
    $touchedList = @(Split-Zero $names.Out)
    $touched = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($name in $touchedList) { [void]$touched.Add($name) }

    # the main tree: its own open edits in those files are staged first, so git can merge instead of refusing
    $own = @($mainEntries | Where-Object { $touched.Contains($_.Path) -and ($_.Code -eq '??' -or ($_.Code[1] -ne ' ' -and $_.Code[1] -ne 'D')) } | ForEach-Object { $_.Path })
    for ($i = 0; $i -lt $own.Count; $i += 40) {
        $part = @($own[$i..([math]::Min($own.Count, $i + 40) - 1)])
        $add = Invoke-Git $mainTree (@('--literal-pathspecs', 'add', '--') + $part)
        if ($add.Code -ne 0) { "NOTHING WAS APPLIED: the main tree's own edits could not be staged: $($add.Err -join ' ')"; "patch kept at: $patch"; exit 3 }
    }
    $ownSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($name in $own) { [void]$ownSet.Add($name) }
    $entriesBefore = @(Get-Entry $mainTree @('-uall'))
    $statusBefore = Get-StatusText $mainTree
    $treeBefore = Invoke-Git $mainTree @('write-tree')
    $indexPattern = '^\d+ ([0-9a-f]+) 0\t(.*)$'
    $mainBefore = Get-BlobMap -Tree $mainTree -Command @('ls-files', '-s', '-z') -Paths $touchedList -Pattern $indexPattern
    $renamedFrom = [Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)      # new name -> old name
    $pairs = @(Split-Zero (Invoke-Git $copyTree ($plain + @('--name-status', '-z', 'HEAD'))).Out)
    for ($i = 0; $i -lt $pairs.Count; $i++) {
        if ($pairs[$i] -cmatch '^[RC]\d*$' -and $i + 2 -lt $pairs.Count) { $renamedFrom[[string]$pairs[$i + 2]] = [string]$pairs[$i + 1]; $i += 2 }
        elseif ($pairs[$i] -cmatch '^[A-Z]\d*$') { $i++ }
    }

    $hold = $null                                        # self-test only: stands in for a program that opens a file at the wrong moment
    if ($env:COPY_HOME_SELFTEST_HOLD -and (Test-Path -LiteralPath (Join-Path $mainTree $env:COPY_HOME_SELFTEST_HOLD) -PathType Leaf)) { $hold = [IO.File]::Open((Join-Path $mainTree $env:COPY_HOME_SELFTEST_HOLD), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None) }
    try { $apply = Invoke-Git $mainTree @('apply', '--3way', '--whitespace=nowarn', $patch) } finally { if ($hold) { $hold.Dispose() } }
    $after = @(Get-Entry $mainTree @('-uall'))
    $conflicts = @($after | Where-Object { $_.Code -in $unmergedCodes })
    $markText = "$copyTree`n$headId`n$(Split-Path $patch -Leaf)`n"
    function Save-Mark([string]$Path) { try { [IO.File]::WriteAllText($Path, $markText) } catch { "WARNING: the note $Path could not be written ($($_.Exception.Message)); remember yourself that this copy has come home." } }

    if ($conflicts.Count) {
        Save-Mark $homeMark
        "CONFLICTS: $($conflicts.Count) of $($touchedList.Count) file(s) need the lead's decision; the rest is applied and staged."
        foreach ($entry in $conflicts) {
            $second = ''
            foreach ($field in (Split-Zero (Invoke-Git $mainTree @('--literal-pathspecs', 'ls-files', '-u', '-z', '--', $entry.Path)).Out)) { $found = [regex]::Match($field, '^\d+ ([0-9a-f]+) 2\t'); if ($found.Success) { $second = $found.Groups[1].Value } }
            $work = if (Test-Path -LiteralPath (Join-Path $mainTree ($entry.Path -replace '/', '\')) -PathType Leaf) { [string](Invoke-Git $mainTree @('hash-object', '--', $entry.Path)).Out[0] } else { '' }
            $shown = Get-Shown $entry.Path
            if ($second -and $work -ceq $second) { "  $($entry.Code) $($entry.Path)   NO conflict markers: git could not merge this kind of file and the main tree's version is in place. Take the copy's with:  git checkout --theirs `"$shown`"  and check it equals the copy's file, or keep the main tree's on purpose; then  git add `"$shown`"" }
            else { "  $($entry.Code) $($entry.Path)   read both sides between the conflict markers, resolve, then  git add `"$shown`"" }
        }
        "main tree's own open edits staged first: $($own.Count) file(s)"
        "patch kept at: $patch   (keep it until the work is committed)"
        'next: resolve every file above, then build and run the affected tests in the main tree before you release the build lock. This copy does not come home a second time.'
        exit 2
    }
    if ($apply.Code -ne 0) {
        $putBack = $false
        if ((Get-StatusText $mainTree) -cne $statusBefore) {
            # git stopped half way. The index still holds every edit; the files this failed step wrote are put back from it.
            $treeAfter = Invoke-Git $mainTree @('write-tree')
            $indexIntact = $treeBefore.Code -eq 0 -and $treeAfter.Code -eq 0 -and [string]$treeAfter.Out[0] -ceq [string]$treeBefore.Out[0]
            if ($indexIntact) {
                $tracked = @($touchedList | Where-Object { $mainBefore.ContainsKey([string]$_) })
                for ($i = 0; $i -lt $tracked.Count; $i += 40) {
                    $part = @($tracked[$i..([math]::Min($tracked.Count, $i + 40) - 1)])
                    $null = Invoke-Git $mainTree (@('--literal-pathspecs', 'checkout-index', '--force', '-u', '--') + $part)      # -u: without it git keeps calling a restored file changed when its line endings were converted
                }
                $untrackedBefore = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
                foreach ($entry in $entriesBefore) { if ($entry.Code -eq '??') { [void]$untrackedBefore.Add($entry.Path) } }
                foreach ($entry in @(Get-Entry $mainTree @('-uall'))) {                              # a file the failed step created a moment ago
                    if ($entry.Code -eq '??' -and $touched.Contains($entry.Path) -and -not $untrackedBefore.Contains($entry.Path)) { Remove-Item -LiteralPath (Join-Path $mainTree ($entry.Path -replace '/', '\')) -Force -ErrorAction SilentlyContinue }
                }
                $putBack = (Get-StatusText $mainTree) -ceq $statusBefore
            }
            if (-not $putBack) {
                Save-Mark $halfMark
                "PART-WRITTEN: git stopped half way (exit $($apply.Code)) and the main tree could not be put back as it was."
                foreach ($line in @($apply.Err | Select-Object -First 12)) { "  $line" }
                "The main tree's own edits in the touched files were staged before the apply, so they are in the index$(if ($indexIntact) { '' } else { ' unless git changed the index too: compare it first' })."
                'Do not run this tool again. project-lead compares the work tree with the index file by file (git status, git diff), puts it right by hand, then removes'
                "  $halfMark"
                "patch kept at: $patch"
                exit 4
            }
        }
        "NOTHING WAS APPLIED (git apply ended with $($apply.Code))$(if ($putBack) { '; the files git had already written were put back with the content they had (in git''s usual line endings)' })."
        "git's own words, for the cause only:"
        foreach ($line in @($apply.Err | Select-Object -First 12)) { "  $line" }
        $stuck = @($apply.Err | ForEach-Object { $named = [regex]::Match($_, '^error: (?:patch failed: )?(.+?):(?: \d+)?(?: .*)?$'); if ($named.Success -and $touched.Contains($named.Groups[1].Value)) { $named.Groups[1].Value } } | Select-Object -Unique)
        foreach ($path in $stuck) { "  BY HAND: $path   git cannot place this file by itself" }
        if ($own.Count) { "the main tree's own edits in $($own.Count) file(s) are now staged; their content is unchanged." }
        "patch kept at: $patch"
        'next: fix the cause and run this tool again. When git names a file that one side deleted or renamed while the other side changed it, or a file that is in the way in the main tree, git cannot merge that one: put THAT file in the COPY back to what it was when the copy was made (so the patch no longer mentions it), run this tool again for the rest, then make that one file''s change in the main tree by hand. Its edit in the copy does not come home by itself. Never force the patch and never copy files over.'
        exit 3
    }

    # all applied: every file the main tree had not changed itself must now be exactly the copy's
    $base = Get-BlobMap -Tree $copyTree -Command @('ls-tree', '-r', '-z', 'HEAD') -Paths $touchedList -Pattern '^\d+ \w+ ([0-9a-f]+)\t(.*)$'
    $copyIndex = Get-BlobMap -Tree $copyTree -Command @('ls-files', '-s', '-z') -Paths $touchedList -Pattern $indexPattern
    $mainAfter = Get-BlobMap -Tree $mainTree -Command @('ls-files', '-s', '-z') -Paths $touchedList -Pattern $indexPattern
    $different = @($touchedList | Where-Object {
            $source = if ($renamedFrom.ContainsKey($_)) { $renamedFrom[$_] } else { $_ }                # a renamed file is merged with what the main tree did under the old name
            (Get-MapValue $mainBefore $source) -ceq (Get-MapValue $base $source) -and (Get-MapValue $mainBefore $_) -ceq (Get-MapValue $base $_) -and (Get-MapValue $mainAfter $_) -cne (Get-MapValue $copyIndex $_)
        })
    Save-Mark $homeMark
    if ($different.Count) {
        "ARRIVED DIFFERENT: $($different.Count) of $($touchedList.Count) file(s) are applied but are not what the copy holds (a git setting changed them on the way). The rest is home and staged."
        foreach ($path in @($different | Select-Object -First 40)) { "  $path   compare it with the copy's file and put the copy's content in by hand, then  git add `"$(Get-Shown $path)`"" }
        "patch kept at: $patch   (keep it until the work is committed)"
        exit 2
    }
    "ALL HOME: $($touchedList.Count) file(s) from the copy are applied and staged in the main tree, each checked against the copy."
    foreach ($path in @($touchedList | Select-Object -First 40)) { "  $path$(if ($ownSet.Contains($path)) { '   (merged with the main tree''s own open edit)' })" }
    if ($touchedList.Count -gt 40) { "  ... and $($touchedList.Count - 40) more" }
    "main tree's own open edits staged first: $($own.Count) file(s)$(if ($own.Count) { ' (an earlier staged version of such a file is replaced by its current content)' })"
    "patch kept at: $patch   (keep it until the work is committed)"
    'next: build and run the affected tests in the main tree, then release the build lock. Remove the copy only after that.'
    exit 0
}

# ---------------------------------------------------------------------------------------------------------------
# -SelfTest: throw-away repositories in the temp folder. Run it after any change to this file.
# ---------------------------------------------------------------------------------------------------------------
$pwsh = (Get-Process -Id $PID).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ('copy-home selftest ' + [char]0x15F + [char]0x11F + ' ' + [guid]::NewGuid().ToString('N'))     # spaces and non-ASCII letters on purpose
$turkish = ([string][char]0x15F + [char]0x11F + [char]0x131) + '.txt'
$env:GIT_AUTHOR_NAME = 'selftest'; $env:GIT_AUTHOR_EMAIL = 'selftest@example.invalid'; $env:GIT_COMMITTER_NAME = 'selftest'; $env:GIT_COMMITTER_EMAIL = 'selftest@example.invalid'
$script:fails = 0
function Check([string]$What, [bool]$Ok) { if ($Ok) { "ok    $What" } else { "FAIL  $What"; $script:fails++ } }
function Invoke-Self([string[]]$A) {
    $out = & $pwsh -NoProfile -File $PSCommandPath @A 2>&1
    [pscustomobject]@{ Code = $LASTEXITCODE; Out = ($out | Out-String) }
}
function Write-Text([string]$Path, [string]$Text) { New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null; [IO.File]::WriteAllText($Path, $Text, [Text.UTF8Encoding]::new($false)) }
function Read-Text([string]$Path) { ([IO.File]::ReadAllText($Path)) -replace "`r`n", "`n" }
function Read-Byte([string]$Path) { [IO.File]::ReadAllBytes($Path) -join ',' }
function Save-Snapshot([string]$Tree) {      # one commit of everything in the tree, made with plumbing so no hook, signature or editor is involved
    $null = Invoke-Git $Tree @('add', '-A')
    $treeId = [string](Invoke-Git $Tree @('write-tree')).Out[0]
    $parent = Invoke-Git $Tree @('rev-parse', '--verify', '-q', 'HEAD')
    $arguments = @('commit-tree', $treeId, '-m', 'selftest') + $(if ($parent.Code -eq 0) { @('-p', [string]$parent.Out[0]) } else { @() })
    $commit = [string](Invoke-Git $Tree $arguments).Out[0]
    $null = Invoke-Git $Tree @('update-ref', 'HEAD', $commit)
}
# The layout Claude Code makes: the copy lies inside the main tree, in a folder the main tree ignores.
function Initialize-Pair([string]$Name) {
    $base = Join-Path $work $Name
    $pair = [pscustomobject]@{ Main = (Join-Path $base 'main tree'); Copy = (Join-Path $base 'main tree\.claude\worktrees\cp'); Locks = (Join-Path $base 'locks'); Patches = (Join-Path $base 'patches') }
    foreach ($folder in $pair.Main, $pair.Locks, $pair.Patches) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    $null = & $git init -q $pair.Main 2>&1
    $null = Invoke-Git $pair.Main @('config', 'core.autocrlf', 'true')
    $null = Invoke-Git $pair.Main @('config', 'diff.shout.textconv', 'echo')                           # stands in for Git for Windows' own document-to-text setting
    Write-Text (Join-Path $pair.Main '.gitignore') ".claude/worktrees/`n*.tmp`n"
    Write-Text (Join-Path $pair.Main '.gitattributes') "*.pdf diff=shout`n*.lock -merge`n"
    Write-Text (Join-Path $pair.Main 'a.txt') "line1`nline2`nline3`n"
    Write-Text (Join-Path $pair.Main 'm.txt') "m1`nm2`nm3`n"
    Write-Text (Join-Path $pair.Main 'old.txt') "old`n"
    Write-Text (Join-Path $pair.Main 'deps.lock') "dep 1`n"
    Write-Text (Join-Path $pair.Main $turkish) "ilk`n"
    [IO.File]::WriteAllBytes((Join-Path $pair.Main 'img.bin'), [byte[]](0, 1, 2, 98, 97, 115, 101))
    [IO.File]::WriteAllBytes((Join-Path $pair.Main 'guide.pdf'), [byte[]](37, 80, 68, 70, 0, 1, 2, 3, 103, 49))
    Save-Snapshot $pair.Main
    $null = Invoke-Git $pair.Main @('worktree', 'add', '-q', $pair.Copy, '-b', "worktree-$Name", 'HEAD')
    Write-Text (Join-Path $pair.Locks 'demo-build.lock') "home-coming`nowner=TOKEN123`nmode=held`n"
    $pair
}
function Get-CallArgument($Pair, [string]$Token = 'TOKEN123', [string]$Lock = 'demo-build') { @('-Copy', $Pair.Copy, '-Main', $Pair.Main, '-Patches', $Pair.Patches, '-LockFolder', $Pair.Locks, '-LockName', $Lock, '-LockToken', $Token) }
function Get-Status([string]$Tree) { (Invoke-Git $Tree @('status', '--porcelain', '-uall')).Out -join "`n" }
function Test-CopyUnstaged($Pair) { (Invoke-Git $Pair.Copy @('diff', '--cached', '--quiet')).Code -eq 0 }
try {
    New-Item -ItemType Directory -Path $work -Force | Out-Null

    # A. a clean home-coming: an edit, a new file with a non-ASCII name and content, a deletion, a changed picture, documents
    $p = Initialize-Pair 'a'
    $newText = 'yeni ' + [char]0xE7 + [char]0x11F + [char]0xFC + "`n"
    $pdfNew = [byte[]](37, 80, 68, 70, 0, 9, 8, 7, 110, 101, 119); $pdfEdit = [byte[]](37, 80, 68, 70, 0, 1, 2, 3, 103, 50, 33)
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"
    Write-Text (Join-Path $p.Copy ('yeni-' + $turkish)) $newText
    Remove-Item -LiteralPath (Join-Path $p.Copy 'old.txt')
    [IO.File]::WriteAllBytes((Join-Path $p.Copy 'img.bin'), [byte[]](0, 1, 2, 99, 111, 112, 121))
    [IO.File]::WriteAllBytes((Join-Path $p.Copy 'manual.pdf'), $pdfNew); [IO.File]::WriteAllBytes((Join-Path $p.Copy 'guide.pdf'), $pdfEdit)
    Write-Text (Join-Path $p.Copy 'build-output.tmp') 'ignored'
    $peek = Invoke-Self (@('-Look') + (Get-CallArgument $p))
    Check 'look names what would travel and changes nothing' ($peek.Code -eq 0 -and $peek.Out -match 'LOOK ONLY' -and $peek.Out -match 'a\.txt' -and $peek.Out -match 'build-output\.tmp' -and (Test-CopyUnstaged $p) -and -not (Get-Status $p.Main) -and -not (Get-ChildItem -LiteralPath $p.Patches))
    $a = Invoke-Self (Get-CallArgument $p)
    $status = Get-Status $p.Main
    Check 'a clean home-coming from a copy inside the main tree: exit 0, everything staged' ($a.Code -eq 0 -and $a.Out -match 'ALL HOME' -and $status -match 'M  a\.txt' -and $status -match 'D  old\.txt' -and $status -match 'M  img\.bin' -and $status -notmatch '(?m)^.[MD?] ')
    Check 'text, a non-ASCII file name and its content arrive undamaged' ((Read-Text (Join-Path $p.Main 'a.txt')) -ceq "line1`nline2`nCOPY3`n" -and (Test-Path -LiteralPath (Join-Path $p.Main ('yeni-' + $turkish))) -and (Read-Text (Join-Path $p.Main ('yeni-' + $turkish))) -ceq $newText)
    Check 'a picture arrives byte for byte, a deletion is carried, a git-ignored file stays behind' ((Read-Byte (Join-Path $p.Main 'img.bin')) -eq '0,1,2,99,111,112,121' -and -not (Test-Path -LiteralPath (Join-Path $p.Main 'old.txt')) -and -not (Test-Path -LiteralPath (Join-Path $p.Main 'build-output.tmp')))
    Check 'documents git would show as text (PDF, Word) arrive byte for byte, new and changed' ((Read-Byte (Join-Path $p.Main 'manual.pdf')) -eq ($pdfNew -join ',') -and (Read-Byte (Join-Path $p.Main 'guide.pdf')) -eq ($pdfEdit -join ','))
    Check 'the patch is kept outside both trees' (@(Get-ChildItem -LiteralPath $p.Patches -Filter '*.patch').Count -eq 1)
    $before = (Get-Status $p.Main) + (Read-Text (Join-Path $p.Main 'a.txt'))
    $again = Invoke-Self (Get-CallArgument $p)
    Check 'a copy comes home once: a second run is refused and changes nothing' ($again.Code -eq 1 -and $again.Out -match 'already came home' -and ((Get-Status $p.Main) + (Read-Text (Join-Path $p.Main 'a.txt'))) -ceq $before)

    # B. the main tree has its own work in the same file, on other lines: open edit, and a new commit
    $p = Initialize-Pair 'b'
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"
    Write-Text (Join-Path $p.Main 'a.txt') "MAIN1`nline2`nline3`n"
    $b = Invoke-Self (Get-CallArgument $p)
    Check 'an open edit of the main tree in the same file is staged first and both edits survive' ($b.Code -eq 0 -and (Read-Text (Join-Path $p.Main 'a.txt')) -ceq "MAIN1`nline2`nCOPY3`n")
    $p = Initialize-Pair 'b2'
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"; Write-Text (Join-Path $p.Copy 'm.txt') "m1`nm2`nCOPYm3`n"
    Write-Text (Join-Path $p.Main 'a.txt') "MAIN1`nline2`nline3`n"; Save-Snapshot $p.Main
    $b2 = Invoke-Self (Get-CallArgument $p)
    Check 'the main tree moved on by a commit since the copy was cut: both sides survive' ($b2.Code -eq 0 -and (Read-Text (Join-Path $p.Main 'a.txt')) -ceq "MAIN1`nline2`nCOPY3`n" -and (Read-Text (Join-Path $p.Main 'm.txt')) -ceq "m1`nm2`nCOPYm3`n")

    # C. conflicts the lead resolves: the same line, the same picture, a file git is told not to merge, a file both created
    $p = Initialize-Pair 'c'
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nCOPY2`nline3`n"; Write-Text (Join-Path $p.Copy 'extra.txt') "extra`n"
    Write-Text (Join-Path $p.Main 'a.txt') "line1`nMAIN2`nline3`n"
    $c = Invoke-Self (Get-CallArgument $p)
    $text = Read-Text (Join-Path $p.Main 'a.txt')
    Check 'the same line changed on both sides: exit 2, both sides between markers, the rest applied' ($c.Code -eq 2 -and $c.Out -match 'CONFLICTS' -and $c.Out -match 'between the conflict markers' -and $text -match '<<<<<<<' -and $text -match 'COPY2' -and $text -match 'MAIN2' -and (Test-Path -LiteralPath (Join-Path $p.Main 'extra.txt')))
    $p = Initialize-Pair 'd'
    [IO.File]::WriteAllBytes((Join-Path $p.Copy 'img.bin'), [byte[]](0, 1, 2, 99, 111, 112, 121)); Write-Text (Join-Path $p.Copy 'deps.lock') "dep COPY`n"
    [IO.File]::WriteAllBytes((Join-Path $p.Main 'img.bin'), [byte[]](0, 1, 2, 109, 97, 105, 110)); Write-Text (Join-Path $p.Main 'deps.lock') "dep MAIN`n"
    $d = Invoke-Self (Get-CallArgument $p)
    $noMarkers = @($d.Out -split "`n" | Where-Object { $_ -match 'NO conflict markers' })
    Check 'a picture and a never-merge text file changed on both sides: exit 2, the main tree''s versions are in place, the report says there are no markers and how to choose' ($d.Code -eq 2 -and $noMarkers.Count -eq 2 -and $d.Out -match 'checkout --theirs' -and (Read-Byte (Join-Path $p.Main 'img.bin')) -eq '0,1,2,109,97,105,110' -and (Read-Text (Join-Path $p.Main 'deps.lock')) -ceq "dep MAIN`n")
    $p = Initialize-Pair 'e'
    Write-Text (Join-Path $p.Copy 'fresh.txt') "from the copy`n"
    Write-Text (Join-Path $p.Main 'fresh.txt') "from the main tree`n"
    $e = Invoke-Self (Get-CallArgument $p)
    $fresh = Read-Text (Join-Path $p.Main 'fresh.txt')
    Check 'a file both sides created: exit 2 with both versions kept, never a silent overwrite' ($e.Code -eq 2 -and $fresh -match 'from the copy' -and $fresh -match 'from the main tree')

    # G. a rename in the copy while the main tree has an open edit under the old name
    $p = Initialize-Pair 'g'
    Remove-Item -LiteralPath (Join-Path $p.Copy 'a.txt'); Write-Text (Join-Path $p.Copy 'b.txt') "line1`nline2`nCOPY3`n"
    Write-Text (Join-Path $p.Main 'a.txt') "MAIN1`nline2`nline3`n"
    $g = Invoke-Self (Get-CallArgument $p)
    Check 'a renamed file meets the main tree''s open edit under the old name: both survive under the new name' ($g.Code -eq 0 -and -not (Test-Path -LiteralPath (Join-Path $p.Main 'a.txt')) -and (Read-Text (Join-Path $p.Main 'b.txt')) -ceq "MAIN1`nline2`nCOPY3`n")

    # H. something goes wrong half way: a file another program holds open
    $p = Initialize-Pair 'h'
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"; Write-Text (Join-Path $p.Copy 'm.txt') "m1`nm2`nCOPYm3`n"; Write-Text (Join-Path $p.Copy 'z-new.txt') "new`n"
    Write-Text (Join-Path $p.Main 'm.txt') "MAINm1`nm2`nm3`n"
    $grip = [IO.File]::Open((Join-Path $p.Main 'a.txt'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
    try { $h = Invoke-Self (Get-CallArgument $p) } finally { $grip.Dispose() }
    Check 'a touched file held open by another program is noticed before anything is changed' ($h.Code -eq 1 -and $h.Out -match 'holds a\.txt open' -and (Test-CopyUnstaged $p) -and (Get-Status $p.Main) -ceq ' M m.txt')
    $env:COPY_HOME_SELFTEST_HOLD = 'm.txt'
    try { $h2 = Invoke-Self (Get-CallArgument $p) } finally { $env:COPY_HOME_SELFTEST_HOLD = $null }
    Check 'a file that gets held at the wrong moment: exit 3, what git had written is put back, the main tree''s own edit is kept' ($h2.Code -eq 3 -and $h2.Out -match 'put back' -and (Read-Text (Join-Path $p.Main 'a.txt')) -ceq "line1`nline2`nline3`n" -and (Read-Text (Join-Path $p.Main 'm.txt')) -ceq "MAINm1`nm2`nm3`n" -and -not (Test-Path -LiteralPath (Join-Path $p.Main 'z-new.txt')) -and (Get-Status $p.Main) -ceq 'M  m.txt')
    $h3 = Invoke-Self (Get-CallArgument $p)
    Check 'once the file is free the same copy comes home, with the main tree''s own edit merged in' ($h3.Code -eq 0 -and (Read-Text (Join-Path $p.Main 'm.txt')) -ceq "MAINm1`nm2`nCOPYm3`n" -and (Test-Path -LiteralPath (Join-Path $p.Main 'z-new.txt')))

    # refusals: nothing is changed
    $p = Initialize-Pair 'f'
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"
    $f = Invoke-Self (Get-CallArgument $p 'NOT-THE-TOKEN')
    Check 'without the build lock''s token it refuses and changes nothing' ($f.Code -eq 1 -and -not (Get-Status $p.Main) -and (Test-CopyUnstaged $p))
    Write-Text (Join-Path $p.Locks 'emulator-5554.lock') "device`nowner=TOKEN123`nmode=held`n"
    $f1 = Invoke-Self (Get-CallArgument -Pair $p -Token 'TOKEN123' -Lock 'emulator-5554')
    Check 'a lock that is not the build lock does not count' ($f1.Code -eq 1 -and (Test-CopyUnstaged $p))
    $swapped = Invoke-Self @('-Copy', $p.Main, '-Main', $p.Copy, '-Patches', $p.Patches, '-LockFolder', $p.Locks, '-LockName', 'demo-build', '-LockToken', 'TOKEN123')
    Check 'swapped -Copy and -Main are refused' ($swapped.Code -eq 1 -and $swapped.Out -match 'swapped' -and -not (Get-Status $p.Main))
    Remove-Item -LiteralPath (Join-Path $p.Main 'a.txt')
    $f3 = Invoke-Self (Get-CallArgument $p)
    Check 'an unstaged deletion in the main tree is never staged by the tool' ($f3.Code -eq 1 -and $f3.Out -match 'never stages a deletion' -and (Get-Status $p.Main) -ceq ' D a.txt' -and (Test-CopyUnstaged $p))
    $null = Invoke-Git $p.Main @('--literal-pathspecs', 'checkout-index', '--force', '-u', '--', 'a.txt')
    Write-Text (Join-Path (Split-Path -Parent $p.Main) 'main tree\.git\MERGE_HEAD') 'x'
    $f4 = Invoke-Self (Get-CallArgument $p)
    Check 'a main tree in the middle of a merge is refused' ($f4.Code -eq 1 -and $f4.Out -match 'middle of a merge')
    Remove-Item -LiteralPath (Join-Path $p.Main '.git\MERGE_HEAD')
    Remove-Item -LiteralPath (Join-Path $p.Locks 'demo-build.lock')
    $f2 = Invoke-Self (Get-CallArgument $p)
    Check 'when the build lock is not held it refuses' ($f2.Code -eq 1 -and -not (Get-Status $p.Main))
    $p = Initialize-Pair 'j'
    Write-Text (Join-Path $p.Copy 'vendor\lib\x.txt') "x`n"; $null = & $git init -q (Join-Path $p.Copy 'vendor\lib') 2>&1
    $j = Invoke-Self (Get-CallArgument $p)
    Check 'a git repository inside the copy is refused instead of arriving as an empty folder' ($j.Code -eq 1 -and $j.Out -match 'repository of its own' -and -not (Get-Status $p.Main))
    $null = Invoke-Git $p.Copy @('add', '-A')
    $j2 = Invoke-Self (Get-CallArgument $p)
    Check 'the same when the writer has already staged it' ($j2.Code -eq 1 -and $j2.Out -match 'repository of its own' -and -not (Get-Status $p.Main))
    $p = Initialize-Pair 'm'
    Remove-Item -LiteralPath (Join-Path $p.Copy 'm.txt'); Write-Text (Join-Path $p.Copy 'm.txt\inner.txt') "inner`n"
    $m = Invoke-Self (Get-CallArgument $p)
    Check 'a file the copy turned into a folder of the same name comes home' ($m.Code -eq 0 -and (Read-Text (Join-Path $p.Main 'm.txt\inner.txt')) -ceq "inner`n")
    $p = Initialize-Pair 'q'
    Write-Text (Join-Path $p.Copy 'old.txt') "old, edited in the copy`n"; Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"
    Remove-Item -LiteralPath (Join-Path $p.Main 'old.txt'); Save-Snapshot $p.Main
    $q = Invoke-Self (Get-CallArgument $p)
    Check 'a file the copy edited and the main tree deleted: exit 3, nothing applied, the file is named with a way out that works' ($q.Code -eq 3 -and $q.Out -match 'BY HAND: old\.txt' -and $q.Out -match 'back to what it was' -and -not (Get-Status $p.Main) -and (Read-Text (Join-Path $p.Main 'a.txt')) -ceq "line1`nline2`nline3`n")
    $null = Invoke-Git $p.Copy @('reset', '-q', 'HEAD', '--', 'old.txt'); Write-Text (Join-Path $p.Copy 'old.txt') "old`n"
    $q2 = Invoke-Self (Get-CallArgument $p)
    Check '... and that way out does work: with the file put back in the copy the rest comes home' ($q2.Code -eq 0 -and (Read-Text (Join-Path $p.Main 'a.txt')) -ceq "line1`nline2`nCOPY3`n" -and -not (Test-Path -LiteralPath (Join-Path $p.Main 'old.txt')))
    $p = Initialize-Pair 'l'
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"; Save-Snapshot $p.Copy
    $l = Invoke-Self (Get-CallArgument $p)
    Check 'a copy that holds its own commit is refused' ($l.Code -eq 1 -and $l.Out -match 'never commits' -and -not (Get-Status $p.Main))
    $p = Initialize-Pair 'n'
    $n = Invoke-Self (Get-CallArgument $p)
    Check 'a copy without changes: nothing to bring, exit 0' ($n.Code -eq 0 -and $n.Out -match 'NOTHING TO BRING' -and -not (Get-ChildItem -LiteralPath $p.Patches))
    Write-Text (Join-Path $p.Copy 'a.txt') "line1`nline2`nCOPY3`n"
    $inside = Join-Path $p.Main 'patches-inside'; New-Item -ItemType Directory -Path $inside | Out-Null
    $k = Invoke-Self @('-Copy', $p.Copy, '-Main', $p.Main, '-Patches', $inside, '-LockFolder', $p.Locks, '-LockName', 'demo-build', '-LockToken', 'TOKEN123')
    Check 'a patch folder inside a tree is refused' ($k.Code -eq 1 -and (Test-CopyUnstaged $p))
    $other = Join-Path $work 'other repo'; New-Item -ItemType Directory -Path $other | Out-Null; $null = & $git init -q $other 2>&1
    Write-Text (Join-Path $other 'x.txt') "x`n"; Save-Snapshot $other
    $o = Invoke-Self @('-Copy', $other, '-Main', $p.Main, '-Patches', $p.Patches, '-LockFolder', $p.Locks, '-LockName', 'demo-build', '-LockToken', 'TOKEN123')
    Check 'a folder of another repository is refused' ($o.Code -eq 1)
    $same = Invoke-Self @('-Copy', $p.Main, '-Main', $p.Main, '-Look')
    Check 'the same folder twice is refused' ($same.Code -eq 1)
} finally {
    $env:COPY_HOME_SELFTEST_HOLD = $null
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
if ($script:fails) { "SELF-TEST FAILED: $($script:fails) check(s)"; exit 1 }
'SELF-TEST PASSED'
exit 0
