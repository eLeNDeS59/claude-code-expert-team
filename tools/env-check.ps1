<#
.SYNOPSIS
  Scans the owner's development machine: for each kind of project, are the needed tools installed, which version,
  and how to install a missing one from its official source. It installs and changes nothing; it only reads and
  prints a table.

.PARAMETER ProfileName
  common | mobile | web | game | video | data | all   (several with commas: -Profile mobile,web)
  On the command line it is written as -Profile.

.PARAMETER Project
  Optional project folder. If it holds `.claude/required-files.txt`, every line in it (machine-specific files that
  are not in git: a keystore, local.properties, google-services.json, the names of .env files) is checked for
  existence. The CONTENTS of these files are never read.

.EXAMPLE
  pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile all
  pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile mobile -Project C:\path\to\app
#>
param(
    [Alias('Profile')][string[]]$ProfileName = @('all'),
    [string]$Project = ''
)

$ErrorActionPreference = 'SilentlyContinue'
$rows = New-Object System.Collections.Generic.List[object]

function Add-Row([string]$Group, [string]$Name, [bool]$Ok, [string]$Version, [string]$Install, [string]$Status = '') {
    $state = if ($Status) { $Status } elseif ($Ok) { 'OK' } else { 'MISSING' }
    $rows.Add([pscustomobject]@{ Group = $Group; Tool = $Name; Status = $state; Version = $Version; Install = $(if ($state -eq 'OK') { '' } else { $Install }) })
}

function Get-Cmd([string]$Name) { Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1 }

function Test-Tool([string]$Group, [string]$Name, [string]$Cmd, [string[]]$VersionArgs, [string]$Install) {
    $c = Get-Cmd $Cmd
    $ver = ''
    if ($c) {
        try { $ver = (& $c.Source @VersionArgs 2>&1 | Select-Object -First 1 | Out-String).Trim() } catch { $ver = '?' }
        if ($ver.Length -gt 60) { $ver = $ver.Substring(0, 60) }
    }
    Add-Row -Group $Group -Name $Name -Ok ([bool]$c) -Version $ver -Install $Install
}

function Test-Path-Tool([string]$Group, [string]$Name, [string]$Path, [string]$Install) {
    $ok = Test-Path $Path
    Add-Row -Group $Group -Name $Name -Ok $ok -Version $(if ($ok) { $Path } else { '' }) -Install $Install
}

