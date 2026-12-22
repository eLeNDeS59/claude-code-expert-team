# Tests for delete-guard.ps1. Nothing is ever deleted here: each case only asks the guard whether it would let a
# command through. The folders are made up in the temp folder; the guard is told (-TestHome, -TestTemp) that the
# made-up "home" and "tmp" are the user folder and the temp folder.
#   pwsh -NoProfile -File ~/.claude/hooks/delete-guard.tests.ps1
param([string]$Guard = (Join-Path $PSScriptRoot 'delete-guard.ps1'))
$pwsh = (Get-Process -Id $PID).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ('delete-guard-test-' + [guid]::NewGuid().ToString('N'))
$fakeHome = Join-Path $work 'home'; $fakeTemp = Join-Path $work 'tmp'
function Add-File([string]$Path) { New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null; Set-Content -LiteralPath $Path -Value 'x' }
function ConvertTo-BashPath([string]$Path) { '/' + $Path.Substring(0, 1).ToLowerInvariant() + ($Path.Substring(2) -replace '\\', '/') }
$fails = 0; $ran = 0
try {
    $out = Join-Path $fakeHome 'Documents\Lab\run1\out'
    $app = Join-Path $out 'App'
    $sub = Join-Path $app 'app'
    $plain = Join-Path $fakeHome 'Documents\plain'
    $loose = Join-Path $work 'other\loose'
    $odd = Join-Path $fakeHome ('Documents\' + [char]0x15F + [char]0x11F + ' project')
    $inner = Join-Path $fakeHome 'Documents\nested\inner\Proj'
    $deep = Join-Path $fakeHome 'Documents\deep\a\b\c\d\e\Deep'
    Add-File (Join-Path $app '.git\config'); Add-File (Join-Path $app 'app\src\Main.kt'); Add-File (Join-Path $app 'build\tmp\x.bin'); Add-File (Join-Path $app 'notes.txt')
    Add-File (Join-Path $app 'libs\vendored\.git'); Add-File (Join-Path $app '.claude\worktrees\w1\.git'); Add-File (Join-Path $app '.claude\worktrees\w1\a.kt')
    Add-File (Join-Path $app 'node_modules\x\.git\config'); Add-File (Join-Path $out 'My App\.git\config'); Add-File (Join-Path $out 'App (2)\.git\config')
    Add-File (Join-Path $app 'build (old)\x.bin'); Add-File (Join-Path $app 'notes (2).txt'); Add-File (Join-Path $app 'ref\.git\config'); Add-File (Join-Path $app 'app\build\outputs\x.apk')
    $copyDir = Join-Path $app '.claude\worktrees\w1'
    Add-File (Join-Path $plain 'notes\a.txt'); Add-File (Join-Path $loose 'a.txt'); Add-File (Join-Path $odd '.git\config')
    Add-File (Join-Path $fakeHome 'Documents\nested\.git\config'); Add-File (Join-Path $inner '.git\config'); Add-File (Join-Path $deep '.git\config')
    Add-File (Join-Path $fakeHome 'Documents\Claude-Backup\project-copies\App-1\x.bundle')
    Add-File (Join-Path $fakeHome '.claude\agents\a.md'); Add-File (Join-Path $fakeHome '.claude\backups\old\x.txt'); Add-File (Join-Path $fakeHome '.claude\skills\cloned\.git\config')
    Add-File (Join-Path $fakeTemp 'scratch\repo\.git\config')
    Set-Content -LiteralPath (Join-Path $fakeHome '.claude\known-projects.txt') -Value $deep
    $nogit = Join-Path $fakeHome 'Documents\nogit'; $withRules = Join-Path $fakeHome 'Documents\withrules'      # projects without git: build files only, and Claude's own rules file only
    Add-File (Join-Path $nogit 'build.gradle.kts'); Add-File (Join-Path $nogit 'app\src\a.kt'); Add-File (Join-Path $withRules 'CLAUDE.md'); Add-File (Join-Path $withRules 'src\a.txt')
    $safe = Join-Path $work ('disk2\Safe ' + [char]0x130 + [char]0xE7 + ' box')                                 # a folder the owner keeps safe, on "another disk"
    Add-File (Join-Path $safe 'Claude-Backup\x.zip'); Add-File (Join-Path $safe 'project-copies\App\history\base-1.bundle'); Add-File (Join-Path $safe 'project-copies\App\open-work\2031-01-01\state.txt')
    Add-File (Join-Path $safe 'Claude-Backup\key-note.txt')                                                        # one file the owner keeps safe: without it the packages cannot be opened
    [IO.File]::WriteAllText((Join-Path $fakeHome '.claude\protected-folders.txt'), "# folders the owner keeps safe`n$safe`n$safe\Claude-Backup\key-note.txt`n")
    $wide = Join-Path $work 'other\wide'; foreach ($n in 1..3100) { [void][IO.Directory]::CreateDirectory((Join-Path $wide "d$n")) }      # too many folders to look through in time
    $env:DG_TEST_TARGET = $app                                                                                   # a variable the session's environment sets
    $appLong = '//?/' + ($app -replace '\\', '/')
    $appBash = ConvertTo-BashPath $app
    $nl = "`n"
    $cases = @(
        # --- Bash, the session works in the project "App" (its root) -------------------------------------------------
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf build' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf build/tmp && echo ok' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf build/*' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf build/*/' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ./*' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf *' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf */'; Why = 'every folder in the project' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ./*/' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ~/*/' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ./**' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf **/*' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf {*,.*}' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf .git' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cd .. && rm -rf App' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cd .. && rm -rf {App,"My App"}'; Why = 'a brace list' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ../App' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ../My\ App'; Why = 'an escaped space' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ../../..'; Why = 'a folder above the project the session works in' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'sudo rm -rf ..' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf "$HOME/Documents"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ${HOME}/Documents' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ${PWD}' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf "$(pwd)"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf $(pwd)' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'D="$(pwd)"; rm -rf "$D"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ~/Documents/Lab' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf ~' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "rm -rf $appBash"; Why = 'a Git Bash spelling of the project folder' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "rm -rf `"$app`""; Why = 'a Windows spelling inside quotes' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf build .'; Why = 'the second target' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf /' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf /*' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf .>/dev/null' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = '! rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'timeout 60 rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf libs/vendored'; Why = 'a submodule is a part of the project' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf .claude/worktrees/w1'; Why = 'an agent copy inside the project' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf node_modules/x/.git' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . -delete' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . -type f -delete'; Why = 'every file is still everything' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . -exec rm -rf {} +' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +'; Why = 'everything but the history' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "find . -name '*' -delete" }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = "find . -name '*.tmp' -delete" }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find build -delete' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . | xargs rm -rf' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "find . |$nl  xargs rm -rf"; Why = 'the pipeline goes on in the next line' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . -type f | sort | xargs rm -f' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'echo . | xargs rm -rf' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find build -type f | sort | xargs rm -f' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = "find . -name '*.log' | xargs rm -f" }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find . -type f | xargs grep -l "del"'; Why = 'a search for a word, not a delete' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find . -type f | xargs grep -n rm' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find . -type f -exec grep -l rm {} +' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find . -type f -exec grep -H "del" {} \;' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'ls | xargs -n1 echo rm' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'command -v rm' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm --help' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'for d in *; do rm -rf "$d"; done' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'for d in build/*; do rm -rf "$d"; done' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "$BUILD_DIR"'; Why = 'a variable the guard cannot know: empty, it deletes nothing' }
        @{ T = 'Bash'; D = $sub; W = 'allow'; C = 'rm -rf "$BUILD_DIR"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf "$OUT"/*'; Why = 'with an empty variable this is /*' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "${OUT:?}"/*'; Why = 'the shell itself stops when the variable is empty' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -f "$APK"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "app/build/outputs/$VARIANT"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = '[ -n "$OUT" ] && rm -rf "$OUT"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "$(git rev-parse --show-toplevel)/build"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "$ANDROID_HOME/build-cache"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -f "$1"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'for m in app core; do rm -rf "$m/build"; done'; Why = 'the loop goes through two named folders' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'while read f; do rm -f "$f"; done < list.txt' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'git ls-files -o --exclude-standard | xargs rm -f'; Why = 'single files, not folders' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'grep -rl "TODO" src | xargs rm -f' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'cat list.txt | xargs rm -f' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find . -name "*.log" | while read f; do rm "$f"; done' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'base=~/Documents/Lab/run1/out; rm -rf "$base/App"'; Why = 'a variable the command sets, with ~ in it' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'tmp=$PWD; rm -rf "$tmp"'; Why = 'a name the environment also knows' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'temp=~/Documents; rm -rf "$temp"' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'd=~/Documents/Lab; rm -rf "$d"' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'd=$HOME/Documents; rm -rf "$d"' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'd="$HOME/Documents/Lab"; rm -rf $d' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf "../Lab/run1/out/App (2)"'; Why = 'a bracket in a folder name' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ~/Documents/Lab/run1/out/App\ \(2\)' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "build (old)"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm "notes (2).txt"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf ref'; Why = 'a downloaded reference inside the project is the lead''s decision' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "bash <<'EOF'${nl}rm -rf .${nl}EOF"; Why = 'a here-document that a shell runs' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "sh <<EOF${nl}cd ..${nl}rm -rf App${nl}EOF" }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "pwsh -NoProfile -Command - <<'EOF'${nl}Remove-Item . -Recurse -Force${nl}EOF" }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'ls -A | sed "s|^|./|" | xargs rm -rf'; Why = 'sed passes every item on' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . -mindepth 1 -maxdepth 1 | head -n 1000 | xargs rm -rf' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "ls | awk '{print `$1}' | xargs rm -rf" }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find . -maxdepth 1 | xargs -I {} rm -rf {}' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf *>/dev/null' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'echo $(rm -rf .)'; Why = 'a command inside $( ) runs too' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'x=$(cd .. && rm -rf App)' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'nice -n 10 rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'timeout -s KILL 60 rm -rf .' }
        @{ T = 'Bash'; D = $copyDir; W = 'deny'; C = 'rm -rf .'; Why = 'the copy a session itself works in is its project' }
        @{ T = 'Bash'; D = $copyDir; W = 'deny'; C = 'rm -rf *' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cat list.txt | xargs rm -rf' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'd=..; rm -rf "$d/App"'; Why = 'a variable set in the same command' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'name=App; rm -rf ../$name' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'proj=App; base=..; rm -rf "$base/$proj"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'd=.; cd build; rm -rf $d'; Why = 'the variable is text: it means the folder the command stands in when it is used' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = '(cd build && ls); rm -rf *'; Why = 'the folder change ends with the bracket' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'pushd build; ls; popd; rm -rf *' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cd build && ls && cd - && rm -rf *' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cd && rm -rf Documents' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'cd build && rm -rf *' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'pushd build; rm -rf *; popd' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'mkdir -p gen/out && cd gen/out && rm -rf *'; Why = 'a folder the command itself makes' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'mkdir -p out2 && cd out2 && rm -rf ./*' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'git clone --depth 1 https://x.invalid/t tmpl && cd tmpl && rm -rf .git' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cd "$WORK" && rm -rf *'; Why = 'after a cd the guard cannot follow, * may mean the project' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'cd "$WORK" && rm -rf build'; Why = 'a plain name stays a plain name' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'echo "rm -rf ."' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'git rm -r --cached build' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'grep -r "rm -rf ." .' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'ls # rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'echo "he said \"done"; rm -rf .'; Why = 'an escaped quote does not hide the rest' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "cat > n.txt <<'EOF'${nl}don't forget${nl}EOF${nl}rm -rf ../App"; Why = 'a here-document does not hide the rest' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = "cat > clean.sh <<'EOF'${nl}rm -rf ./*${nl}EOF"; Why = 'a line inside a here-document is text' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'bash -c "rm -rf ."' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'sh -ec "rm -rf ."' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'eval "rm -rf ."' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'powershell -Command "Remove-Item -Recurse -Force ."' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'powershell -ExecutionPolicy Bypass -c "Remove-Item -Recurse -Force ."' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'powershell "Remove-Item -Recurse -Force ."' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cmd /c rd /s /q .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'cmd //c "rd /s /q ."' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'if [ -d build ]; then rm -rf .; fi' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "rm -rf \$nl  ." ; Why = 'a command that goes on in the next line' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = "rm -rf \$nl  build" }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf /tmp/scratch/repo'; Why = 'the temp folder is free' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -f notes.txt'; Why = 'a single file' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf nonexistent' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'npm run confirm -- --rm x'; Why = 'no delete command' }
        # --- PowerShell, the same project --------------------------------------------------------------------------------
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item -Recurse -Force .\build' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item -Recurse -Force .' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item -Path:. -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$null = Remove-Item . -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item . -Recurse -Force -WhatIf'; Why = 'a dry run deletes nothing' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "Remove-Item -LiteralPath '$app' -Recurse -Force" }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "Remove-Item '\\?\$app' -Recurse -Force" }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'rm -r -fo ..\App' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'ri . -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item .\* -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item .\* -Recurse -Force -Exclude .git'; Why = 'everything but the history' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item .\* -Include * -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item .\* -Include *.tmp -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Set-Location ..; Remove-Item App -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "Set-Location $out\${nl}Remove-Item App -Recurse -Force"; Why = 'a path that ends in a backslash does not join the next line' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Push-Location ..; Remove-Item App -Recurse -Force; Pop-Location' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'pushd build; popd; Remove-Item * -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'New-Item -ItemType Directory gen -Force | Out-Null; Set-Location gen; Remove-Item * -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item -Recurse "$env:USERPROFILE\Documents"' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item -Recurse $env:TEMP\scratch' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "[IO.Directory]::Delete('$app', `$true)" }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '[IO.Directory]::Delete($PWD, $true)' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item (Get-Location) -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item (Resolve-Path .) -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item "$(Get-Location)" -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item $PWD.Path -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'if (Test-Path build) { Remove-Item -Recurse -Force . }' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'if ($true) {rd . -Recurse}' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item notes.txt' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Get-ChildItem . -Recurse | Remove-Item -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "Get-ChildItem . -Recurse |$nl    Remove-Item -Recurse -Force"; Why = 'the pipeline goes on in the next line' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Get-ChildItem . -Recurse | Sort-Object FullName -Descending | Remove-Item -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Get-ChildItem -Recurse -File | Remove-Item -Force'; Why = 'every file is still everything' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Get-ChildItem -Force -Exclude .git | Remove-Item -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Get-ChildItem . -Force | ForEach-Object { Remove-Item $_.FullName -Recurse -Force }' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'gci | % { ri $_ -r -fo }' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'foreach ($i in Get-ChildItem .) { Remove-Item $i -Recurse -Force }' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Get-ChildItem build -Recurse | ForEach-Object { Remove-Item $_.FullName -Recurse -Force }' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Get-ChildItem . -Recurse -Filter *.tmp | Remove-Item -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Get-ChildItem . -Recurse | Where-Object { $_.Extension -eq ".tmp" } | Remove-Item -Force'; Why = 'a filter stage picks only some' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "`$d = '$app'; Remove-Item `$d -Recurse -Force" }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item $unknown -Recurse -Force'; Why = 'a variable the guard cannot know: empty, it deletes nothing' }
        @{ T = 'PowerShell'; D = $sub; W = 'allow'; C = 'Remove-Item $unknown -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item $apk' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item "app\build\$variant" -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item $PSScriptRoot\build -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = "foreach (`$m in 'app','core') { Remove-Item `"`$m\build`" -Recurse -Force }" }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = "'app','core' | ForEach-Object { Remove-Item `"`$_\build`" -Recurse -Force }" }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Get-ChildItem -Directory | ForEach-Object { Remove-Item "$_\build" -Recurse -Force -ErrorAction SilentlyContinue }'; Why = 'a folder inside each item, not the item' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = "Get-ChildItem -Recurse -Directory | Where-Object Name -eq 'build' | ForEach-Object { Remove-Item `$_.FullName -Recurse -Force }"; Why = 'the filter stage picks only some' }
        @{ T = 'PowerShell'; D = $plain; W = 'deny'; C = '$d = "$env:USERPROFILE\Documents"; Remove-Item $d -Recurse -Force' }
        @{ T = 'PowerShell'; D = $plain; W = 'deny'; C = '$d = "$HOME\Documents\Lab"; Remove-Item $d -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$temp = "."; Remove-Item $temp -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$d = Get-Location; Remove-Item $d -Recurse -Force'; Why = 'a variable set from a command that answers the folder' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$here = pwd; rm -r -fo $here' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item (Get-ChildItem -Force) -Recurse -Force'; Why = 'the bracket lists everything' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item (Get-ChildItem . -Force).FullName -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item (Resolve-Path ..) -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item -Path (Split-Path $PWD -Parent) -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "Remove-Item (Join-Path `$PWD '..\App') -Recurse -Force" }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = "Remove-Item (Join-Path `$PWD 'build') -Recurse -Force" }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item (Get-ChildItem build) -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Get-ChildItem . | Select-Object -ExpandProperty FullName | Remove-Item -Recurse -Force'; Why = 'Select-Object passes every item on' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Get-ChildItem | select -First 500 | Remove-Item -Recurse -Force' }
        @{ T = 'PowerShell'; D = $plain; W = 'deny'; C = "Remove-Item '..\Lab\run1\out\App (2)' -Recurse -Force" }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = "Remove-Item 'build (old)' -Recurse" }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "cmd /c `"cd /d $out && rd /s /q App`"" }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item build, . -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = "Write-Output 'Remove-Item -Recurse .'" }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = "Remove-Item -Recurse -Force ```n    ." ; Why = 'a command that goes on in the next line' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'cmd /c "rd /s /q ."' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item -Recurse -Force C:\' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'rd /s /q C:\Users' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item \\192.0.2.1\share\x -Recurse'; Why = 'a network path is never asked, so it cannot hold the call' }
        # --- a project inside another project's folder, worked in by the session -------------------------------------
        @{ T = 'Bash'; D = $inner; W = 'deny'; C = 'rm -rf .' }
        @{ T = 'Bash'; D = $inner; W = 'deny'; C = 'rm -rf ../Proj' }
        @{ T = 'Bash'; D = $inner; W = 'deny'; C = 'cd .. && rm -rf Proj' }
        # --- a session that works outside any project ---------------------------------------------------------------------
        @{ T = 'Bash'; D = $plain; W = 'allow'; C = 'rm -rf notes'; Why = 'a folder that holds no project' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ../Lab'; Why = 'a project a few levels below' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ../deep'; Why = 'a project far below that a session was seen to work in' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ~/.claude' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ~/.claude/agents' }
        @{ T = 'Bash'; D = $plain; W = 'allow'; C = 'rm -rf ~/.claude/backups/old' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ~/.claude/skills/cloned'; Why = 'a downloaded skill is a project of its own' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = ('rm -rf "$HOME/Documents/' + [char]0x15F + [char]0x11F + ' project"'); Why = 'spaces and non-ASCII letters' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = ('rm -rf ~/Documents/' + [char]0x15F + [char]0x11F + '\ project') }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ~/Documents/Claude-Backup' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ~/Documents/Claude-Backup/project-copies/App-1' }
        @{ T = 'Bash'; D = $loose; W = 'allow'; C = 'rm -rf .' }
        @{ T = 'Bash'; D = $loose; W = 'allow'; C = 'rm -rf "$SOMETHING"'; Why = 'an unknown target where nothing protected stands' }
        @{ T = 'Bash'; D = $loose; W = 'deny'; C = 'rm -rf ../..'; Why = 'a folder that holds the user folder' }
        # --- less direct ways to name the same folders (from the reviewer's own tables) ----------------------
        @{ T = 'Bash'; D = $app; W = 'deny'; C = "if (( 1 << 2 )); then :; fi${nl}rm -rf ."; Why = '"<<" inside arithmetic starts no here-document' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf "${PWD%/*}"'; Why = 'the folder above, spelled as a bash expansion' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf "$(dirname "$PWD")"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf "${TARGET:-.}"'; Why = 'the default counts when the variable is not known' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "${BUILD_DIR:-build}"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf $(git rev-parse --show-toplevel)' }
        @{ T = 'Bash'; D = $sub; W = 'deny'; C = 'rm -rf "$(git rev-parse --show-toplevel)"' }
        @{ T = 'Bash'; D = $sub; W = 'allow'; C = 'rm -rf "$(git rev-parse --show-toplevel)/build"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'for d in $(ls -A); do rm -rf "$d"; done'; Why = 'everything a listing hands on' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'for d in $(ls build); do rm -rf "build/$d"; done' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'sudo -n rm -rf .'; Why = '"sudo -n" takes no value' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'sudo -u someone rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'wsl rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'busybox rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'npx shx rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'npx rimraf .' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'npx rimraf build' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rimraf node_modules' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'git rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'git rm -r --cached .'; Why = 'only the index: no file leaves the folder' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'git rm -rf app/build' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'git -C .. rm -rf App' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'git status && git log --format=%s -1'; Why = 'git without rm' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = "rm -rf `"$appLong`""; Why = 'the long-path prefix with forward slashes' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'rm -rf C:'; Why = 'a drive letter alone is taken as the whole drive' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'find .. -maxdepth 1 -name App -exec rm -rf {} +'; Why = 'find that picks the project folder by its name' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'find . -name build -exec rm -rf {} +' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'python -c "import shutil; shutil.rmtree(''.'')"' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'python -c "import shutil; shutil.rmtree(''build'')"' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'node -e "require(''fs'').rmSync(''.'', {recursive: true, force: true})"' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf "$DG_TEST_TARGET"'; Why = 'a variable the session''s environment sets' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'rm -rf "$DG_UNSET_NAME/build"' }
        @{ T = 'PowerShell'; D = $plain; W = 'deny'; C = 'Remove-Item $env:DG_TEST_TARGET -Recurse -Force' }
        @{ T = 'PowerShell'; D = $plain; W = 'allow'; C = 'Remove-Item $DG_TEST_TARGET -Recurse -Force'; Why = 'a PowerShell variable of that name is not the environment''s' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '(Get-Item .).Delete($true)' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = '(Get-Item build).Delete($true)' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '[IO.DirectoryInfo]::new(''.'').Delete($true)' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$d = Get-Item .; $d.Delete($true)' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$d = Resolve-Path .; Remove-Item $d -Recurse -Force' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$d = Resolve-Path .; Set-Location build; Remove-Item $d -Recurse -Force'; Why = 'the variable keeps the folder it was set from' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = '$items = Get-ChildItem .; Remove-Item $items -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = '$b = Join-Path . build; Remove-Item $b -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item -Path @(''build'', ''.'') -Recurse'; Why = 'a list of targets' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Remove-Item -Path @(''build'', ''app\build'') -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item ([Environment]::GetFolderPath(''MyDocuments'')) -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Remove-Item ("$HOME\Documents") -Recurse' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'Start-Process cmd -ArgumentList ''/c'',''rd /s /q .'''; Why = 'a delete started through another program' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Start-Process cmd -ArgumentList ''/c'',''rd /s /q build''' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'Start-Process notepad notes.txt' }
        # --- names that come from a file or another program, deleted with their folders ------------------------------------
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'while read d; do rm -rf "$d"; done < list.txt'; Why = 'whatever the file says, where a mistake would empty the project' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'while IFS= read -r line; do rm -rf "$line"; done < list.txt' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'while read -r d; do rm -rf "build/$d"; done < list.txt'; Why = 'the written part keeps it inside build' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'while read f; do rm -f "$f"; done < list.txt'; Why = 'single files' }
        @{ T = 'Bash'; D = $loose; W = 'allow'; C = 'while read d; do rm -rf "$d"; done < list.txt'; Why = 'nothing protected where the command stands' }
        @{ T = 'Bash'; D = $app; W = 'deny'; C = 'for f in $(cat list.txt); do rm -rf "$f"; done' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'for f in $(cat list.txt); do rm -f "$f"; done' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = 'for m in $(cat modules.txt); do rm -rf "$m/build"; done' }
        @{ T = 'PowerShell'; D = $app; W = 'deny'; C = 'foreach ($d in Get-Content list.txt) { Remove-Item $d -Recurse -Force }' }
        @{ T = 'PowerShell'; D = $app; W = 'allow'; C = 'foreach ($d in Get-Content list.txt) { Remove-Item "build\$d" -Recurse -Force }' }
        # --- projects without git, folders the owner keeps safe, folders too large to look through ---------------------
        @{ T = 'Bash'; D = $nogit; W = 'deny'; C = 'rm -rf .'; Why = 'the folder a session works in holds build files: it is its project' }
        @{ T = 'Bash'; D = $nogit; W = 'allow'; C = 'rm -rf app/src' }
        @{ T = 'Bash'; D = (Join-Path $nogit 'app'); W = 'deny'; C = 'rm -rf ..' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = 'rm -rf ../withrules'; Why = 'a folder with Claude''s rules file is a project also without git' }
        @{ T = 'Bash'; D = $plain; W = 'allow'; C = 'rm -rf ../withrules/src' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = "rm -rf `"$safe`"" }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = "rm -rf `"$(Split-Path -Parent $safe)`""; Why = 'the folder that holds it' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = "rm -rf `"$safe\Claude-Backup`"" }
        @{ T = 'PowerShell'; D = $plain; W = 'deny'; C = "Remove-Item -LiteralPath '$safe\project-copies\App' -Recurse -Force" }
        @{ T = 'Bash'; D = $plain; W = 'allow'; C = "rm -rf `"$safe\project-copies\App\open-work\2031-01-01`""; Why = 'deeper than two levels: a single old copy' }
        @{ T = 'Bash'; D = $plain; W = 'allow'; C = "rm -f `"$safe\Claude-Backup\x.zip`""; Why = 'a single file' }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = "rm -f `"$safe\Claude-Backup\key-note.txt`""; Why = 'a single file the owner keeps safe' }
        @{ T = 'PowerShell'; D = $plain; W = 'deny'; C = "Remove-Item -LiteralPath '$safe\Claude-Backup\key-note.txt' -Force" }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = "rm -f `"$safe\Claude-Backup`"/*.txt"; Why = 'a pattern that takes that file with it' }
        @{ T = 'Bash'; D = $plain; W = 'allow'; C = "rm -f `"$safe\Claude-Backup`"/*.zip" }
        @{ T = 'Bash'; D = $plain; W = 'deny'; C = "cd `"$safe\Claude-Backup`" && rm -f key-note.txt" }
        @{ T = 'PowerShell'; D = $plain; W = 'deny'; C = "del '$safe\Claude-Backup\*.txt'" }
        @{ T = 'Bash'; D = $loose; W = 'deny'; C = 'rm -rf ../wide'; Why = 'too large to look through for projects in time' }
        # --- calls that are not this guard's -------------------------------------------------------------------------------
        @{ T = 'Agent'; D = $app; W = 'allow'; C = 'rm -rf .' }
        @{ T = 'Bash'; D = $app; W = 'allow'; C = '' }
    )
    foreach ($case in $cases) {
        $ran++
        $json = [ordered]@{ session_id = 't'; hook_event_name = 'PreToolUse'; tool_name = $case.T; cwd = $case.D; tool_input = [ordered]@{ command = $case.C } } | ConvertTo-Json -Compress
        $watch = [Diagnostics.Stopwatch]::StartNew()
        $answer = ($json | & $pwsh -NoProfile -NonInteractive -File $Guard -TestHome $fakeHome -TestTemp $fakeTemp 2>&1 | Out-String).Trim()
        $code = $LASTEXITCODE
        if ($watch.Elapsed.TotalSeconds -gt 5) {      # a busy machine can stall one start: only a call that is slow twice counts as slow
            $watch.Restart()
            $answer = ($json | & $pwsh -NoProfile -NonInteractive -File $Guard -TestHome $fakeHome -TestTemp $fakeTemp 2>&1 | Out-String).Trim()
            $code = $LASTEXITCODE
        }
        $decision = try { ($answer | ConvertFrom-Json).hookSpecificOutput.permissionDecision } catch { '' }
        $got = if ($decision -eq 'deny') { 'deny' } elseif (-not $answer) { 'allow' } else { "unexpected output: $answer" }
        if ($got -ne $case.W -or $code -ne 0 -or $watch.Elapsed.TotalSeconds -gt 5) {
            $fails++
            "FAIL  [$($case.T)] $($case.C -replace "`n", ' <newline> ')  -> $got (wanted $($case.W)), exit $code, $([math]::Round($watch.Elapsed.TotalSeconds, 1)) s$(if ($case.Why) { "   ($($case.Why))" })"
        }
    }
    # input the guard cannot read: no decision, no error
    $ran++
    $bad = ('this is not json' | & $pwsh -NoProfile -NonInteractive -File $Guard -TestHome $fakeHome -TestTemp $fakeTemp 2>&1 | Out-String).Trim()
    if ($bad -or $LASTEXITCODE -ne 0) { $fails++; "FAIL  input that is not JSON must get no decision (got: $bad)" }
    # the two refusals say what a caller needs: the folder, the reason, and what is still allowed
    $ran++
    $json = [ordered]@{ tool_name = 'Bash'; cwd = $app; tool_input = [ordered]@{ command = 'rm -rf .' } } | ConvertTo-Json -Compress
    $reason = try { (($json | & $pwsh -NoProfile -NonInteractive -File $Guard -TestHome $fakeHome -TestTemp $fakeTemp 2>&1 | Out-String) | ConvertFrom-Json).hookSpecificOutput.permissionDecisionReason } catch { '' }
    if ("$reason" -notmatch [regex]::Escape($app) -or "$reason" -notmatch "project 'App'" -or "$reason" -notmatch 'build output') { $fails++; "FAIL  the refusal must name the folder, say why, and say what is still allowed (got: $reason)" }
    $ran++
    $json = [ordered]@{ tool_name = 'Bash'; cwd = $app; tool_input = [ordered]@{ command = 'cat list.txt | xargs rm -rf' } } | ConvertTo-Json -Compress
    $reason = try { (($json | & $pwsh -NoProfile -NonInteractive -File $Guard -TestHome $fakeHome -TestTemp $fakeTemp 2>&1 | Out-String) | ConvertFrom-Json).hookSpecificOutput.permissionDecisionReason } catch { '' }
    if ("$reason" -notmatch 'cannot follow' -or "$reason" -notmatch 'literally') { $fails++; "FAIL  the refusal of items the guard cannot follow must say so and ask for a literal folder (got: $reason)" }
    # the project a session works in is remembered for later
    $ran++
    $known = @(Get-Content -LiteralPath (Join-Path $fakeHome '.claude\known-projects.txt'))
    if ($known -notcontains $app -or @($known | Where-Object { $_ -eq $app }).Count -ne 1) { $fails++; "FAIL  the session's project must be noted once in the list of known projects (got: $($known -join ' | '))" }
} finally {
    Remove-Item Env:DG_TEST_TARGET -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fails) { "$fails of $ran project guard cases FAILED"; exit 1 }
"$ran of $ran project guard cases passed"
exit 0
