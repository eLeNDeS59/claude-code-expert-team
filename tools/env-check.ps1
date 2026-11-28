<#
.SYNOPSIS
  Scans the owner's development machine: for each project type, are the needed tools installed, which version, and
  for anything missing the official way to install it. It installs and changes nothing; it only reads and prints a table.

.PARAMETER Profile
  common | mobile | web | game | video | data | all   (several with commas: -Profile mobile,web)

.PARAMETER Project
  Optional project folder. If its root has `.claude/required-files.txt`, every line (machine-specific files that never
  go into git: keystore, local.properties, google-services.json, .env names) is checked for existence.
  The CONTENTS of those files are never read.

.EXAMPLE
  pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile all
  pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile mobile -Project C:\path\to\app
#>
param(
    [string[]]$Profile = @('all'),
    [string]$Project = ''
)

$ErrorActionPreference = 'SilentlyContinue'
$rows = New-Object System.Collections.Generic.List[object]

function Add-Row([string]$group, [string]$name, [bool]$ok, [string]$version, [string]$install, [string]$status = '') {
    $state = if ($status) { $status } elseif ($ok) { 'OK' } else { 'MISSING' }
    $rows.Add([pscustomobject]@{ Group = $group; Tool = $name; Status = $state; Version = $version; Install = $(if ($state -eq 'OK') { '' } else { $install }) })
}

function Get-Cmd([string]$name) { Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1 }

function Test-Tool([string]$group, [string]$name, [string]$cmd, [string[]]$versionArgs, [string]$install) {
    $c = Get-Cmd $cmd
    $ver = ''
    if ($c) {
        try { $ver = (& $c.Source @versionArgs 2>&1 | Select-Object -First 1 | Out-String).Trim() } catch { $ver = '?' }
        if ($ver.Length -gt 60) { $ver = $ver.Substring(0, 60) }
    }
    Add-Row $group $name ([bool]$c) $ver $install
}

function Test-Path-Tool([string]$group, [string]$name, [string]$path, [string]$install) {
    $ok = Test-Path $path
    Add-Row $group $name $ok $(if ($ok) { $path } else { '' }) $install
}