# -File passes "mobile,web" as one string: split it.
$ProfileName = @($ProfileName | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$all = $ProfileName -contains 'all'
function Want([string]$p) { return $all -or ($ProfileName -contains $p) }

$restore = 'Restore from your backup package (its RESTORE.txt: tools/backup.ps1 -Restore -From <package>) or install again from the repository'

# --- every project ---------------------------------------------------------------------------------------------------
Test-Tool -Group 'common' -Name 'winget' -Cmd 'winget' -VersionArgs @('--version') -Install 'Microsoft Store: App Installer'
Test-Tool -Group 'common' -Name 'Git' -Cmd 'git' -VersionArgs @('--version') -Install 'winget install --id Git.Git -e'
Test-Tool -Group 'common' -Name 'GitHub CLI' -Cmd 'gh' -VersionArgs @('--version') -Install 'winget install --id GitHub.cli -e'
Test-Tool -Group 'common' -Name 'PowerShell 7' -Cmd 'pwsh' -VersionArgs @('--version') -Install 'winget install --id Microsoft.PowerShell -e'
Test-Tool -Group 'common' -Name 'Python' -Cmd 'python' -VersionArgs @('--version') -Install 'winget install --id Python.Python.3.12 -e'
Test-Tool -Group 'common' -Name 'Node.js' -Cmd 'node' -VersionArgs @('--version') -Install 'winget install --id OpenJS.NodeJS.LTS -e'
Test-Tool -Group 'common' -Name 'npm' -Cmd 'npm' -VersionArgs @('--version') -Install '(comes with Node.js)'
Test-Tool -Group 'common' -Name 'Claude Code' -Cmd 'claude' -VersionArgs @('--version') -Install 'npm install -g @anthropic-ai/claude-code (official)'
$agents = (Get-ChildItem "$HOME\.claude\agents\*.md" -ErrorAction SilentlyContinue | Measure-Object).Count
Add-Row -Group 'common' -Name 'Claude agents (~/.claude/agents)' -Ok ($agents -ge 26) -Version "$agents files" -Install $restore
Add-Row -Group 'common' -Name 'Global CLAUDE.md' -Ok (Test-Path "$HOME\.claude\CLAUDE.md") -Version '' -Install $restore

# --- mobile (Android; iOS builds only on a Mac) ----------------------------------------------------------------------
if (Want 'mobile') {
    $sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT } else { "$env:LOCALAPPDATA\Android\Sdk" }
    Test-Tool -Group 'mobile' -Name 'Java JDK (21+)' -Cmd 'java' -VersionArgs @('-version') -Install 'winget install --id EclipseAdoptium.Temurin.21.JDK -e'
    Add-Row -Group 'mobile' -Name 'JAVA_HOME' -Ok ([bool]$env:JAVA_HOME) -Version "$env:JAVA_HOME" -Install 'Choose "Set JAVA_HOME" in the JDK installer'
    Test-Path-Tool -Group 'mobile' -Name 'Android Studio' -Path "$env:ProgramFiles\Android\Android Studio\bin\studio64.exe" -Install 'winget install --id Google.AndroidStudio -e'
    Test-Path-Tool -Group 'mobile' -Name 'Android SDK' -Path $sdk -Install 'Android Studio -> SDK Manager'
    Test-Path-Tool -Group 'mobile' -Name 'platform-tools (adb)' -Path "$sdk\platform-tools\adb.exe" -Install 'android sdk install platform-tools'
    Test-Path-Tool -Group 'mobile' -Name 'cmdline-tools (android, avdmanager)' -Path "$sdk\cmdline-tools\latest\bin\avdmanager.bat" -Install 'dl.google.com/android/repository: commandlinetools-win (verify the SHA-1)'
    Test-Path-Tool -Group 'mobile' -Name 'Emulator' -Path "$sdk\emulator\emulator.exe" -Install 'android sdk install emulator'
    $bt = Get-ChildItem "$sdk\build-tools" -Directory -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
    Add-Row -Group 'mobile' -Name 'build-tools' -Ok ([bool]$bt) -Version "$($bt.Name)" -Install 'android sdk install build-tools/<version>'
    $pf = Get-ChildItem "$sdk\platforms" -Directory -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
    Add-Row -Group 'mobile' -Name 'Android platform' -Ok ([bool]$pf) -Version "$($pf.Name)" -Install 'android sdk install platforms/android-<api>'
    $avds = Get-ChildItem "$HOME\.android\avd\*.ini" -ErrorAction SilentlyContinue | ForEach-Object { $_.BaseName }
    Add-Row -Group 'mobile' -Name 'AVD (emulators)' -Ok ($avds.Count -gt 0) -Version (($avds -join ', ')) -Install 'avdmanager create avd (a google_atd image for tests, a Pixel image for visual checks)'
    # The emulator itself says whether its hardware acceleration (WHPX or AEHD) works; no admin rights needed.
    $accel = if (Test-Path "$sdk\emulator\emulator.exe") { (& "$sdk\emulator\emulator.exe" -accel-check 2>&1 | Out-String) } else { '' }
    $fast = $accel -match 'is installed and usable'
    Add-Row -Group 'mobile' -Name 'Emulator acceleration (WHPX/AEHD)' -Ok $fast -Version $(if ($fast) { ($accel -split "`n" | Where-Object { $_ -match 'usable' } | Select-Object -First 1).Trim() } else { '' }) -Install 'Windows Features -> Windows Hypervisor Platform (the owner turns it on; it is a system setting)'
    Add-Row -Group 'mobile' -Name 'iOS build' -Ok $false -Version 'Windows' -Install 'Only on macOS + Xcode; on Windows only shared KMP code can be written' -Status 'INFO'
}

# --- web -------------------------------------------------------------------------------------------------------------
if (Want 'web') {
    Test-Tool -Group 'web' -Name 'PHP' -Cmd 'php' -VersionArgs @('-v') -Install 'winget install --id PHP.PHP.8.4 -e'
    Test-Tool -Group 'web' -Name 'Composer' -Cmd 'composer' -VersionArgs @('--version') -Install 'getcomposer.org/download (official installer)'
    Test-Tool -Group 'web' -Name 'pnpm' -Cmd 'pnpm' -VersionArgs @('--version') -Install 'npm install -g pnpm'
    Test-Tool -Group 'web' -Name 'Docker' -Cmd 'docker' -VersionArgs @('--version') -Install 'winget install --id Docker.DockerDesktop -e (optional)'
    Test-Tool -Group 'web' -Name 'MySQL/MariaDB client' -Cmd 'mysql' -VersionArgs @('--version') -Install 'winget install --id MariaDB.Server -e (optional)'
    Test-Tool -Group 'web' -Name 'Firebase CLI' -Cmd 'firebase' -VersionArgs @('--version') -Install 'npm install -g firebase-tools'
    $pw = Test-Path "$env:LOCALAPPDATA\ms-playwright"
    Add-Row -Group 'web' -Name 'Playwright browsers' -Ok $pw -Version '' -Install 'npx playwright install'
}

