# Records the app sources' fingerprints before a task and lists what the task changed afterwards.
# Use: a test-repair task must end with an empty "changed app files" list (~/.claude/rules/builds-and-locks.md, "A red test never rolls the app back").
#   pwsh -NoProfile -File source-snapshot.ps1 -Project <repo root> -Save <task name>
#   pwsh -NoProfile -File source-snapshot.ps1 -Project <repo root> -Compare <task name>
# -Paths: the app source folders to watch, relative to the project (default: app/src/main); several: -Paths app/src/main,shared/src
param(
    [Parameter(Mandatory)][string]$Project,
    [string]$Save,
    [string]$Compare,
    [string[]]$Paths = @('app/src/main')
)
$ErrorActionPreference = 'Stop'
if (-not ($Save -or $Compare) -or ($Save -and $Compare)) { throw 'Give exactly one of -Save or -Compare.' }
$Paths = @($Paths | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })      # -File passes "a,b" as one text: split it
$root = (Resolve-Path $Project).Path.TrimEnd('\', '/')
$store = Join-Path $env:LOCALAPPDATA 'claude-source-snapshots'
New-Item -ItemType Directory -Force $store | Out-Null
$name = ($Save + $Compare) -replace '[^\w\-]', '_'
$file = Join-Path $store ("{0}-{1}.csv" -f ((Split-Path $root -Leaf) -replace '[^\w\-]', '_'), $name)

function Get-Fingerprint([string]$Root, [string[]]$Folder) {
    foreach ($p in $Folder) {
        $dir = Join-Path $Root $p
        if (-not (Test-Path $dir)) { throw "Folder not found: $dir" }
        Get-ChildItem $dir -Recurse -File | ForEach-Object {
            [pscustomobject]@{ Path = $_.FullName.Substring($Root.Length + 1); Hash = (Get-FileHash $_.FullName -Algorithm SHA256).Hash }
        }
    }
}

if ($Save) {
    $prints = @(Get-Fingerprint -Root $root -Folder $Paths)
    $prints | Export-Csv $file -NoTypeInformation -Encoding utf8
    "Saved $($prints.Count) app files for '$Save' ($file)."
    exit 0
}
if (-not (Test-Path $file)) { throw "No snapshot named '$Compare' for this project: run -Save first." }
$before = @{}; Import-Csv $file | ForEach-Object { $before[$_.Path] = $_.Hash }
$after = @{}; Get-Fingerprint -Root $root -Folder $Paths | ForEach-Object { $after[$_.Path] = $_.Hash }
$changed = @()
foreach ($k in $after.Keys) { if (-not $before.ContainsKey($k)) { $changed += "added    $k" } elseif ($before[$k] -ne $after[$k]) { $changed += "changed  $k" } }
foreach ($k in $before.Keys) { if (-not $after.ContainsKey($k)) { $changed += "removed  $k" } }
if ($changed.Count -eq 0) { "No app file changed since '$Compare'."; exit 0 }
"App files changed since '$Compare' ($($changed.Count)):"
$changed | Sort-Object
exit 1