# -File passes "mobile,web" as one string: split it.
$Profile = @($Profile | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
$all = $Profile -contains 'all'
function Want([string]$p) { return $all -or ($Profile -contains $p) }

# --- every project -------------------------------------------------------------------------------------------------
Test-Tool 'common' 'winget'          'winget'  @('--version')        'Microsoft Store: App Installer'
Test-Tool 'common' 'Git'             'git'     @('--version')        'winget install --id Git.Git -e'
Test-Tool 'common' 'GitHub CLI'      'gh'      @('--version')        'winget install --id GitHub.cli -e'
Test-Tool 'common' 'PowerShell 7'    'pwsh'    @('--version')        'winget install --id Microsoft.PowerShell -e'
Test-Tool 'common' 'Python'          'python'  @('--version')        'winget install --id Python.Python.3.12 -e'
Test-Tool 'common' 'Node.js'         'node'    @('--version')        'winget install --id OpenJS.NodeJS.LTS -e'
Test-Tool 'common' 'npm'             'npm'     @('--version')        '(comes with Node.js)'
Test-Tool 'common' 'Claude Code'     'claude'  @('--version')        'npm install -g @anthropic-ai/claude-code (official)'
$agents = (Get-ChildItem "$HOME\.claude\agents\*.md" -ErrorAction SilentlyContinue | Measure-Object).Count
Add-Row 'common' 'Claude agents (~/.claude/agents)' ($agents -ge 26) "$agents files" 'Restore from your backup or this repository: ~/.claude (agents, CLAUDE.md, tools)'
Add-Row 'common' 'Global CLAUDE.md' (Test-Path "$HOME\.claude\CLAUDE.md") '' 'Restore from your backup or this repository: ~/.claude/CLAUDE.md'

# --- mobile (Android; iOS builds only on a Mac) ---------------------------------------------------------------------
if (Want 'mobile') {
    $sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT } else { "$env:LOCALAPPDATA\Android\Sdk" }
    Test-Tool 'mobile' 'Java JDK (21+)' 'java' @('-version') 'winget install --id EclipseAdoptium.Temurin.21.JDK -e'
    Add-Row 'mobile' 'JAVA_HOME' ([bool]$env:JAVA_HOME) "$env:JAVA_HOME" 'Choose "Set JAVA_HOME" in the JDK installer'
    Test-Path-Tool 'mobile' 'Android Studio' "$env:ProgramFiles\Android\Android Studio\bin\studio64.exe" 'winget install --id Google.AndroidStudio -e'
    Test-Path-Tool 'mobile' 'Android SDK' $sdk 'Android Studio -> SDK Manager'
    Test-Path-Tool 'mobile' 'platform-tools (adb)' "$sdk\platform-tools\adb.exe" 'android sdk install platform-tools'
    Test-Path-Tool 'mobile' 'cmdline-tools (android, avdmanager)' "$sdk\cmdline-tools\latest\bin\avdmanager.bat" 'dl.google.com/android/repository: commandlinetools-win (verify the SHA-1)'
    Test-Path-Tool 'mobile' 'Emulator' "$sdk\emulator\emulator.exe" 'android sdk install emulator'
    $bt = Get-ChildItem "$sdk\build-tools" -Directory -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
    Add-Row 'mobile' 'build-tools' ([bool]$bt) "$($bt.Name)" 'android sdk install build-tools/<version>'
    $pf = Get-ChildItem "$sdk\platforms" -Directory -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
    Add-Row 'mobile' 'Android platform' ([bool]$pf) "$($pf.Name)" 'android sdk install platforms/android-<api>'
    $avds = Get-ChildItem "$HOME\.android\avd\*.ini" -ErrorAction SilentlyContinue | ForEach-Object { $_.BaseName }
    Add-Row 'mobile' 'AVD (emulators)' ($avds.Count -gt 0) (($avds -join ', ')) 'avdmanager create avd (google_atd image for tests, a Pixel image for visual checks)'
    # The emulator itself says whether its hardware acceleration (WHPX or AEHD) works; no admin rights needed.
    $accel = if (Test-Path "$sdk\emulator\emulator.exe") { (& "$sdk\emulator\emulator.exe" -accel-check 2>&1 | Out-String) } else { '' }
    $fast = $accel -match 'is installed and usable'
    Add-Row 'mobile' 'Emulator acceleration (WHPX/AEHD)' $fast $(if ($fast) { ($accel -split "`n" | Where-Object { $_ -match 'usable' } | Select-Object -First 1).Trim() } else { '' }) 'Windows Features -> Windows Hypervisor Platform (the owner turns it on; it is a system setting)'
    Add-Row 'mobile' 'iOS build' $false 'Windows' 'Only on macOS + Xcode; on Windows only shared KMP code can be written' 'INFO'
}

# --- web -----------------------------------------------------------------------------------------------------------
if (Want 'web') {
    Test-Tool 'web' 'PHP' 'php' @('-v') 'winget install --id PHP.PHP.8.4 -e'
    Test-Tool 'web' 'Composer' 'composer' @('--version') 'getcomposer.org/download (official installer)'
    Test-Tool 'web' 'pnpm' 'pnpm' @('--version') 'npm install -g pnpm'
    Test-Tool 'web' 'Docker' 'docker' @('--version') 'winget install --id Docker.DockerDesktop -e (optional)'
    Test-Tool 'web' 'MySQL/MariaDB client' 'mysql' @('--version') 'winget install --id MariaDB.Server -e (optional)'
    Test-Tool 'web' 'Firebase CLI' 'firebase' @('--version') 'npm install -g firebase-tools'
    $pw = Test-Path "$env:LOCALAPPDATA\ms-playwright"
    Add-Row 'web' 'Playwright browsers' $pw '' 'npx playwright install'
}