# --- game ------------------------------------------------------------------------------------------------------------
if (Want 'game') {
    $godot = Get-Cmd 'godot'; if (-not $godot) { $godot = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\*Godot*\*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 }
    Add-Row -Group 'game' -Name 'Godot' -Ok ([bool]$godot) -Version "$($godot.Name)" -Install 'winget install --id GodotEngine.GodotEngine -e'
    Test-Path-Tool -Group 'game' -Name 'Unity Hub' -Path "$env:ProgramFiles\Unity Hub\Unity Hub.exe" -Install 'winget install --id Unity.UnityHub -e (the owner accepts the licence)'
    Test-Tool -Group 'game' -Name '.NET SDK' -Cmd 'dotnet' -VersionArgs @('--version') -Install 'winget install --id Microsoft.DotNet.SDK.8 -e'
    Test-Tool -Group 'game' -Name 'Blender (optional)' -Cmd 'blender' -VersionArgs @('--version') -Install 'winget install --id BlenderFoundation.Blender -e'
}

# --- video -----------------------------------------------------------------------------------------------------------
if (Want 'video') {
    Test-Tool -Group 'video' -Name 'FFmpeg' -Cmd 'ffmpeg' -VersionArgs @('-version') -Install 'winget install --id Gyan.FFmpeg -e'
    Test-Tool -Group 'video' -Name 'yt-dlp (your own content only)' -Cmd 'yt-dlp' -VersionArgs @('--version') -Install 'winget install --id yt-dlp.yt-dlp -e (optional)'
    Test-Tool -Group 'video' -Name 'Node for HyperFrames/Remotion' -Cmd 'node' -VersionArgs @('--version') -Install 'winget install --id OpenJS.NodeJS.LTS -e'
}

# --- data ------------------------------------------------------------------------------------------------------------
if (Want 'data') {
    Test-Tool -Group 'data' -Name 'SQLite' -Cmd 'sqlite3' -VersionArgs @('--version') -Install 'winget install --id SQLite.SQLite -e'
    $pyMods = @('pandas', 'openpyxl', 'PIL')
    foreach ($m in $pyMods) {
        $okMod = $false
        if (Get-Cmd 'python') { & python -I -c "import $m" 2>$null; $okMod = ($LASTEXITCODE -eq 0) }
        Add-Row -Group 'data' -Name "Python: $m" -Ok $okMod -Version '' -Install "python -m pip install $(if ($m -eq 'PIL') { 'pillow' } else { $m })"
    }
}

# --- files that belong to one project --------------------------------------------------------------------------------
if ($Project) {
    $list = Join-Path $Project '.claude\required-files.txt'
    if (Test-Path $list) {
        Get-Content $list | Where-Object { $_ -and -not $_.StartsWith('#') } | ForEach-Object {
            $p = $_.Trim(); $full = if ([IO.Path]::IsPathRooted($p)) { $p } else { Join-Path $Project $p }
            Add-Row -Group 'project' -Name $p -Ok (Test-Path $full) -Version '' -Install 'Put it back from the owner''s backup (its contents are secret; the owner provides them)'
        }
    } else {
        Add-Row -Group 'project' -Name '.claude/required-files.txt' -Ok $false -Version '' -Install 'Create a list of the project''s machine-specific files in the project'
    }
}

# --- machine ---------------------------------------------------------------------------------------------------------
$cs = Get-CimInstance Win32_ComputerSystem; $os = Get-CimInstance Win32_OperatingSystem
$free = [math]::Round($os.FreePhysicalMemory * 1KB / 1GB, 1); $total = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
Add-Row -Group 'machine' -Name 'Free RAM' -Ok ($free -ge 6) -Version "$free / $total GB" -Install 'Close unused emulators and Claude sessions; only the project lead stops Gradle processes (while it holds the build lock and no other build runs)'
Add-Row -Group 'machine' -Name 'C: free space' -Ok ($disk.FreeSpace -ge 50GB) -Version ("{0:N0} GB" -f ($disk.FreeSpace / 1GB)) -Install 'Keep at least 50 GB free'

$rows | Format-Table Group, Tool, Status, Version -AutoSize -Wrap
$missingRows = @($rows | Where-Object Status -eq 'MISSING')
if ($missingRows.Count -gt 0) {
    'Missing, and the official way to install each:'
    $missingRows | ForEach-Object { "  - [$($_.Group)] $($_.Tool): $($_.Install)" }
}
"Total: $($rows.Count) checks, $($missingRows.Count) missing."