# --- game ----------------------------------------------------------------------------------------------------------
if (Want 'game') {
    $godot = Get-Cmd 'godot'; if (-not $godot) { $godot = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\*Godot*\*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 }
    Add-Row 'game' 'Godot' ([bool]$godot) "$($godot.Name)" 'winget install --id GodotEngine.GodotEngine -e'
    Test-Path-Tool 'game' 'Unity Hub' "$env:ProgramFiles\Unity Hub\Unity Hub.exe" 'winget install --id Unity.UnityHub -e (the owner accepts the licence)'
    Test-Tool 'game' '.NET SDK' 'dotnet' @('--version') 'winget install --id Microsoft.DotNet.SDK.8 -e'
    Test-Tool 'game' 'Blender (optional)' 'blender' @('--version') 'winget install --id BlenderFoundation.Blender -e'
}

# --- video / YouTube -----------------------------------------------------------------------------------------------
if (Want 'video') {
    Test-Tool 'video' 'FFmpeg' 'ffmpeg' @('-version') 'winget install --id Gyan.FFmpeg -e'
    Test-Tool 'video' 'yt-dlp (your own content only)' 'yt-dlp' @('--version') 'winget install --id yt-dlp.yt-dlp -e (optional)'
    Test-Tool 'video' 'Node for HyperFrames/Remotion' 'node' @('--version') 'winget install --id OpenJS.NodeJS.LTS -e'
}

# --- data ----------------------------------------------------------------------------------------------------------
if (Want 'data') {
    Test-Tool 'data' 'SQLite' 'sqlite3' @('--version') 'winget install --id SQLite.SQLite -e'
    $pyMods = @('pandas', 'openpyxl', 'PIL')
    foreach ($m in $pyMods) {
        $okMod = $false
        if (Get-Cmd 'python') { & python -I -c "import $m" 2>$null; $okMod = ($LASTEXITCODE -eq 0) }
        Add-Row 'data' "Python: $m" $okMod '' "python -m pip install $(if ($m -eq 'PIL') { 'pillow' } else { $m })"
    }
}

# --- project-specific files ----------------------------------------------------------------------------------------
if ($Project) {
    $list = Join-Path $Project '.claude\required-files.txt'
    if (Test-Path $list) {
        Get-Content $list | Where-Object { $_ -and -not $_.StartsWith('#') } | ForEach-Object {
            $p = $_.Trim(); $full = if ([IO.Path]::IsPathRooted($p)) { $p } else { Join-Path $Project $p }
            Add-Row 'project' $p (Test-Path $full) '' 'Restore from the owner''s backup (contents are secret; the owner provides them)'
        }
    } else {
        Add-Row 'project' '.claude/required-files.txt' $false '' 'Create a list of the project''s machine-specific files in the project'
    }
}

# --- machine -------------------------------------------------------------------------------------------------------
$cs = Get-CimInstance Win32_ComputerSystem; $os = Get-CimInstance Win32_OperatingSystem
$free = [math]::Round($os.FreePhysicalMemory * 1KB / 1GB, 1); $total = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
Add-Row 'machine' 'Free RAM' ($free -ge 6) "$free / $total GB" 'Close unused emulators, Gradle (gradlew --stop) and Claude sessions'
Add-Row 'machine' 'C: free space' ($disk.FreeSpace -ge 50GB) ("{0:N0} GB" -f ($disk.FreeSpace / 1GB)) 'Keep at least 50 GB free'

$rows | Format-Table Group, Tool, Status, Version -AutoSize -Wrap
$missingRows = @($rows | Where-Object Status -eq 'MISSING')
if ($missingRows.Count -gt 0) {
    "Missing, with the official way to install:"
    $missingRows | ForEach-Object { "  - [$($_.Group)] $($_.Tool): $($_.Install)" }
}
"Total: $($rows.Count) checks, $($missingRows.Count) missing."
