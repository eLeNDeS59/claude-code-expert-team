<#
.SYNOPSIS
  One package that rebuilds the Claude setup after a format: rules, agents, tools, guards, own skills and commands,
  settings, lessons, per-project memory and the list of personal MCP servers. No login is in it, and secret values
  are taken out as far as a tool can tell (see "What it cannot promise").

.DESCRIPTION
  Make a package:      pwsh -NoProfile -File ~/.claude/tools/backup.ps1 -Make [-To <folder>]     default: Documents\Claude-Backup
  Make one if due:     ... -MakeIfDue        (what the session-start hook runs in the background)
  Is it up to date?    ... -Check            exit 0 = current, 2 = something changed since the newest package
  Put one back:        ... -Restore -From <package.zip>
  Self-test:           ... -SelfTest         (made-up folders in the temp folder only)

  In the package: CLAUDE.md, lessons.md, hand-off notes, backup-reviewed.txt, keybindings.json, protected-folders.txt,
  known-projects.txt, project-copy.json (the list of an optional tool, packed when it is there), agents\, tools\, hooks\, commands\, rules\, output-styles\, skills\
  (without .git folders; a large skill that is an unchanged download from a git address is listed with that
  address instead of packed), settings.json, settings.local.json, projects\*\memory\, the two small plugin lists,
  mcp-servers.json (the personal MCP servers), manifest.json and RESTORE.txt.
  Never in the package: the login file, conversation transcripts, uploads, plugin downloads, caches, account
  details, files whose name is that of a secret store (.env, prod.env, .envrc, *.pem, *.key, *.ppk, key stores,
  .pgpass ...) or ends in a secret word (secrets.yaml, aws-credentials, sifreler.txt), data files (.yaml .json
  .txt .ini .csv, or no extension) with "secret" or "credential" anywhere in their name and .json files with the
  word "token" in it, and files that hold a private key (its first line with a key behind it, whatever stands
  before each line; a file that only quotes that line is packed). They are listed in RESTORE.txt as left out, and
  the session is told at its start until the owner has answered for each.

  Secrets. Values are replaced by a marker and listed by NAME in RESTORE.txt:
    - in env / header lists and in MCP server definitions everything is removed unless it is provably harmless
      (a number, true/false, a ${VAR} reference, a path, a plain address without a password, a query value or a
      generated-looking part, a plain word or a list of such; a list of name=value pairs under names that are no
      secret; an env value made of flags). A command written as one line is read word by word; a path with spaces
      stays only when it is one path, not a program with its arguments. After -p a Python version or a package
      name stays where one belongs (uv, npx);
    - in a hook's command: the value after -H, after a flag such as --token or --password, behind NAME= or
      "name": under a secret-sounding name (also in a PowerShell table @{ Name = '...' } and in an escaped JSON
      body), the password of -u user:password, a cookie after -b, a password joined to -p (mysql and its kind),
      what a key helper prints with echo, and of every address outside this PC everything after the host, also
      when it is written without http:// after curl, wget and their kind (the path of a webhook, a bot or a topic
      is its password and cannot be told from a harmless one; an address written with a ${VAR} keeps its shape;
      the address of a file anyone may download, such as .../install.sh, stays only on raw.githubusercontent.com,
      github.com, gitlab.com and bitbucket.org). -u, -p and -H are left alone after a program whose own flags
      they are (python -u, mkdir -p, grep -H), but no longer once that program runs another one (docker run IMAGE
      curl -u ..., ssh HOST ..., npm run SCRIPT -- ...), and a reference ($VAR, ${VAR:-}, $(command)) is never a
      value. A command that holds no secret comes back byte for byte (a hook that was changed is not switched on
      by a restore); what is still open is listed under "What it cannot promise" below;
    - elsewhere in the settings, permission rules and prompts included: values under a secret-sounding name, and
      secrets inside a longer text (user and password in an address, secret query values, Authorization and
      API-key headers, name=value pairs, tokens of a known shape).
  What it cannot promise: a secret that looks like an ordinary word in an ordinary place cannot be told from
  text. In a command: a password given as a plain argument (also inside $(echo ...) or piped into a program); a
  short one after -p; one joined to its flag (curl -uNAME:PASSWORD, mysql -p... behind docker exec or kubectl
  exec) or after --proxy-user, -U, setx, ConvertTo-SecureString; a header set key by key ($h['X-Api-Key'] = ...);
  an address without http:// that does not follow curl directly (behind sudo -u, a pipe, $( , a second line); a
  key helper that prints its key without echo (node -e, printf, powershell -c "'...'"); a short plain word that
  is a folder name or follows a program's path.
  Plain files travel as they are. Every one of up to 2 MB that is text is read, whatever it is called; those that
  look as if they hold a secret (a token of a known shape; a secret-sounding name, Turkish ones included, that is
  given a value; an Authorization header, an address or a "-u user:password" with a password) are named in the
  output, in RESTORE.txt and to the session at its start, until the secret is removed or the owner has
  answered in ~/.claude/backup-reviewed.txt, one line per file:
      <path>               harmless: pack it and do not point it out (also a file its name or a key would leave out)
      leave out: <path>    it stays out of the package on purpose, and nobody is told about it again
  Not seen there: a file over 2 MB or one that is not text; a password made of plain words; a secret without a
  secret-sounding name next to it (a table, a bare AKIA... key on a line of its own, a webhook address in a note,
  ConvertTo-SecureString '...', STRIPE_KEY=sk_live_...); a value with brackets in it or one that starts like a
  variable; in a script a value that is not in quotes or is shaped like NAME_OF_A_VARIABLE; a secret file that
  only its folder's name gives away.
  So the package is private: it also holds the owner's rules and project notes.

  -Restore checks every file against the package's own list first and writes nothing when one does not match. A file
  that already exists and differs is copied to backups\before-restore-<time> before it is replaced; a marker gives
  way to the value this PC already has. Whatever still lacks its secret after that is NOT written into the live
  files (a hook, an MCP server or a status-line command as a whole, elsewhere the one entry): it is kept, as
  packaged, in backups\restored-notes\enter-again.json and named in the output, so no half-filled command or
  environment value ever runs. Paths that name the old user folder are moved to this one in the settings files
  (Windows, Git Bash and file:/// spellings), and memory folders named after the old user folder are renamed.

  Kept packages: the newest $Keep, the newest of each day of the last week and of each week of the last four weeks.
  Exit codes: 0 ok | 1 wrong use, a damaged package, or settings that cannot be read | 2 (-Check) a package is due.
#>
param(
    [switch]$Make, [switch]$MakeIfDue, [switch]$Check, [switch]$Restore, [switch]$SelfTest,
    [string]$To, [string]$From,
    [string]$Root = (Join-Path $HOME '.claude'), [string]$StateFile = (Join-Path $HOME '.claude.json'),
    [int]$Keep = 3
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
try { Add-Type -AssemblyName System.IO.Compression.FileSystem } catch { Write-Debug "zip support is already loaded: $($_.Exception.Message)" }
if (@($Make, $MakeIfDue, $Check, $Restore, $SelfTest | Where-Object { $_ }).Count -ne 1) { throw 'Give exactly one of -Make, -MakeIfDue, -Check, -Restore, -SelfTest.' }

$marker = '<removed-by-backup: enter again>'
$utf8 = [Text.UTF8Encoding]::new($false)
$documents = [Environment]::GetFolderPath('MyDocuments')
$packFolder = if ($To) { $To } elseif ($documents) { Join-Path $documents 'Claude-Backup' } else { Join-Path $HOME 'Claude-Backup' }
$statePath = $StateFile
$secretName = '(?i)(token|secret|passw|pwd|passphrase|bearer|credential|cookie|authorization|signature|webhook|dsn|api[_-]?key|private[_-]?key|access[_-]?key|session[_-]?key|licen[sc]e[_-]?key|conn(ection)?[_-]?str|(^|[_-])(key|auth|pat|pin|pass|otp)$)'
$numberSecretName = '(?i)(^|[_-])(pin|otp|passcode|pass|password|pwd)$'
$secretFlag = '(?i)(^|[-_/])(token|secret|passw(or)?d?|pass|pwd|passphrase|api[-_]?key|apikey|access[-_]?key|bearer|credential|cookie|pat|auth|authorization|auth[-_]?token|key)([=:]|$)'
$negatedFlag = '(?i)^--?(no|without|skip|disable)[-_]'                 # --no-auth switches something off; the next word is not its value
$helperKeys = 'apiKeyHelper', 'awsCredentialExport', 'awsAuthRefresh', 'gcpAuthRefresh', 'proxyAuthHelper', 'otelHeadersHelper'      # commands, not secrets
$valueBag = '(?i)^(env|environment|environmentVariables|envVars?)$'
$headerBag = '(?i)headers?$'
$safeHeaders = 'accept', 'accept-language', 'accept-encoding', 'content-type', 'user-agent', 'cache-control'
$plainValue = '^(true|false|null|-?\d+(\.\d+)?)$'
$reference = '^(\$\{[A-Za-z_]\w*\}|\$(env:)?[A-Za-z_]\w*|%[A-Za-z_]\w*%)$'
$plainUser = '^[a-z][a-z-]{0,15}$'                                       # git@host: a login name without a password is no secret
$tokenShape = '(?<![A-Za-z0-9])(sk-[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}|apify_api_[A-Za-z0-9]{10,}|AIza[0-9A-Za-z_-]{20,}|ya29\.[0-9A-Za-z._-]{20,}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{5,}|(?:bot)?[0-9]{6,12}:[A-Za-z0-9_-]{30,})'
$uuidShape = '(?<![0-9A-Za-z])(?=[A-Za-z-]*[0-9])[0-9A-Za-z]{8}-[0-9A-Za-z]{4}-[0-9A-Za-z]{4}-[0-9A-Za-z]{4}-[0-9A-Za-z]{12}(?![0-9A-Za-z])'      # the shape of an id, with at least one digit in it
# A file is left out by its name alone when the name is that of a secret store (.env, prod.env, .env.local, .envrc,
# *.pem, *.ppk, key stores, .pgpass ...) or ends in a secret word (secrets.yaml, aws-credentials, sifreler.txt). A data
# file (.yaml .yml .json .txt .ini .csv .env, or no extension) is left out as soon as "secret" or "credential" stands
# anywhere in its name, and a .json file with the word "token(s)" in it (secrets-prod.yaml, credentials-backup.json,
# tokens-prod.json): a false alarm there costs the owner one line in backup-reviewed.txt, a miss sends the file.
# A document or a script that only carries such a word is a topic, not a store (secret-scanning.md), so are the known
# names tokenizer.json, token-usage.json and design-tokens.json, and .env.example is a pattern to fill in: those are read instead.
$secretFile = '(?i)(^(?!.*(^|\.)(example|sample|template|dist|defaults?)(\.|$)).*\.env(\.[\w-]+)*$|\.envrc$|\.(pem|key|p12|pfx|jks|keystore|kdbx|ppk|ovpn|tfstate)$|^\.npmrc$|^\.pypirc$|^[._]netrc$|^\.pgpass$|^\.?htpasswd$|^\.git-credentials$|^id_(rsa|dsa|ecdsa|ed25519)(?!.*\.pub$)|^kubeconfig$|^wallet\.dat$|^auth\.json$|^cookies?\.(txt|json|sqlite)$|^google-services\.json$|^client_secret.*\.json$|^service[-_]?account.*\.json$|(^|[-_.])key\.(json|properties)$|keystore\.properties$|^local\.properties$|(^|[-_. ])(credentials?|secrets?|passwords|passwd|parolalar|[s\u015F]ifreler(im)?|(api|access|private|secret|signing|ssh|gpg)[-_]?keys?)(\.[a-z0-9]+)*$|(^|[-_. ])(password|parola|[s\u015F]ifre)(\.(txt|json|ya?ml|csv|ini|cfg|conf|xml|toml|properties|bak|old))*$|(credential|secret).*\.(ya?ml|json|txt|ini|csv|env)$|^[^.]*(credential|secret)[^.]*$|(^|(?<!design)[-_. ])tokens?(?=[-_. ])(?![-_. ](usage|map|counts?|limits?|budget|stats)(?![a-z])).*\.json$)'
$privateKey = '-----BEGIN [A-Z0-9 ]*PRIVATE KEY(?: BLOCK)?-----'      # the first line of a key; a file is left out only when a key body follows it (Test-KeyBody)
# Plain files: a name that is given a value, anywhere in a line: NAME=value, name: value, "name": "value", $name = 'value', name => 'value'.
$suspectLine = '(?<![\w$.-])(?<o>["''`])?(?<n>\$?(?:env:)?\p{L}[\p{L}\p{N}_.-]*(?: (?i:key|anahtar[\u0131i]))?)["''`]?\*{0,2}[ \t]*(?:=>|[=:])[ \t]*\*{0,2}[ \t]*(?:(?<q>["''`])(?<v>[^"''`\r\n]{4,})\k<q>|(?<v>[^\s"''`,;<>]{4,})(?=(?<e>["''`])?))'
# ... and a name and a value that stand apart in XML: key="name" value="value", <name>value</name>, name="name">value<.
$suspectPair = '(?i)\b(?:key|name)\s*=\s*"(?<n>[^"<>]{2,64})"[^<>]{0,200}?\bvalue\s*=\s*"(?<v>[^"<>]{4,})"|\bname\s*=\s*"(?<n>[^"<>]{2,64})"\s*>(?<v>[^<>]{4,})</|<(?<n>[A-Za-z][\w.-]*)>(?<v>[^<>]{4,})</\k<n>\s*>'
# A value that was written as an example or stands for one that comes from elsewhere: your-api-key-here, changeme, P@ssw0rd!, token123, ${VAR}, $(cmd), %VAR%, <token>, f(x), ...
$placeholder = '(?i)^your|^my[-_]?(api|key|token|secret|pass|value)|^(sample|change|dummy|test|fake|placeholder|todo|redacted|removed|replace|insert|abc|123)|^(p[a@]ssw[o0]rd|secret|token|api[-_]?key|key|pass|admin|demo|foo|bar)[-_]?\d{0,4}!?$|(key|token|secret|password)[-_]?here|\.\.\.|\$[{(A-Za-z_]|%[A-Za-z_]\w*%|\*{2,}|[<>{}()\[\]]'
$settingFile = '.json', '.yml', '.yaml', '.toml', '.ini', '.cfg', '.cnf', '.conf', '.xml', '.properties'      # settings: there a value made of letters only counts too (password = CorrectHorseBatteryStaple)
$codeFile = '.ps1', '.psm1', '.psd1', '.sh', '.bash', '.zsh', '.fish', '.cmd', '.bat', '.py', '.js', '.mjs', '.cjs', '.jsx', '.ts', '.mts', '.cts', '.tsx', '.rb', '.go', '.rs', '.php', '.java', '.kt', '.kts', '.cs', '.c', '.h', '.cpp', '.hpp', '.swift', '.dart', '.lua', '.pl', '.r', '.sql', '.gd', '.vue', '.svelte', '.html', '.htm', '.css', '.scss'

function Get-TextHash([string]$Text) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))).Replace('-', '') } finally { $sha.Dispose() }
}
function Write-Whole([string]$Path, [string]$Text) {      # the file is either the old one or the new one, never half of it
    $temp = "$Path.writing"
    [IO.File]::WriteAllText($temp, $Text, $utf8)
    [IO.File]::Move($temp, $Path, $true)
}
function Test-TokenShape([string]$Value) { foreach ($found in [regex]::Matches($Value, $tokenShape)) { if (-not $found.Value.StartsWith('sk-') -or $found.Value -cmatch '[0-9]') { return $true } }; $false }
function Test-TokenLike([string]$Piece) {                 # one piece that looks generated, not written by a person
    if (Test-TokenShape $Piece) { return $true }
    if ($Piece.Length -ge 32 -and $Piece -cmatch '^[A-Za-z0-9_+=/-]+$') { return $true }
    ($Piece.Length -ge 20) -and ($Piece -cmatch '^[A-Za-z0-9_+=-]+$') -and ($Piece -cmatch '[0-9]') -and ($Piece -cmatch '[A-Za-z]')
}
function Test-GeneratedPart([string]$Part) {              # one part of an address path, also piece by piece between the marks a part may hold (bot123:KEY)
    if (-not $Part) { return $false }
    if ((Test-TokenLike $Part) -or $Part -match $uuidShape) { return $true }
    [bool](($Part -split '[:.,;~!$&''()*+=@%]+') | Where-Object { $_ -and (Test-TokenLike $_) })
}
function Test-PlainWord([string]$Value) {                 # a word, a version, a package or model name: short pieces joined by _ . : @ / -
    $word = $Value -replace '\[[0-9A-Za-z]{1,4}\]$', ''                                                               # a model name's suffix such as [1m]
    if ($word.Length -gt 80 -or $word -cnotmatch '^[A-Za-z0-9@]+([_.:@/-]+[A-Za-z0-9]+)*$') { return $false }
    if ($word -match $uuidShape) { return $false }                                                                    # a key in the shape of an id
    if ($word -cmatch '^[A-Za-z0-9]{4,8}(-[A-Za-z0-9]{4,8}){3,}$' -and $word -cmatch '[0-9]' -and @($word -split '-' | ForEach-Object { $_.Length } | Sort-Object -Unique).Count -eq 1) { return $false }      # XXXX-XXXX-XXXX-XXXX
    if ($word -cnotmatch '[A-Za-z0-9]{13}') { return $true }                                                          # every piece is shorter than what the next line looks for
    -not (($word -split '[_.:@/-]+') | Where-Object { (Test-TokenLike $_) -or ($_.Length -ge 13 -and $_ -cmatch '[0-9]' -and $_ -cmatch '[A-Za-z]') })
}
function Test-PathLike([string]$Value) { ($Value -match '^([A-Za-z]:[\\/]|\\\\|[.~]{0,2}[\\/])') -or ($Value -match '\\' -and $Value -notmatch '://') }
# One path with spaces in it (C:\Program Files\Java\jdk-21), told from a program followed by its arguments
# (C:\tools\server.exe --api-key ..., ./bin/server ..., C:\x\y.exe /pass ...): no word starts like a flag or a new
# path, none holds = or a quote, a file name with an extension is followed by nothing, and what follows a space
# reads like a name (letters or digits, a mixed piece only when it is short: "(x86)").
function Test-SpacedPath([string]$Value) {
    $words = @($Value -split '\s+')
    if ($words.Count -lt 2 -or ($words | Where-Object { -not $_ })) { return $false }
    for ($i = 0; $i -lt $words.Count; $i++) {
        $word = $words[$i]
        if ($word -match '["''=]') { return $false }
        if ($i -gt 0) {
            $joined = $words[$i - 1] -ceq '-'                                                                          # "OneDrive - Firma\data": a dash on its own joins two parts of one folder name
            if ($word -ceq '-') { if ($joined -or $i -eq $words.Count - 1) { return $false } }
            elseif ($word -match '^[-\\/]') { return $false }
            elseif (-not ($joined -and $word -match '^[^\\/;]{1,19}[\\/]')) {                                           # after such a dash a name that goes on as a path may mix letters and digits: "OneDrive - Firma2024\data"
                foreach ($run in [regex]::Matches(($word -split '[\\/;]')[0], '[\p{L}\p{N}]+')) { if ($run.Length -gt 4 -and $run.Value -match '\p{N}' -and $run.Value -match '\p{L}') { return $false } }
            }
        }
        if ($i -lt $words.Count - 1 -and ($word -split '[\\/]')[-1] -match '\.(?=[A-Za-z0-9]*[A-Za-z])[A-Za-z0-9]{1,5}$') { return $false }
    }
    $true
}
# A path to a file (GOOGLE_APPLICATION_CREDENTIALS=/c/keys/sa.json), told from a secret that merely begins with / or \.
function Test-FilePath([string]$Value) {
    if ($Value -match '\s' -or $Value -notmatch '^(~|\.{1,2}|[A-Za-z]:)?[\\/]') { return $false }
    $parts = @($Value -split '[\\/]' | Where-Object { $_ })
    if (-not $parts.Count -or ($parts | Where-Object { $_.Length -gt 64 -or (Test-TokenLike $_) })) { return $false }
    ($parts[-1] -match '\.[A-Za-z0-9]{1,8}$') -or ($parts.Count -ge 2 -and -not ($parts | Where-Object { $_ -notmatch '^[\w.@~-]+$' -or ($_ -cmatch '[0-9]' -and $_ -cmatch '[A-Za-z]') }))      # a file name with an extension, or plain folder names all the way (no part that mixes letters and digits)
}
# An address without anything secret in it comes back unchanged: a login with a password, every query value, a
# generated-looking path part and a fragment that is not a plain word are removed.
function Hide-Address([string]$Url) {
    $parts = [regex]::Match($Url, '^([a-z][a-z0-9+.-]*://)([^/?#\s]*)([^?#\s]*)(\?[^#\s]*)?(#.*)?$', 'IgnoreCase')
    if (-not $parts.Success) { return $marker }
    $authority = $parts.Groups[2].Value
    if ($authority.Contains('@') -and $authority.Substring(0, $authority.LastIndexOf('@')) -cnotmatch $plainUser) { $authority = $marker + '@' + $authority.Substring($authority.LastIndexOf('@') + 1) }
    $path = (($parts.Groups[3].Value -split '/') | ForEach-Object { if ($_.Length -ge 15 -and (Test-GeneratedPart $_)) { $marker } else { $_ } }) -join '/'      # nothing shorter than 15 characters looks generated
    $query = [regex]::Replace($parts.Groups[4].Value, '([?&][^=&]+=)([^&]*)', { param($found) if (-not $found.Groups[2].Value -or $found.Groups[2].Value -match $reference) { $found.Value } else { $found.Groups[1].Value + $marker } })
    $fragment = $parts.Groups[5].Value
    if ($fragment.Length -gt 1 -and -not (Test-PlainWord $fragment.Substring(1))) { $fragment = '#' + $marker }
    $parts.Groups[1].Value + $authority + $path + $query + $fragment
}
# An address in a hook's command. Outside this PC the path of a webhook, a bot or a topic is itself the secret and
# cannot be told from a harmless one, so only the host stays; an address written with a ${VAR} keeps its shape.
function Hide-HookAddress([string]$Url) {
    $parts = [regex]::Match($Url, '^([a-z][a-z0-9+.-]*://)([^/?#\s]*)(.*)$', 'IgnoreCase')
    if (-not $parts.Success) { return $marker }
    if ($parts.Groups[1].Value -match '^file:') { return $Url }                                                        # file:///C:/Users/x/report.html: a path on this PC
    $authority = $parts.Groups[2].Value; $rest = $parts.Groups[3].Value
    $machine = $authority.Substring($authority.LastIndexOf('@') + 1)
    if ($authority.Contains('@') -and $authority.Substring(0, $authority.LastIndexOf('@')) -cnotmatch $plainUser) { $authority = $marker + '@' + $machine }
    if (-not $rest -or $rest -eq '/') { return $parts.Groups[1].Value + $authority + $rest }
    if ($machine -match '^(localhost|127\.0\.0\.1|\[::1\])(:\d+)?$' -or $rest -match '\$\{?[A-Za-z_]|%[A-Za-z_]\w*%') {      # this PC, or the secret already sits in a variable: only a generated-looking path part goes
        $inner = [regex]::Match($rest, '^([^?#]*)(.*)$')
        if ($inner.Groups[1].Value -notmatch '[^/]{15}') { return $parts.Groups[1].Value + $authority + $rest }       # nothing shorter than 15 characters looks generated
        return $parts.Groups[1].Value + $authority + ((($inner.Groups[1].Value -split '/') | ForEach-Object { if ($_.Length -ge 15 -and (Test-GeneratedPart $_)) { $marker } else { $_ } }) -join '/') + $inner.Groups[2].Value
    }
    if ($machine -match $codeHost -and (Test-StaticPath $rest)) { return $parts.Groups[1].Value + $authority + $rest } # https://raw.githubusercontent.com/org/repo/main/install.sh
    $parts.Groups[1].Value + $authority + '/' + $marker
}
# The path of a file anyone may download: no query, a file name with the extension of a script, a document, a picture
# or an archive, and only short plain names on the way (a generated-looking part, or a long mixed one, is a secret).
# It counts only on a public code host ($codeHost), where a path names an owner, a repository and a file; anywhere
# else a short path that ends in a file name may be the secret itself (a paste id, a hook's folder).
function Test-StaticPath([string]$Rest) {
    if ($Rest -match '[?#\s]' -or $Rest -notmatch $staticFile) { return $false }
    foreach ($part in ($Rest.TrimStart('/') -split '/')) {
        if ($part -notmatch '^[\w.~@+-]{1,64}$' -or (Test-GeneratedPart $part)) { return $false }
        foreach ($piece in ($part -split '[._~@+-]+')) { if ($piece.Length -gt 24 -or ($piece.Length -gt 8 -and $piece -cmatch '[0-9]' -and $piece -cmatch '[A-Za-z]')) { return $false } }
    }
    $true
}
function Test-Harmless([string]$Value) {                  # provably not a secret
    if ($Value -match $plainValue -or $Value -match $reference) { return $true }
    if ($Value -match '^[a-z][a-z0-9+.-]*://') { return (Hide-Address $Value) -ceq $Value }
    if ($Value -match '[,;]' -and $Value -notmatch '\s') {                                                             # localhost,127.0.0.1   C:\a;C:\b
        $items = @($Value -split '[,;]' | Where-Object { $_ })
        if ($items.Count -gt 1) { return -not ($items | Where-Object { -not (Test-Harmless $_) }) }
    }
    if (Test-PathLike $Value) {                                                                                        # one path; with spaces in it only when it does not read like a program with arguments
        if ($Value -match '\s' -and -not (Test-SpacedPath $Value)) { return $false }
        return -not (($Value -split '[\\/]') | Where-Object { $_.Length -ge 15 -and (Test-TokenLike $_) })
    }
    $pair = [regex]::Match($Value, '^([A-Za-z_][\w.-]*)=([^=\s]+)$')                                                  # team.id=platform, under a name that is no secret
    if ($pair.Success) { return -not (Test-SecretLabel $pair.Groups[1].Value) -and (Test-Harmless $pair.Groups[2].Value) }
    Test-PlainWord ($Value -replace '^(\*\.|\.)(?=[A-Za-z0-9])', '')                                                  # .internal.example   *.internal
}
# --- What a command line needs to be read: which program a word belongs to, and what counts as a reference. ---
# This tool uses far more patterns than the 15 that .NET keeps ready; without room for all of them each one is built
# again at every use, and a long command takes seconds instead of milliseconds.
if ([regex]::CacheSize -lt 256) { [regex]::CacheSize = 256 }
$netCommand = '^(curl|wget|http|https|xh|curlie|httpie|aria2c|grpcurl|websocat|hurl|irm|iwr|invoke-restmethod|invoke-webrequest)$'      # their plain arguments are addresses
# Programs whose own -u, -p and -H are known not to be a login, a password or a header (python -u, docker -u 1000:1000, mkdir -p, grep -H).
$ownFlagCommand = '^(python[\d.]*|py|pypy[\d.]*|node|deno|bun|ruby|perl|php|pwsh|powershell|bash|sh|zsh|cmd|java|dotnet|docker|podman|nerdctl|kubectl|helm|git|grep|egrep|fgrep|zgrep|rg|ag|ack|sort|uniq|tar|rsync|df|du|ls|ps|id|find|sed|awk|cp|mv|ln|chown|chmod|mkdir|install|touch|date|tee|cat|head|tail|wc|cut|tr|npx|npm|pnpm|pnpx|yarn|bunx|uv|uvx|pip[\d.]*|pipx|claude|tsc|ssh|scp|sftp|journalctl|systemctl|pgrep|pkill|kill|crontab|unzip|code|go|cargo|make|gradle|gradlew|mvn|adb|jq|yq|echo|printf|nc|nmap|lsof|netstat|ping|patch|diff)$'
$scriptRunner = '^(python[\d.]*|py|pypy[\d.]*|node|deno|bun|ruby|perl|php|pwsh|powershell|bash|sh|zsh|cmd|java|dotnet)$'      # after the script they run, a flag belongs to that script
# Programs of that list that run ANOTHER program. Once that program has begun, a flag is no longer the runner's own:
# docker run IMAGE curl -u ..., ssh HOST curl -u ..., uv run SCRIPT -p ..., npm run SCRIPT -- -u ..., pnpm dlx PACKAGE -u ...
# Verb = the word after which the runner runs something (none: it does nothing else); Skip = words that only lead there;
# Value = the runner's own flags that take a value, so the word behind one is no plain word. The first plain word after
# the verb (the image, the container, the host, the script, the package) is the last one that belongs to the runner,
# and "--" always ends its flags. A flag this list does not know counts as one without a value: the other program is
# then taken to begin too early rather than too late.
$programRunner = @{}
foreach ($rule in @(
        @{ Names = 'docker', 'podman', 'nerdctl'; Verb = '^(run|exec)$'; Skip = ''; Value = '^(-u|--user|-p|--publish|-e|--env|-v|--volume|-w|--workdir|-l|--label|-m|--memory|-h|--hostname|-c|-a|--attach|--name|--network|--net|--entrypoint|--env-file|--mount|--platform|--restart|--cpus|--gpus|--add-host|--pull|--shm-size|--tmpfs|--ulimit|--cap-add|--cap-drop|--device|--dns|--ip|--link|--expose|--security-opt|--stop-signal|--volumes-from|--cidfile|--runtime|--index|--detach-keys|--log-driver|--log-opt)$' },
        @{ Names = , 'kubectl'; Verb = '^(exec|run|debug)$'; Skip = ''; Value = '^(-n|--namespace|-c|--container|--context|--kubeconfig|--cluster|--user|--as|-l|--selector|-f|--filename|-s|--server|--image|--target|--restart|--env|--labels|--overrides|--port|--request-timeout|--pod-running-timeout)$' },
        @{ Names = , 'ssh'; Verb = ''; Skip = ''; Value = '^-[BbcDEeFIiJLlmOopQRSWw]$' },
        @{ Names = 'npx', 'pnpx', 'bunx'; Verb = ''; Skip = ''; Value = '^(-p|--package|-c|--call)$' },
        @{ Names = 'npm', 'pnpm', 'yarn'; Verb = ''; Skip = '^(exec|x|dlx)$'; Value = '^(-p|--package|-c|--call|-w|--workspace|-C|--dir|--prefix|--cwd|-F|--filter)$' },
        @{ Names = , 'uv'; Verb = '^(run|x)$'; Skip = ''; Value = '^(-p|--python|--with|--with-editable|--with-requirements|--from|--directory|--project|--index|--default-index|--extra|--group|--env-file|--python-platform)$' },
        @{ Names = 'uvx', 'pipx'; Verb = ''; Skip = '^run$'; Value = '^(-p|--python|--with|--from|--spec|--index-url|--pip-args)$' },
        @{ Names = , 'go'; Verb = '^run$'; Skip = ''; Value = '^(-C|-o|-exec|-mod|-tags|-ldflags|-gcflags)$' },
        @{ Names = , 'cargo'; Verb = '^run$'; Skip = ''; Value = '^(-p|--package|--bin|--example|--features|--target|--profile|--manifest-path|-j|--jobs)$' },
        @{ Names = , 'adb'; Verb = '^shell$'; Skip = ''; Value = '^(-s|-H|-P|-L)$' },
        @{ Names = , 'find'; Verb = '^-(exec|execdir|ok|okdir)$'; Skip = ''; Value = '^$' })) { foreach ($name in $rule.Names) { $programRunner[$name] = $rule } }
$joinedPassword = '^(mysql|mysqldump|mysqladmin|mariadb|mariadb-dump|mycli|sshpass|7z|7za|7zr|rar|unrar)$'                  # -pVALUE
$spacedPassword = '^(sshpass)$'                                                                                          # -p VALUE, whatever it looks like
$sortCommand = '^(sort|gsort|join|csvsort|xsv|mlr)$'                                                                     # --key names a column there
$commandPrefix = '^(sudo|env|time|nohup|command|exec|nice|stdbuf|timeout|xargs|if|then|elif|else|do|while|until|!|\{|-.*|\d+[smh]?|[A-Za-z_]\w*=.*)$'      # words that stand before the program's name
$commandBreak = [char[]]@(';', '|', '&', '(', '`', '"', "'", "`n", "`r")
$softValue = '^(true|false|null|none|yes|no|on|off|-?\d+(\.\d+)?)$'
$settingName = '(?i)(helper|authentication|mode|type|method|scheme|enabled|file|path|dir)$'                            # credential.helper=manager: how a secret is handled, not the secret
$keyChord = '(?i)^(?:(?:ctrl|control|alt|shift|cmd|command|meta|super|win|option|opt)\+)+[^\s"'']{1,12}$'               # "key": "ctrl+s"
$cmdletWord = '^(Get|Read|Invoke|ConvertFrom|ConvertTo|Select|Join|Split|Resolve|Test|New|Import|Receive|Measure|Unprotect)-[A-Za-z]+$'      # $token = Get-Content ...: a command, not a value
$valueFlag = '^(-H|--header|-u|--user|-p|-b|--cookie)$'
$fileOption = '^(-o|--output|-T|--upload-file|-K|--config|--cookie-jar|--cacert|--capath|--cert|--key|-D|--dump-header|--trace|--trace-ascii|--output-dir|--netrc-file|-P|--directory-prefix|--append-output|--input-file|-A|--user-agent|-e|--referer|-w|--write-out|-X|--request|--proxy)$'      # options that take a value in curl and in wget alike: the next word is that value, not an address
$bareAddress = '^(?:(?:[A-Za-z0-9-]+\.)+[A-Za-z]{2,24}|(?:\d{1,3}\.){3}\d{1,3})(?::\d+)?[/?#]'                             # ntfy.sh/topic   192.168.1.5:8123/api/webhook/x
$staticFile = '\.(sh|bash|zsh|ps1|psm1|cmd|bat|py|js|mjs|cjs|ts|txt|md|html?|css|ya?ml|toml|xml|svg|png|jpe?g|gif|webp|ico|zip|tgz|gz|xz|bz2|tar|exe|msi|deb|rpm|apk|jar|whl|pdf|asc|sig|sha256|sum)$'
$codeHost = '^(raw\.githubusercontent\.com|github\.com|gitlab\.com|bitbucket\.org)$'                                       # the only hosts where a download address stays whole (no port, no other host)
$mediaType = '^[A-Za-z0-9*][\w.+*-]*(?:/[\w.+*-]+)?(?:\s*;\s*[\w-]+=[\w.-]+)*(?:\s*,\s*[A-Za-z0-9*][\w.+*-]*(?:/[\w.+*-]+)?(?:\s*;\s*[\w-]+=[\w.-]+)*)*$'
$pythonSpec = '^(?:c?python|pypy|graalpy)?[-@]?\d{1,2}(?:\.\d{1,3}){0,2}t?$'                                             # uv -p python3.12
$scopedPackage = '^@[a-z0-9][a-z0-9._-]*/[a-z0-9][a-z0-9._-]*(?:@[a-z0-9][a-z0-9._-]*)?$'                               # npx -p @scope/package@1.2.3
$plainPackage = '^[a-z][a-z0-9._-]*(?:@[a-z0-9][a-z0-9._-]*)?$'                                                         # npx -p prettier@3
$commandFlag = '^(-l?c|/c|/k|-command)$'                                                                             # bash -c "...": what follows is a command line
$printHelper = 'apiKeyHelper', 'awsCredentialExport', 'otelHeadersHelper', 'proxyAuthHelper'                            # what such a command prints is the secret
# name = value inside a text, with the quotes a shell, PowerShell or an escaped string puts around either side:
# NAME=value   $env:NAME = 'value'   --name="value"   @{ 'X-Api-Key' = 'value' }   @{ ""Name"" = ""value"" }   Name = \"value\"
# The name is found first and the value is read only under a name that sounds like a secret, so no text is read twice.
$pairHead = [regex]::new('(?<![\w.-])(?:\$env:|\$)?(?<q1>[\\]?["'']|""|)(?<dash>(?:--?)?)(?<name>[A-Za-z_][\w.-]*)\k<q1>\s*=\s*')
# The value is read from a piece cut out at its place, never by asking for a match "from here on" in the whole text:
# measured, each such call costs time in proportion to the length of the text, which adds up under many names.
$pairValue = [regex]::new('\A(?:(?<q2>[\\]?["'']|"")(?![$%{*<"''])(?<v>(?:(?!\k<q2>)[^\r\n]){1,2000})\k<q2>|(?<q2>[\\]?["'']|"")?(?![$%{*<"''])(?<v>[^\s"'';&|<>)]+))')
# "name": "value" as JSON writes it, also escaped once (\"name\":\"value\") and with single quotes
$jsonHead = [regex]::new('(?<e>[\\]?)(?<q2>["''])(?<name>[\w.-]+)\k<e>\k<q2>\s*:\s*\k<e>\k<q2>(?![$%{*<])')
function Test-Reference([string]$Value) {                 # names where the secret is kept instead of holding it: $VAR  ${VAR}  ${VAR:-}  %VAR%  $(command ...)  `command ...`
    if (-not $Value) { return $false }
    if ($Value -match $reference) { return $true }
    $rest = ($Value -replace '(?s)(\$\(|`).*$', '') -replace '\$\{(?:env:)?[A-Za-z_]\w*(?::?[-+?=])?\}|\$(?:env:)?[A-Za-z_]\w*|%[A-Za-z_]\w*%', ''
    $rest.Length -lt $Value.Length -and $rest -notmatch '[A-Za-z0-9]'
}
function Test-MediaType([string]$Value) {                 # application/vnd.github+json   application/json; charset=utf-8   text/html, */*;q=0.8
    $Value.Length -le 200 -and $Value -cmatch $mediaType -and -not ($Value -match '[A-Za-z0-9_+=-]{15}' -and (($Value -split '[^A-Za-z0-9_+=-]+') | Where-Object { Test-TokenLike $_ }))
}
function Get-CommandName([string]$Word) {                 # curl from C:\tools\curl.exe, from $(curl and from "curl -s ..."
    $name = $Word -replace '^[$(`&"''\s]+', ''
    if ($name -match '\s' -and $name -notmatch '^([A-Za-z]:)?[\\/~.]') { $name = ($name -split '\s+')[0] }
    ((($name -split '[\\/]')[-1] -replace '[;|&)"'']+$', '') -replace '\.(exe|cmd|bat|com)$', '').ToLowerInvariant()
}
function Get-CommandNear([string]$Text, [int]$Index) {    # the program a place in a text belongs to, read backwards to the last ; | & ( or quote; '?' when that is too far away to tell
    if ($Index -le 0) { return '' }
    $from = [math]::Max(0, $Index - 600)
    $cut = $Text.LastIndexOfAny($commandBreak, $Index - 1, $Index - $from)
    if ($cut -lt 0 -and $from -gt 0) { return '?' }
    foreach ($word in [regex]::Matches($Text.Substring($cut + 1, $Index - $cut - 1), '\S+')) { if ($word.Value -notmatch $commandPrefix) { return (Get-CommandName $word.Value) } }
    ''
}
# A command line is followed word by word: $State.Name is the program the next word belongs to, $State.Script says
# that a program which runs scripts (python, node, pwsh) was already given its script, or that a program which runs
# another program (docker, ssh, npm: $programRunner) has reached it, so later flags are no longer its own.
# $State.Verb = the runner's verb was seen (docker RUN); $State.Last = the word before, to tell a flag's value.
function Get-CommandState([string]$Name) { @{ Name = $Name; Script = $false; Fresh = $false; Hold = $false; Login = $false; Verb = $false; Last = '' } }
function Step-Command($State, [string]$Word) {            # before a word is read
    $State.Fresh = $false
    if ($State.Name) {
        if (($State.Name -eq 'cmd' -and $Word -match '^/[ck]$') -or ($State.Name -match '^(pwsh|powershell)$' -and $Word -match '^-(c|command)$')) { $State.Name = ''; $State.Script = $false; $State.Verb = $false }      # cmd /c PROGRAM ...
        return
    }
    if ($State.Hold) { if ($Word -match '\)') { $State.Hold = $false }; return }                                       # still inside NAME=$(command ...)
    if ($Word -match $commandPrefix) { if ($Word -match '\$\(' -and $Word -notmatch '\)') { $State.Hold = $true }; return }
    $State.Name = Get-CommandName $Word; $State.Script = $false; $State.Verb = $false; $State.Fresh = $true
}
function Close-Command($State, [string]$Word) {           # after a word was read
    if ($Word -match '[;|&]$') { $State.Name = ''; $State.Script = $false; $State.Hold = $false; $State.Login = $false; $State.Verb = $false; $State.Last = ''; return }
    if ($Word -ceq 'login') { $State.Login = $true }                                                                   # docker login -u NAME -p PASSWORD
    elseif ($State.Name -and -not $State.Fresh -and -not $State.Script) {
        $runner = $programRunner[$State.Name]
        if (-not $runner) { if ($Word -notmatch '^-') { $State.Script = $true } }
        elseif ($Word -ceq '--') { $State.Script = $true }                                                             # kubectl exec POD -- PROGRAM   npm run SCRIPT -- FLAGS
        elseif ($runner.Verb -and -not $State.Verb) { if ($Word -cmatch $runner.Verb) { $State.Verb = $true } }       # docker --config x RUN: not there yet
        elseif ($Word -notmatch '^-' -and $State.Last -cnotmatch $runner.Value -and -not ($runner.Skip -and $Word -cmatch $runner.Skip)) { $State.Script = $true }      # the image, the host, the script, the package
    }
    $State.Last = $Word
}
function Test-OwnFlag($State) { $State.Name -match $ownFlagCommand -and -not $State.Login -and -not ($State.Script -and ($State.Name -match $scriptRunner -or $programRunner.ContainsKey($State.Name))) }
function Test-OwnNear([string]$Text, [int]$Index) {       # the same question for a place in a text: the words since the last ; | & ( or quote are followed once more
    if ($Index -le 0) { return $false }
    $from = [math]::Max(0, $Index - 600)
    $cut = $Text.LastIndexOfAny($commandBreak, $Index - 1, $Index - $from)
    if ($cut -lt 0 -and $from -gt 0) { return $false }
    $state = Get-CommandState ''
    foreach ($word in [regex]::Matches($Text.Substring($cut + 1, $Index - $cut - 1), '\S+')) { Step-Command $state $word.Value; Close-Command $state $word.Value }
    Test-OwnFlag $state
}
function Test-ValueFlag([string]$Flag) { $Flag -cmatch $valueFlag -or (Test-SecretFlag $Flag) }                        # the next word is this flag's value, read as one piece
function Test-SecretLabel([string]$Label) {               # a name that says its value is a secret: MY_TOKEN, --api-key, Authorization
    ($Label -match $secretFlag -and $Label -notmatch $negatedFlag) -or ($Label.TrimStart('-', '/') -match $secretName)
}
# A value that may stay although its name sounds like a secret. $Separator ':' = written as name:value ("npm run
# token:refresh" is a name); $Tool = the program the pair belongs to, as far as it is known.
function Test-SpareValue([string]$Label, [string]$Value, [string]$Separator, [string]$Tool) {
    $bare = $Label.TrimStart('-', '/')
    $inner = if ($Value -match '^(bearer|basic|token)(\s|$)') { $Value -replace '^(bearer|basic|token)(\s+|$)', '' } else { $Value }      # Authorization = "Bearer $token"   'Bearer ' + $env:TOK
    if (-not $inner -or (($inner.Contains('$') -or $inner.Contains('%') -or $inner.Contains('`')) -and (Test-Reference $inner))) { return $true }
    if ($Value -match $softValue) { return $bare -notmatch $numberSecretName }                                        # PasswordAuthentication=no stays, PIN=1234 goes
    if ($Separator -eq ':' -and $Value -cmatch '^\s*\d+(\.\d+)?(\s+[A-Za-z]{1,12})*\s*$' -and $bare -match 'token' -and $bare -notmatch 'api[_-]?key|secret|passw') { return $true }      # "Tokens: 1200 used" is a count
    if ($Separator -eq ':' -and $Value -match '^\s*\\[(]') { return $true }                                           # "tokens: \(.context_window.total_input_tokens)": jq puts a value in there when it runs
    $file = $Value -match '^(~|\.{1,2}|[A-Za-z]:)?[\\/]' -and (Test-FilePath $Value)                                  # GOOGLE_APPLICATION_CREDENTIALS=/c/keys/sa.json
    if ($Value -cmatch '[0-9]' -or $Value.Length -ge 16) { return $file }
    if ($Separator -eq ':' -or $bare -match $settingName) { return $true }                                            # a short word without a digit: token:refresh, credential.helper=manager
    if ($bare -match '^k(ey)?$' -and ($Tool -match $sortCommand -or $Value -match $keyChord)) { return $true }          # sort --key=name   "key": "ctrl+s"
    $file
}
function Hide-Login([string]$Value) {                     # user:password as curl takes it after -u; a path (C:/x), two numbers (docker -u 1000:1000) and a reference are no login
    $login = [regex]::Match($Value, '^([^:\\/]+):(.+)$', 'Singleline')
    if (-not $login.Success) { return $Value }
    $password = $login.Groups[2].Value
    if ($password -match '^[\\/]' -or ($login.Groups[1].Value -match '^\d+$' -and $password -match '^\d+$') -or (Test-Reference $password)) { return $Value }
    $login.Groups[1].Value + ':' + $marker
}
# name = value and "name": "value" inside a text: the value goes when the name says it is a secret. After a name that
# is no secret the search goes on inside its value, so $h=@{Authorization='...'} and --data="token=..." are read too.
function Hide-Pair([string]$Text, [bool]$Json) {
    $rule = if ($Json) { $jsonHead } else { $pairHead }
    $sb = [Text.StringBuilder]::new(); $at = 0; $next = 0
    $quotes = $null; $seen = 0; $counts = @{ '"' = 0; "'" = 0; '\"' = 0; "\'" = 0 }      # the quotes of the text and how many of each kind stand before the name in hand: found once, and only when a name needs them
    foreach ($head in $rule.Matches($Text)) {
        if ($head.Index -lt $next) { continue }                                                                        # inside a value that was just read
        $from = $head.Index + $head.Length; $quoted = $true
        $name = $head.Groups['name'].Value; $label = $head.Groups['dash'].Value + $name
        if (-not (($label -match $secretFlag -and $label -notmatch $negatedFlag) -or $name -match $secretName)) { continue }      # the same test as Test-SecretLabel, written out: this line runs for every name in the text
        if ($Json) {                                                                                                   # up to the closing quote; in an unescaped text \" is part of the value
            $ends = [char[]]@($head.Groups['q2'].Value[0], [char]13, [char]10); $escaped = [bool]$head.Groups['e'].Length; $stop = $from
            while ($true) {
                $stop = $Text.IndexOfAny($ends, $stop)
                if ($stop -lt 0) { $stop = $Text.Length; break }
                if (-not $escaped -and $stop -gt $from -and $Text[$stop] -eq $ends[0] -and $Text[$stop - 1] -eq [char]92) { $stop++; continue }
                break
            }
            $length = [math]::Min($stop - $from, 4000)
            if ($escaped -and $length -gt 0 -and $Text[$from + $length - 1] -eq [char]92) { $length-- }                  # the \ of the closing \" is not part of the value
        } else {
            # A quote right behind name= need not open a value. It closes a text that began before the name when the
            # quotes of its kind before the name are odd in number, or when one stands right before the name
            # (grep "api_key=" "$FILE"); and "" behind a name outside such a text is an empty value (TOKEN="" FOO="").
            # Either way nothing is read when white space, the end or ; & | ) follows, unless a word up to the next
            # quote of that kind looks like a password (letters and digits, 8 or more): that stretch was removed
            # before this rule existed and still is. Anything else is read as before.
            $mark = if ($from + 1 -lt $Text.Length -and $Text[$from] -eq [char]92 -and $quoteMarks -contains $Text[$from + 1]) { $Text.Substring($from, 2) } elseif ($from -lt $Text.Length -and $quoteMarks -contains $Text[$from]) { [string]$Text[$from] } else { '' }
            if ($mark -and -not $head.Groups['q1'].Length) {
                if ($null -eq $quotes) { $quotes = $quoteRule.Matches($Text) }
                while ($seen -lt $quotes.Count -and $quotes[$seen].Index -lt $head.Index) { $counts[$quotes[$seen].Value]++; $seen++ }
                $inside = ($counts[$mark] % 2 -eq 1) -or ($head.Index -ge $mark.Length -and $Text[$head.Index - 1] -eq $mark[$mark.Length - 1] -and ($mark.Length -eq 1 -or $Text[$head.Index - 2] -eq [char]92))
                $behind = $from + $mark.Length
                if (-not $inside -and $mark -ceq '"' -and $behind -lt $Text.Length -and $Text[$behind] -eq '"') { $inside = $true; $behind++ }      # an empty value
                if ($inside -and ($behind -ge $Text.Length -or [char]::IsWhiteSpace($Text[$behind]) -or $valueEnds -contains $Text[$behind])) {
                    $stop = if ($behind -lt $Text.Length) { $Text.IndexOf($mark, $behind, [StringComparison]::Ordinal) } else { -1 }
                    $between = if ($stop -gt $behind -and $stop - $behind -le 2000) { $Text.Substring($behind, $stop - $behind) } else { '' }
                    if ($between -match '[\r\n]' -or $between -cnotmatch $mixedWord) { continue }
                }
            }
            $window = 2400                                                                                             # a quoted value is read up to 2000 characters; an unquoted one may run on, then the piece grows
            do {
                $piece = $Text.Substring($from, [math]::Min($Text.Length - $from, $window))
                $found = $pairValue.Match($piece)
                $whole = -not $found.Success -or $found.Length -lt $piece.Length -or $from + $piece.Length -ge $Text.Length
                $window *= 8
            } until ($whole)
            if (-not $found.Success) { continue }
            $from += $found.Groups['v'].Index; $length = $found.Groups['v'].Length; $quoted = [bool]$found.Groups['q2'].Length
        }
        if ($length -le 0) { continue }
        $value = $Text.Substring($from, $length); $next = $from + $length
        $tool = if ($label -match '^-*k(ey)?$') { Get-CommandNear $Text $head.Index } else { '' }
        if (Test-SpareValue -Label $label -Value $value -Separator '' -Tool $tool) { continue }
        if (-not $quoted -and $head.Value.StartsWith('$') -and $value -cmatch $cmdletWord) { continue }                  # $token = Get-Content ...
        [void]$sb.Append($Text, $at, $from - $at).Append($marker); $at = $from + $length
    }
    [void]$sb.Append($Text, $at, $Text.Length - $at)
    $sb.ToString()
}
# Secrets inside a longer text, where everything else must stay as it is (also permission rules and prompts: an
# "always allow" rule holds the command as it was typed). After "name:" a short value without a digit is a word,
# not a secret ("npm run token:refresh", "a password: refuse"), and a count is no secret ("Tokens: 1200").
function Hide-InText([string]$Text) {
    $t = $Text      # each rule is tried only on a text that holds what the rule needs; most texts hold none of it
    if ($t.Contains('://') -and $t.Contains('@')) { $t = [regex]::Replace($t, '(://)([^/\s"'']*)@', { param($found) if ($found.Groups[2].Value -cmatch $plainUser) { $found.Value } else { $found.Groups[1].Value + $marker + '@' } }) }      # user:password@ in an address, up to the last @
    if ($t.Contains('=') -and ($t.Contains('?') -or $t.Contains('&'))) { $t = [regex]::Replace($t, '([?&][\w.-]*(?:token|key|secret|sig|signature|passw\w*|pwd|auth(?!or(?:s|[._-]?(?:id|name|email))?=)|pat(?!h)|code|access)[\w.-]*=)(?![$%{*<])[^&#\s"'']+', "`${1}$marker", 'IgnoreCase') }      # not ?path=  &author=
    $colon = $t.Contains(':')
    if ($colon -and $t.IndexOf('authorization', [StringComparison]::OrdinalIgnoreCase) -ge 0) { $t = [regex]::Replace($t, '(authorization\s*:(?>\s*))(?!(?:(?:bearer|token|basic)\s+)?[$%{<])[^"''\r\n]+', "`${1}$marker", 'IgnoreCase') }      # (?>..): the space is not given back, or "Bearer $VAR" would be taken after all
    if ($colon -and $t -match 'api[_-]?key|token|secret|password') {
        $t = [regex]::Replace($t, '((?<![\w-])[\w-]*(?:api[_-]?key|token|secret|password)[\w-]*\s*:\s*)(?![$%{*<\s]|\\[(])([^\s"'';,)]+)', {
                param($found) $value = $found.Groups[2].Value
                $count = $value -match '^\d+(\.\d+)?$' -and $found.Groups[1].Value -match 'token' -and $found.Groups[1].Value -notmatch 'api[_-]?key|secret|password'
                if (-not $count -and ($value -cmatch '[0-9]' -or $value.Length -ge 16)) { $found.Groups[1].Value + $marker } else { $found.Value } }, 'IgnoreCase')      # X-Api-Key: value
    }
    if ($t.Contains('-u')) {
        $t = [regex]::Replace($t, '((?:\s-u|--user)[=\s]+["'']?)([^\s"'']+)', {
                param($found) $value = $found.Groups[2].Value
                if (-not $value.Contains(':') -or $value -match '^[^:]+:[$%{<]') { return $found.Value }
                $clean = Hide-Login $value
                if ($clean -ceq $value) { return $found.Value }
                $tool = Get-CommandNear $t $found.Index
                $own = $tool -match $ownFlagCommand -and $tool -notmatch $scriptRunner -and (-not $programRunner.ContainsKey($tool) -or (Test-OwnNear $t $found.Index))
                if ($own) { $found.Value } else { $found.Groups[1].Value + $clean } })      # curl -u user:password, docker run IMAGE curl -u user:password; not docker run -u node:node IMAGE, git push -u origin main:main
    }
    if ($t.Contains('-p')) {
        $t = [regex]::Replace($t, '(?<![\w-])(-p)(\s*)(["'']?)(?![-$%{<\s"''])([^\s"'';&|)]+)', {
                param($found) $tool = Get-CommandNear $t $found.Index
                if ($tool -match $(if ($found.Groups[2].Length) { $spacedPassword } else { $joinedPassword })) { '-p' + $found.Groups[2].Value + $found.Groups[3].Value + $marker } else { $found.Value } })      # mysql -pPASSWORD   sshpass -p PASSWORD
    }
    if ($t.Contains('=')) { $t = Hide-Pair $t $false }                                                                 # NAME=value   $env:NAME = 'value'   --name="value"   @{ Authorization = 'Bearer ...' }
    if ($colon -and $t.IndexOfAny($quoteMarks) -ge 0) { $t = Hide-Pair $t $true }                                      # "name": "value"   \"name\":\"value\"
    if ($t.IndexOf('bearer', [StringComparison]::OrdinalIgnoreCase) -ge 0) { $t = [regex]::Replace($t, '(bearer\s+)(?![$%{<])[A-Za-z0-9._~+/=-]{20,}', "`${1}$marker", 'IgnoreCase') }
    if ($t.IndexOf('basic', [StringComparison]::OrdinalIgnoreCase) -ge 0) { $t = [regex]::Replace($t, '(basic\s+)(?![$%{<])(?=[A-Za-z+/]*[0-9=])[A-Za-z0-9+/=]{8,}', "`${1}$marker", 'IgnoreCase') }      # Basic <base64>, not "basic authentication"
    if ($tokenRule.IsMatch($t)) { $t = $tokenRule.Replace($t, { param($found) if ($found.Value.StartsWith('sk-') -and $found.Value -cnotmatch '[0-9]') { $found.Value } else { $marker } }) }
    $t
}
function Hide-Echo([string]$Text) {                       # a key helper that prints a fixed text prints the key itself:  cmd /c echo VALUE.  Not: a reference, an expression in brackets (Write-Output (Get-Secret ...), ($x), ([type]...)), "@echo off"
    [regex]::Replace($Text, '(?<![\w.-])((?:echo|printf|write-output|write-host)\s+["'']?)(?![-$%<"''\s]|\((?:[A-Za-z]+-[A-Za-z]+[\s)]|[$\[(])|(?:on|off)(?![^\s"'';&|<>]))([^"''\s;&|<>]+)', "`${1}$marker", 'IgnoreCase')
}
# The words of a command line as a shell splits them: at white space outside quotes; a quote that is never closed runs
# to the end. One pattern finds them; a loop over every character took a third of a second for a 20 kB text.
$wordRule = [regex]::new('(?>[^\s\x1C-\x1F"'']+|"[^"]*(?:"|\z)|''[^'']*(?:''|\z))+')
$tokenRule = [regex]::new($tokenShape)
$wordPiece = [regex]::new('[^"'']+|"[^"]*(?:"|\z)|''[^'']*(?:''|\z)')
$quotedPiece = [regex]::new('"([^"]*)(?:"|\z)|''([^'']*)(?:''|\z)')
$quoteMarks = [char[]]@('"', "'")
$quoteRule = [regex]::new('\\?["'']')                                                                                   # a quote as written, with the \ that escapes it
$valueEnds = [char[]]@(';', '&', '|', ')')
$mixedWord = '(?<!\S)(?=\S*[0-9])(?=\S*[A-Za-z])[^\s$%]\S{7,}'                                                          # a word of 8 or more characters with a letter and a digit in it that is no $VAR
$wordMarks = [char[]]@('=', ':', '/', '?', '#', ' ', "`t", "`r", "`n")                                                  # without one of these a word holds no pair, no address and no text of its own
$deepMarks = [char[]]@('=', ':', '/', '?', '#', '-')
$pairMarks = [char[]]@('=', ':')
$cutRule = [regex]::new('^(.+?)([;|&)]+)$')
$pairWordRule = [regex]::new('^((?:\$env:|\$)?((?:--?|/)?[A-Za-z_][\w.-]*)([=:]))(.+)$')
$strictPairRule = [regex]::new('^((?:--?|/)?[A-Za-z_][\w.-]*[=:])(.+)$')
$runnerWord = '(^|[\\/])(npx|pnpx|bunx|pnpm|yarn|npm|uvx|pipx)(\.(cmd|exe))?$'
function Split-Word([string]$Text) {                      # words of a command line; quotes are dropped
    $words = [Collections.Generic.List[string]]::new()
    foreach ($found in $wordRule.Matches($Text)) { if ($found.Value.IndexOfAny($quoteMarks) -lt 0) { $words.Add($found.Value) } else { $words.Add($quotedPiece.Replace($found.Value, '$1$2')) } }
    , $words.ToArray()
}
function Get-WordSpan([string]$Text) { , $wordRule.Matches($Text) }      # the same words with their place in the text: Index, Length, Value = the word as written, quotes included
function Get-RawOffset([string]$Raw, [int]$Index) {       # where the character at $Index of a word without its quotes sits in the word as written
    $seen = 0
    foreach ($piece in $wordPiece.Matches($Raw)) {
        $text = $piece.Value; $inner = $text.Length; $shift = 0
        if ($text[0] -eq '"' -or $text[0] -eq "'") { $shift = 1; $inner--; if ($text.Length -gt 1 -and $text[$text.Length - 1] -eq $text[0]) { $inner-- } }
        if ($Index -lt $seen + $inner) { return $piece.Index + $shift + ($Index - $seen) }
        $seen += $inner
    }
    -1
}
function Hide-Header([string]$Text, [bool]$Loose) {       # "Name: value": kept only for a harmless header or a reference. $Loose = in a hook's command, where a word that is no header stays as it is
    $h = [regex]::Match($Text, '^([\w-]+)\s*:\s*(.*)$', 'Singleline')
    if (-not $h.Success) { return $(if ($Loose) { $Text } else { $marker }) }
    $name = $h.Groups[1].Value; $value = $h.Groups[2].Value
    if ($Loose -and $value -match '^([\\/]|$)') { return $Text }                                                       # C:\path   tcp://host: no header
    if ($value -match '^((bearer|token|basic)\s+)?(\$\{[A-Za-z_]\w*\}|\$[A-Za-z_]\w*|%\w+%)$') { return $Text }
    if ($Loose -and (Test-Reference ($value -replace '^(bearer|token|basic)\s+', ''))) { return $Text }                # Bearer $(cat ~/.tok)
    if ($name.ToLowerInvariant() -in $safeHeaders) {
        if ((Test-MediaType $value) -or (Test-Harmless $value)) { return $Text }
        if ($Loose -and -not ($value -match '[A-Za-z0-9_+=/-]{15}' -and (($value -split '[^A-Za-z0-9_+=/-]+') | Where-Object { Test-TokenLike $_ }))) { return $Text }      # User-Agent: Mozilla/5.0 (Windows NT 10.0)
    }
    $name + ': ' + $marker
}
function Test-SecretFlag([string]$Flag) { $Flag -match '^(--?|/)[A-Za-z]' -and $Flag -notmatch '[=:]' -and $Flag -notmatch $negatedFlag -and $Flag -match $secretFlag }      # --token, the word before a value
# One word of an MCP server's command line. Kept only when it is provably harmless; $Previous is the word before it.
# $Package = the -p before it is a package runner's own option (npx -p prettier@3).
function Hide-Word([string]$Word, [string]$Previous, [bool]$Package, [int]$Depth) {
    if (-not $Word -or $Word -match $plainValue -or $Word -match $reference) { return $Word }
    if ($Previous -cmatch '^(-H|--header)$') { return (Hide-Header $Word $false) }
    if (Test-SecretFlag $Previous) { return $marker }                                                                                   # --token VALUE
    if ($Previous -cmatch '^(-u|--user)$' -and -not (Test-PathLike $Word) -and $Word -notmatch '^\d+:\d+$') { $login = [regex]::Match($Word, '^([^:]+):(.+)$'); if ($login.Success -and $login.Groups[2].Value -notmatch $reference) { return $login.Groups[1].Value + ':' + $marker } }      # not python -u C:/x.py, docker -u 1000:1000
    if ($Previous -ceq '-p' -and $Word -notmatch '^[\d:.]+$' -and -not (Test-PathLike $Word)) {                                          # -p is a port or a password: a number or a path stays; so do a Python version and a package name where one belongs
        $named = $Word -cmatch $pythonSpec -or (($Word -cmatch $scopedPackage -or ($Package -and $Word -cmatch $plainPackage)) -and (Test-PlainWord $Word))
        if (-not $named) { return $marker }
    }
    if ($Word -match '^[a-z][a-z0-9+.-]*://') { return (Hide-Address $Word) }
    $pair = $strictPairRule.Match($Word)                                                                                                # --flag=value   /flag:value   NAME=value
    if ($pair.Success -and $Word -notmatch '^[A-Za-z]:[\\/]') {
        $name = $pair.Groups[1].Value; $bare = $name.TrimEnd('=', ':').TrimStart('-', '/')
        if ($bare -match '^(H|header)$') { return $name + (Hide-Header $pair.Groups[2].Value $false) }
        if ($name -match $secretFlag -or $bare -match $secretName) { return $(if ($pair.Groups[2].Value -match $reference) { $Word } else { $name + $marker }) }
        if ($Depth -ge 8) { return $name + $marker }                                                                                    # a=b=c=...: too deep to prove anything
        return $name + (Hide-Word -Word $pair.Groups[2].Value -Previous '' -Package $false -Depth ($Depth + 1))
    }
    if ($Word -match '^(--?|/)[A-Za-z][\w-]*$') { return $(if (Test-PlainWord $Word.TrimStart('-', '/')) { $Word } else { $marker }) }   # a flag; not -p<a generated password> written as one word
    if (Test-PathLike $Word) {
        if ($Word -match '\s' -and -not (Test-SpacedPath $Word)) { return $marker }                                                     # a program with arguments, read as one value: nothing in it is proven
        return ((($Word -split '([\\/])') | ForEach-Object { if ($_.Length -ge 15 -and (Test-TokenLike $_)) { $marker } else { $_ } }) -join '')      # no token of a known shape is shorter than 15
    }
    if (Test-PlainWord $Word) { return $Word }
    $marker
}
# A whole command line written as one text, read word by word; when no word changes the text comes back as it was.
# $Sure = it is known to be a command line (a server's "command", the text after bash -c). Otherwise only a text that
# starts with a path is one (a program with its arguments); anything else is read as one value, as before: several
# plain words in a row may be a pass phrase, and --header=Name: value is one flag with its value.
function Hide-Line([string]$Text, [string]$Previous, [bool]$Sure) {
    $words = Split-Word $Text
    if (-not $Sure -and -not ($words.Count -and (Test-PathLike $words[0]))) { return (Hide-Word -Word $Text -Previous $Previous -Package $false -Depth 0) }
    $last = $Previous; $changed = $false; $zone = $false; $known = @{}
    $joined = $words.Count -and (Get-CommandName $words[0]) -match $joinedPassword                                     # mysql -pPASSWORD
    $clean = foreach ($word in $words) {
        $flagBefore = $last.Length -gt 1 -and ($last[0] -eq '-' -or $last[0] -eq '/') -and ($last -cmatch $valueFlag -or ($last -notmatch '[=:]' -and $last -match $secretFlag -and $last -notmatch $negatedFlag))
        $new = if ($joined -and $word -cmatch '^-p.+') { '-p' + $marker }
        elseif (-not $flagBefore -and $word.Length -le 13 -and ($word -cmatch '^[A-Za-z0-9]{1,12}$' -or $word -cmatch '^--?[A-Za-z][\w-]*$')) { $word }      # a short plain word or a short flag, not a flag's value: nothing to prove
        else {
            $case = "$($zone -and $last -ceq '-p')|$last|$word"                                                         # the same word after the same word reads the same
            if (-not $known.ContainsKey($case)) { $known[$case] = Hide-Word -Word $word -Previous $last -Package ($zone -and $last -ceq '-p') -Depth 0 }
            $known[$case]
        }
        if ($new -cne $word) { $changed = $true }
        if ($word.Length -le 260 -and $word -match $runnerWord) { $zone = $true } elseif ($zone -and $word[0] -ne '-' -and $last -cnotmatch '^(-p|--package|-c|--call)$') { $zone = $false }
        $last = $word; $new
    }
    if ($changed) { @($clean) -join ' ' } else { $Text }
}
# An env value made of flags: --max-old-space-size=4096 --no-warnings   -Xmx4g -Dfile.encoding=UTF-8   code --wait.
# Flags, each with at most one value, after at most one program name, and every word provably harmless.
function Test-FlagLine([string]$Value) {
    $words = Split-Word $Value
    if (-not ($words | Where-Object { $_ -match '^--?[A-Za-z]' })) { return $false }
    for ($i = 1; $i -lt $words.Count; $i++) { if ($words[$i] -notmatch '^--?[A-Za-z]' -and $words[$i - 1] -notmatch '^--?[A-Za-z]') { return $false } }
    (Hide-Line -Text $Value -Previous '' -Sure $true) -ceq $Value
}
# One word of a hook's command line. Here everything stays unless it sits where a secret sits: after -H, after a
# flag such as --token, behind NAME= under a secret-sounding name, or in an address. $State says which program the
# word belongs to: -u, -p and -H are left alone after a program whose own flags they are (python -u, mkdir -p,
# grep -H), and an address without a scheme is looked for only after curl and its kind.
function Hide-CommandWord([string]$Word, [string]$Previous, $State, [int]$Depth) {
    if (-not $Word -or $Word -match $plainValue -or $Word -match $reference) { return $Word }
    $flagBefore = $Previous.Length -gt 1 -and ($Previous[0] -eq '-' -or $Previous[0] -eq '/')                                          # only then can the word be a flag's value
    $own = $flagBefore -and (Test-OwnFlag $State); $net = $State.Name -match $netCommand
    if ($flagBefore -and -not $own -and $Previous -cmatch '^(-H|--header)$') { return (Hide-Header $Word $true) }
    $tail = ''; $core = $Word; $end = $Word[$Word.Length - 1]
    if ($end -eq ';' -or $end -eq '|' -or $end -eq '&' -or $end -eq ')') {                                                             # a word may end a command:  VALUE;   VALUE)
        $cut = $cutRule.Match($Word)
        if ($cut.Success) { $core = $cut.Groups[1].Value; $tail = $cut.Groups[2].Value }
    }
    if (($core.Contains('$') -or $core.Contains('%') -or $core.Contains('`')) -and (Test-Reference $core)) { return $Word }             # $(cat ~/.tok)   ${TOKEN:-}
    if ($core.Length -gt 2 -and $core[0] -eq '-' -and $core[1] -ceq 'p' -and $State.Name -match $joinedPassword -and -not (Test-Reference $core.Substring(2))) { return '-p' + $marker + $tail }      # mysql -pPASSWORD
    if ($flagBefore) {
        if (-not $own -and ($Previous -cmatch '^(-u|--user)$' -or ($Previous -ceq '-a' -and $State.Name -match '^(http|https|xh)$'))) { $login = Hide-Login $core; if ($login -cne $core) { return $login + $tail } }      # curl -u user:password   http -a user:password
        if ($net -and $Previous -cmatch '^(-b|--cookie)$' -and $core.Contains('=')) { return ([regex]::Replace($core, '=([^;]+)', { param($found) if (Test-Reference $found.Groups[1].Value) { $found.Value } else { '=' + $marker } })) + $tail }      # curl -b session=VALUE
        if ($core[0] -ne '-' -and (Test-SecretFlag $Previous) -and -not (Test-PathLike $core) -and -not ($Previous -match '^--?key$' -and $State.Name -match $sortCommand)) { return $marker + $tail }      # --token VALUE   (a path to a key file stays)
        if (-not $own -and $Previous -ceq '-p' -and $core[0] -ne '-') {                                                                 # not: mkdir -p dir, tsc -p file.json, -p 8080:80
            if ($State.Login -or $State.Name -match $spacedPassword -or ($core.Length -ge 8 -and $core -cmatch '[0-9]' -and $core -cmatch '[A-Za-z]' -and $core -notmatch '[\\/]|\.[A-Za-z]{1,5}$|^[\w.-]+:\d+$')) { return $marker + $tail }
        }
    }
    $address = $core.Contains('://')
    if ($address -and $core -match '^[a-z][a-z0-9+.-]*://') { return (Hide-HookAddress $core) + $tail }
    # an address without a scheme; not the file that wget -O names (out.tar/readme.txt; curl's -O takes no value)
    if ($net -and -not $State.Fresh -and $Previous -cnotmatch $fileOption -and -not ($Previous -ceq '-O' -and $State.Name -eq 'wget') -and $core -match $bareAddress) { return (Hide-HookAddress ('http://' + $core)).Substring(7) + $tail }      # curl -d done ntfy.sh/TOPIC
    $pair = if ($core.IndexOfAny($pairMarks) -gt 0) { $pairWordRule.Match($core) } else { [Text.RegularExpressions.Match]::Empty }
    if ($pair.Success -and $core -notmatch '^[A-Za-z]:[\\/]') {
        $name = $pair.Groups[1].Value; $flag = $pair.Groups[2].Value; $value = $pair.Groups[4].Value; $bare = $flag.TrimStart('-', '/')
        if ($bare -cmatch '^(H|header)$') { return $name + (Hide-Header $value $true) + $tail }
        if (($flag -match $secretFlag -and $flag -notmatch $negatedFlag) -or $bare -match $secretName) {                                 # the same test as Test-SecretLabel, written out
            return $(if (Test-SpareValue -Label $flag -Value $value -Separator $pair.Groups[3].Value -Tool $State.Name) { $Word } else { $name + $marker + $tail })
        }
        if ($net -and $value.Length -ge 15 -and (Test-TokenLike $value)) { return $name + $marker + $tail }                             # curl --form-string user=<a generated key>
        if ($Depth -ge 6 -or $value.IndexOfAny($wordMarks) -lt 0) { return $Word }                                                      # nothing left to read in the value; a=b=c=... is read by the text pass that follows, at any depth
        if ($Depth -lt 3 -and $value -match '\s') { return $name + (Hide-CommandPart -Text $value -Depth ($Depth + 1)) + $tail }         # --data="token=... x=1"   NOTE="... --token ...": a text of its own
        return $name + (Hide-CommandWord -Word $value -Previous '' -State $State -Depth ($Depth + 1)) + $tail
    }
    if (-not $address) { return $Word }
    ([regex]::Replace($core, '[a-z][a-z0-9+.-]*://[^\s"''<>|;)}\],]+', { param($found) Hide-HookAddress $found.Value }, 'IgnoreCase')) + $tail
}
# A hook's command written as one text: only the secret part of a word is replaced; quotes, spacing and every other
# character stay where they are, so a command that holds no secret comes back byte for byte. A quoted word with
# spaces in it is a command line or a text of its own (bash -c "...", pwsh -Command "...") and is read the same way.
function Hide-CommandPart([string]$Text, [int]$Depth) {
    $sb = [Text.StringBuilder]::new(); $at = 0; $previous = ''; $state = Get-CommandState ''
    foreach ($word in (Get-WordSpan $Text)) {
        $raw = $word.Value; $quoted = $raw.IndexOfAny($quoteMarks) -ge 0
        $old = if ($quoted) { $quotedPiece.Replace($raw, '$1$2') } else { $raw }
        if (-not $old) { $previous = ''; continue }
        $first = $old[0]; $last = $old[$old.Length - 1]; $dash = $first -eq '-' -or $first -eq '/'
        if (-not $state.Name -or $state.Fresh -or ($dash -and ($state.Name -eq 'cmd' -or $state.Name -eq 'pwsh' -or $state.Name -eq 'powershell'))) { Step-Command $state $old }
        $spaced = $quoted -and $old -match '\s'
        $flagBefore = $previous.Length -gt 1 -and ($previous[0] -eq '-' -or $previous[0] -eq '/')
        # Short cuts, so that a long command is read in milliseconds: a word without = : / ? # is no pair and no address,
        # so it can only be a flag's value; and a quoted text without any of these and without a flag holds nothing to read.
        $new = if (-not $spaced -and $old.IndexOfAny($wordMarks) -lt 0 -and ($first -eq '-' -or -not $flagBefore)) { $old }
        elseif ($spaced -and -not $flagBefore -and $old.IndexOfAny($deepMarks) -lt 0) { $old }
        elseif ($raw[0] -eq '(' -and (Test-SecretFlag $previous)) { $old }                                             # -Credential (Get-Credential): an expression that is not in quotes is no value
        elseif ($spaced -and $Depth -lt 3 -and -not (Test-ValueFlag $previous) -and -not $pairWordRule.IsMatch($old) -and $old -notmatch '^[a-z][a-z0-9+.-]*://' -and -not ($state.Name -match $netCommand -and $old -match $bareAddress)) { Hide-CommandPart -Text $old -Depth ($Depth + 1) }      # not --header="Name: value", PASSWORD="two words", "https://host/a b": each is one word
        else { Hide-CommandWord -Word $old -Previous $previous -State $state -Depth $Depth }
        if ($last -eq ';' -or $last -eq '|' -or $last -eq '&' -or -not $state.Script -or $old -ceq 'login') { Close-Command $state $old }      # until the program's own flags are over every word counts: a flag may take the next word as its value
        $previous = if ($last -eq ';' -or $last -eq '|' -or $last -eq '&') { '' } else { $old }
        if ($new -ceq $old) { continue }
        $lead = 0
        while ($lead -lt $old.Length -and $lead -lt $new.Length -and $old[$lead] -ceq $new[$lead]) { $lead++ }
        $trail = 0
        while ($trail -lt ($old.Length - $lead) -and $trail -lt ($new.Length - $lead) -and $old[$old.Length - 1 - $trail] -ceq $new[$new.Length - 1 - $trail]) { $trail++ }
        $gone = $old.Length - $lead - $trail
        $newRaw = $new
        if ($gone -gt 0) {                                                                                             # only the part that changed is replaced in the word as written, so its quotes stay
            $from = if ($quoted) { Get-RawOffset $raw $lead } else { $lead }
            $to = if ($quoted) { Get-RawOffset $raw ($lead + $gone - 1) } else { $lead + $gone - 1 }
            if ($from -ge 0 -and $to - $from + 1 -eq $gone) { $newRaw = $raw.Substring(0, $from) + $new.Substring($lead, $new.Length - $lead - $trail) + $raw.Substring($to + 1) }
        }
        [void]$sb.Append($Text, $at, $word.Index - $at).Append($newRaw); $at = $word.Index + $word.Length
    }
    [void]$sb.Append($Text, $at, $Text.Length - $at)
    $sb.ToString()
}
function Hide-CommandText([string]$Text) { Hide-InText (Hide-CommandPart $Text 0) }
# env / header lists: everything goes unless it is provably harmless.
function Hide-ValueBag($Bag, [string]$Path, $Removed, [bool]$Headers) {
    foreach ($key in @($Bag.Keys)) {
        $value = $Bag[$key]; $here = "$Path.$key"
        if ($value -is [string]) {
            if (-not $value) { continue }
            $keep = if ($Headers) { (Hide-Header "${key}: $value" $false) -ceq "${key}: $value" }
            elseif ($value -match $reference) { $true }
            elseif ($value -match $plainValue) { [string]$key -notmatch $numberSecretName }
            elseif ([string]$key -match $secretName) { $false }
            elseif (Test-Harmless $value) { $true }
            else { Test-FlagLine $value }                                                                              # NODE_OPTIONS=--max-old-space-size=4096 --no-warnings   EDITOR=code --wait
            if (-not $keep) { $Bag[$key] = $marker; $Removed.Add($here) }
        }
        elseif ($value -is [Collections.IDictionary]) { Hide-ValueBag -Bag $value -Path $here -Removed $Removed -Headers $Headers }
        elseif ($value -is [Collections.IList]) { for ($i = 0; $i -lt $value.Count; $i++) { if ($value[$i] -is [string] -and $value[$i] -and -not (Test-Harmless $value[$i])) { $value[$i] = $marker; $Removed.Add("$here[$i]") } } }
        elseif ($null -ne $value -and $value -isnot [bool] -and [string]$key -match $numberSecretName) { $Bag[$key] = $marker; $Removed.Add($here) }      # "PIN": 123456
    }
}
# Strict = an MCP server (provably harmless only); otherwise a hook's arguments. $Tool = the program the list belongs
# to (its "command"); $Kind 'headers' = a pair in the list is read as a header.
function Hide-ArgList($List, [string]$Path, $Removed, [bool]$Strict, [string]$Tool, [string]$Kind) {
    $previous = ''; $zone = $Strict -and $Tool -match $runnerWord
    $state = Get-CommandState $(if ($Tool) { $Tool } else { '?' })
    for ($i = 0; $i -lt $List.Count; $i++) {
        $item = $List[$i]
        if ($item -isnot [string]) {
            if ($Strict -and $item -is [Collections.IDictionary]) { Hide-McpEntry -Entry $item -Path "$Path[$i]" -Removed $Removed -Kind $Kind }
            elseif ($Strict -and $item -is [Collections.IList]) { Hide-ArgList -List $item -Path "$Path[$i]" -Removed $Removed -Strict $true -Tool '' -Kind $Kind }
            elseif ($item -is [Collections.IDictionary] -or $item -is [Collections.IList]) { Hide-Node -Node $item -Path "$Path[$i]" -Removed $Removed }
            $previous = ''; continue
        }
        if ($Strict) {
            $new = if ($previous -cmatch '^(-H|--header)$') { Hide-Header $item $false }
            elseif ($Tool -match $joinedPassword -and $item -cmatch '^-p.+') { '-p' + $marker }                         # mysql -pPASSWORD
            elseif ($item -notmatch '\s' -or (Test-ValueFlag $previous)) { Hide-Word -Word $item -Previous $previous -Package ($zone -and $previous -ceq '-p') -Depth 0 }
            elseif (Test-Harmless $item) { $item }                                                                     # one path with spaces in it
            else { Hide-Line -Text $item -Previous $previous -Sure ($previous -match $commandFlag) }
            if ($item.Length -le 260 -and $item -match $runnerWord) { $zone = $true } elseif ($zone -and $item -notmatch '^-' -and $previous -cnotmatch '^(-p|--package|-c|--call)$') { $zone = $false }
        } else {
            Step-Command $state $item
            $new = if ($item -match '\s' -and -not (Test-ValueFlag $previous)) { Hide-CommandText $item } else { Hide-InText (Hide-CommandWord -Word $item -Previous $previous -State $state -Depth 0) }
            Close-Command $state $item
        }
        if ($new -cne $item) { $List[$i] = $new; $Removed.Add("$Path[$i]") }
        $previous = $item
    }
}
# One MCP server definition: every text in it is kept only when it is provably harmless.
function Hide-McpEntry($Entry, [string]$Path, $Removed, [string]$Kind) {
    if ($Entry.Contains('name') -and $Entry.Contains('value') -and $Entry['name'] -is [string] -and $Entry['value'] -is [string] -and $Entry['value'] -and $Entry['value'] -cne $marker) {      # { "name": "X-Api-Key", "value": "..." } is read like the same pair in an env / header list
        $bag = [ordered]@{ ($Entry['name']) = $Entry['value'] }
        Hide-ValueBag -Bag $bag -Path $Path -Removed ([Collections.Generic.List[string]]::new()) -Headers ($Kind -eq 'headers')
        if ($bag[0] -cne $Entry['value']) { $Entry['value'] = $marker; $Removed.Add("$Path.value") }
    }
    $tool = if ($Entry.Contains('command') -and $Entry['command'] -is [string]) { Get-CommandName $Entry['command'] } else { '' }
    foreach ($key in @($Entry.Keys)) {
        $value = $Entry[$key]; $here = "$Path.$key"
        if ($value -is [Collections.IDictionary]) {
            if ([string]$key -match $valueBag) { Hide-ValueBag -Bag $value -Path $here -Removed $Removed -Headers $false }
            elseif ([string]$key -match $headerBag) { Hide-ValueBag -Bag $value -Path $here -Removed $Removed -Headers $true }
            else { Hide-McpEntry -Entry $value -Path $here -Removed $Removed -Kind '' }
        }
        elseif ($value -is [Collections.IList]) { Hide-ArgList -List $value -Path $here -Removed $Removed -Strict $true -Tool $tool -Kind $(if ([string]$key -match $headerBag) { 'headers' } else { '' }) }
        elseif ($value -is [string] -and $value -and $value -cne $marker) {
            $new = if ([string]$key -match $secretName -and $value -notmatch $reference) { $marker } elseif (Test-Harmless $value) { $value } elseif ([string]$key -ceq 'command') { Hide-Line -Text $value -Previous '' -Sure $true } else { Hide-Word -Word $value -Previous '' -Package $false -Depth 0 }
            if ($new -cne $value) { $Entry[$key] = $new; $Removed.Add($here) }
        }
        elseif ($null -ne $value -and $value -isnot [bool] -and [string]$key -match $numberSecretName) { $Entry[$key] = $marker; $Removed.Add($here) }
    }
}
# Settings and plugin lists: the structure stays; secrets go by the name they sit under and by their shape inside a
# text. What kind of text it is decides how it is read: a command, a permission rule or prompt, or any other text.
function Hide-Node($Node, [string]$Path, $Removed) {
    if ($Node -is [Collections.IDictionary]) {
        if ($Node.Contains('name') -and $Node.Contains('value') -and $Node['name'] -is [string] -and $Node['value'] -is [string] -and $Node['value'] -and
            ([string]$Node['name'] -match $secretName) -and $Node['value'] -notmatch $reference -and $Node['value'] -cne $marker) { $Node['value'] = $marker; $Removed.Add("$Path.value") }      # { "name": "X-Api-Key", "value": "..." }
        $inHooks = $Path -match '(^|\.)hooks(\.|\[|$)'
        foreach ($key in @($Node.Keys)) {
            $value = $Node[$key]; $here = if ($Path) { "$Path.$key" } else { [string]$key }
            if ($value -is [Collections.IDictionary]) {
                if ([string]$key -match $valueBag) { Hide-ValueBag -Bag $value -Path $here -Removed $Removed -Headers $false }
                elseif ([string]$key -match $headerBag) { Hide-ValueBag -Bag $value -Path $here -Removed $Removed -Headers $true }
                elseif ([string]$key -ceq 'mcpServers') { foreach ($server in @($value.Keys)) { if ($value[$server] -is [Collections.IDictionary]) { Hide-McpEntry -Entry $value[$server] -Path "$here.$server" -Removed $Removed -Kind '' } } }
                else { Hide-Node -Node $value -Path $here -Removed $Removed }
            }
            elseif ($value -is [Collections.IList]) {
                if ([string]$key -match '^(args|argv|arguments)$') { Hide-ArgList -List $value -Path $here -Removed $Removed -Strict $false -Tool $(if ($Node.Contains('command') -and $Node['command'] -is [string]) { Get-CommandName $Node['command'] } else { '' }) -Kind '' } else { Hide-Node -Node $value -Path $here -Removed $Removed }
            }
            elseif ($value -is [string] -and $value) {
                $new = if ([string]$key -cin $printHelper) { Hide-Echo (Hide-CommandText $value) }
                elseif ([string]$key -cin $helperKeys -or [string]$key -ceq 'command') { Hide-CommandText $value }
                elseif ([string]$key -match $secretName -and $value -notmatch $reference -and $value -notmatch $plainValue) { $marker }
                elseif ($inHooks -and [string]$key -ceq 'url') { Hide-HookAddress $value }
                else { Hide-InText $value }
                if ($new -cne $value) { $Node[$key] = $new; $Removed.Add($here) }
            }
            elseif ($null -ne $value -and $value -isnot [bool] -and [string]$key -match $numberSecretName) { $Node[$key] = $marker; $Removed.Add($here) }
        }
    }
    elseif ($Node -is [Collections.IList]) {
        for ($i = 0; $i -lt $Node.Count; $i++) {
            if ($Node[$i] -is [string]) { $new = Hide-InText $Node[$i]; if ($new -cne $Node[$i]) { $Node[$i] = $new; $Removed.Add("$Path[$i]") } }
            else { Hide-Node -Node $Node[$i] -Path "$Path[$i]" -Removed $Removed }
        }
    }
}
function Copy-Deep($Node) { if ($null -eq $Node) { return $null }; ($Node | ConvertTo-Json -Depth 64 -Compress) | ConvertFrom-Json -AsHashtable }
function Get-Json($Node) { if ($null -eq $Node) { 'null' } else { $Node | ConvertTo-Json -Depth 64 -Compress } }
# Restore: a marker gives way to the value this PC already has, but only where that value, cleaned the same way,
# is exactly the packaged text. $Clean is $Current after the same cleaning. Nothing is matched by position alone.
function Merge-Marker($Package, $Current, $Clean) {
    if ($Package -is [Collections.IDictionary] -and $Current -is [Collections.IDictionary] -and $Clean -is [Collections.IDictionary]) {
        foreach ($key in @($Package.Keys)) {
            if (-not $Current.Contains($key) -or -not $Clean.Contains($key)) { continue }
            if ($Package[$key] -is [string]) { if (([string]$Package[$key]).Contains($marker) -and $Current[$key] -is [string] -and [string]$Clean[$key] -ceq [string]$Package[$key]) { $Package[$key] = $Current[$key] } }
            else { Merge-Marker -Package $Package[$key] -Current $Current[$key] -Clean $Clean[$key] }
        }
    }
    elseif ($Package -is [Collections.IList] -and $Current -is [Collections.IList] -and $Clean -is [Collections.IList]) {
        $used = [Collections.Generic.HashSet[int]]::new()
        for ($i = 0; $i -lt $Package.Count; $i++) {
            if ($Package[$i] -is [string]) {
                if (-not ([string]$Package[$i]).Contains($marker)) { continue }
                for ($j = 0; $j -lt [math]::Min($Current.Count, $Clean.Count); $j++) {
                    if (-not $used.Contains($j) -and $Current[$j] -is [string] -and [string]$Clean[$j] -ceq [string]$Package[$i]) { $Package[$i] = $Current[$j]; [void]$used.Add($j); break }
                }
            }
            elseif ($i -lt $Current.Count -and $i -lt $Clean.Count -and (Get-Json $Clean[$i]) -ceq (Get-Json $Package[$i])) { Merge-Marker -Package $Package[$i] -Current $Current[$i] -Clean $Clean[$i] }
        }
    }
}
# Restore: what still holds a marker must never become live configuration: as an environment value, a command or a
# key helper it can break every later session. A unit (a hook handler, an MCP server, a status-line command) is
# left out as a whole, elsewhere only the entry; an empty list or group that this leaves behind goes too.
# Everything left out is recorded in $Dropped as it was packaged, so it can be completed and added again.
function Test-Marked($Node) {
    if ($Node -is [string]) { return $Node.Contains($marker) }
    if ($Node -is [Collections.IDictionary]) { foreach ($key in @($Node.Keys)) { if (Test-Marked $Node[$key]) { return $true } }; return $false }
    if ($Node -is [Collections.IList]) { foreach ($item in $Node) { if (Test-Marked $item) { return $true } }; return $false }
    $false
}
function Test-Unit($Node) { $Node -is [Collections.IDictionary] -and ($Node.Contains('command') -or $Node.Contains('type')) }
function Get-Unmarked($List, [string]$Path, $Dropped) {
    $kept = [Collections.Generic.List[object]]::new()
    for ($i = 0; $i -lt $List.Count; $i++) {
        $item = $List[$i]; $here = "$Path[$i]"
        if ($item -is [string]) { if ($item.Contains($marker)) { $Dropped.Add([ordered]@{ path = $here; value = $item }) } else { $kept.Add($item) }; continue }
        if ((Test-Unit $item) -and (Test-Marked $item)) { $Dropped.Add([ordered]@{ path = $here; value = $item }); continue }
        if ($item -is [Collections.IDictionary]) {
            $hadHooks = $item.Contains('hooks')
            Split-Marked -Node $item -Path $here -Dropped $Dropped
            if ($hadHooks -and -not $item.Contains('hooks')) { continue }                            # a group whose handlers were all left out
        }
        elseif ($item -is [Collections.IList]) { $item = Get-Unmarked -List $item -Path $here -Dropped $Dropped }
        $kept.Add($item)
    }
    , $kept.ToArray()
}
function Split-Marked($Node, [string]$Path, $Dropped) {
    if ($Node -isnot [Collections.IDictionary]) { return }
    foreach ($key in @($Node.Keys)) {
        $value = $Node[$key]; $here = if ($Path) { "$Path.$key" } else { [string]$key }
        if ($value -is [string]) { if ($value.Contains($marker)) { $Dropped.Add([ordered]@{ path = $here; value = $value }); $Node.Remove($key) } }
        elseif ((Test-Unit $value) -and (Test-Marked $value)) { $Dropped.Add([ordered]@{ path = $here; value = $value }); $Node.Remove($key) }
        elseif ($value -is [Collections.IDictionary]) { Split-Marked -Node $value -Path $here -Dropped $Dropped }
        elseif ($value -is [Collections.IList]) {
            $kept = Get-Unmarked -List $value -Path $here -Dropped $Dropped
            if ($kept.Count -eq 0 -and $value.Count -gt 0) { $Node.Remove($key) } else { $Node[$key] = $kept }
        }
    }
}
# Paths that name the old user folder are moved to this one: C:\Users\x, C:/Users/x, /c/Users/x, //c/Users/x.
function Get-HomePair([string]$Old, [string]$New) {
    $pairs = [Collections.Generic.List[object]]::new()
    $oldForward = $Old -replace '\\', '/'; $newForward = $New -replace '\\', '/'
    $pairs.Add(@($Old, $New)); $pairs.Add(@($oldForward, $newForward))
    if ($oldForward -match '^([A-Za-z]):(/.*)$') {
        $oldBash = '/' + $Matches[1].ToLowerInvariant() + $Matches[2]
        $newBash = if ($newForward -match '^([A-Za-z]):(/.*)$') { '/' + $Matches[1].ToLowerInvariant() + $Matches[2] } else { $newForward }
        $pairs.Add(@("/$oldBash", "/$newBash")); $pairs.Add(@($oldBash, $newBash))
    }
    , $pairs.ToArray()
}
function Convert-HomeText([string]$Text, $Pairs) {
    $t = $Text
    foreach ($pair in $Pairs) { $t = [regex]::Replace($t, '(?:(?<![\w/\\])|(?<=file:///))' + [regex]::Escape($pair[0]) + '(?=$|[\\/"''\s:;,)\]*])', $pair[1].Replace('$', '$$'), 'IgnoreCase') }      # also file:///C:/Users/x
    $t
}
function Convert-HomePath($Node, $Pairs) {
    if ($Node -is [Collections.IDictionary]) { foreach ($key in @($Node.Keys)) { if ($Node[$key] -is [string]) { $Node[$key] = Convert-HomeText $Node[$key] $Pairs } else { Convert-HomePath $Node[$key] $Pairs } } }
    elseif ($Node -is [Collections.IList]) { for ($i = 0; $i -lt $Node.Count; $i++) { if ($Node[$i] -is [string]) { $Node[$i] = Convert-HomeText $Node[$i] $Pairs } else { Convert-HomePath $Node[$i] $Pairs } } }
}
function Get-FolderCode([string]$Path) { $Path -replace '[^A-Za-z0-9]', '-' }      # how Claude Code names a project's folder after its path
function Get-Tree([string]$Folder) {                      # every file below a folder; .git folders and links to other folders are not followed
    foreach ($entry in (Get-ChildItem -LiteralPath $Folder -Force)) {
        if ($entry.PSIsContainer) { if ($entry.Name -ne '.git' -and -not ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) { Get-Tree $entry.FullName } } else { $entry }
    }
}
# A large skill that is an unchanged download from a git address: its address and commit, or nothing. Unchanged
# means that the download gives back everything: no changed or new file, no file git ignores (a local setting
# would be lost), and the commit it stands on exists at that address (a local commit would be lost).
function Get-CloneInfo([string]$Folder) {
    if (-not (Test-Path -LiteralPath (Join-Path $Folder '.git'))) { return $null }
    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $git) { return $null }
    $previous = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try {
        # every answer is read to its end: cutting a command off after its first line loses its exit code
        $url = [string](@(& $git.Source -C $Folder remote get-url origin 2>$null)[0]); if ($LASTEXITCODE -ne 0 -or -not $url) { return $null }
        $dirty = @(& $git.Source -C $Folder status --porcelain --ignored 2>$null); if ($LASTEXITCODE -ne 0 -or $dirty.Count) { return $null }
        $commit = [string](@(& $git.Source -C $Folder rev-parse HEAD 2>$null)[0]); if ($LASTEXITCODE -ne 0 -or -not $commit) { return $null }
        $there = @(& $git.Source -C $Folder branch -r --contains HEAD 2>$null); if ($LASTEXITCODE -ne 0 -or -not $there.Count) { return $null }
    } finally { $ErrorActionPreference = $previous }
    $size = (@(Get-Tree $Folder) | Measure-Object Length -Sum).Sum
    if ($size -lt 10MB) { return $null }
    [pscustomobject]@{ Url = (Hide-InText $url); Commit = $commit }
}
# What belongs in a package. Files: Full path, Rel path inside the package, Json = cleaned before packing.
function Get-Source {
    if ($env:BACKUP_SELFTEST_FAIL -eq 'source') { throw 'made-up failure for the self-test' }
    $files = [Collections.Generic.List[object]]::new(); $leftOut = [Collections.Generic.List[string]]::new(); $clones = [Collections.Generic.List[object]]::new()
    foreach ($name in 'CLAUDE.md', 'lessons.md', 'backup-reviewed.txt', 'keybindings.json', 'project-copy.json', 'protected-folders.txt', 'known-projects.txt') { $p = Join-Path $Root $name; if (Test-Path -LiteralPath $p -PathType Leaf) { $files.Add([pscustomobject]@{ Full = $p; Rel = $name; Json = $false }) } }
    foreach ($file in @(Get-ChildItem -LiteralPath $Root -File -Filter 'handoff-*.md' -ErrorAction SilentlyContinue)) { $files.Add([pscustomobject]@{ Full = $file.FullName; Rel = $file.Name; Json = $false }) }
    foreach ($name in 'settings.json', 'settings.local.json', 'plugins\installed_plugins.json', 'plugins\known_marketplaces.json') {
        $p = Join-Path $Root $name
        if (Test-Path -LiteralPath $p -PathType Leaf) { $files.Add([pscustomobject]@{ Full = $p; Rel = $name; Json = $true }) }
    }
    $folders = [Collections.Generic.List[string]]::new()
    foreach ($folder in 'agents', 'tools', 'hooks', 'commands', 'rules', 'output-styles') { $folders.Add((Join-Path $Root $folder)) }
    $skills = Join-Path $Root 'skills'
    if (Test-Path -LiteralPath $skills -PathType Container) {
        foreach ($entry in @(Get-ChildItem -LiteralPath $skills -Force)) {
            if (-not $entry.PSIsContainer) { $folders.Add($entry.FullName); continue }
            $clone = Get-CloneInfo $entry.FullName
            if ($clone) { $clones.Add([pscustomobject]@{ Name = $entry.Name; Url = $clone.Url; Commit = $clone.Commit }) } else { $folders.Add($entry.FullName) }
        }
    }
    $projects = Join-Path $Root 'projects'
    if (Test-Path -LiteralPath $projects -PathType Container) {
        foreach ($project in @(Get-ChildItem -LiteralPath $projects -Directory -Force)) { $folders.Add((Join-Path $project.FullName 'memory')) }
    }
    $answer = Get-Answer
    foreach ($folder in $folders) {
        $found = if (Test-Path -LiteralPath $folder -PathType Container) { @(Get-Tree $folder) } elseif (Test-Path -LiteralPath $folder -PathType Leaf) { @(Get-Item -LiteralPath $folder -Force) } else { @() }
        foreach ($file in $found) {
            $rel = $file.FullName.Substring($Root.Length).TrimStart('\', '/')
            # the name rule leaves a file out unless the owner answered "harmless: pack it"; "leave out" keeps any file out
            $asked = $rel -replace '\\', '/'
            if ($answer.Out.Contains($asked) -or ($file.Name -match $secretFile -and -not $answer.Pack.Contains($asked))) { $leftOut.Add($rel) } else { $files.Add([pscustomobject]@{ Full = $file.FullName; Rel = $rel; Json = $false }) }
        }
    }
    [pscustomobject]@{ Files = $files.ToArray(); LeftOut = $leftOut.ToArray(); Clones = $clones.ToArray() }
}
# The personal MCP servers from the state file (user level and per project), cleaned. Nothing else of that file is read out.
function Get-McpList($Removed) {
    $servers = [ordered]@{ user = [ordered]@{}; local = [ordered]@{} }
    if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) { return [pscustomobject]@{ Servers = $servers; Read = 'no state file' } }
    $state = $null
    for ($attempt = 0; $attempt -lt 3 -and $null -eq $state; $attempt++) {      # Claude Code rewrites this file often: a half-written moment is read again
        try { $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json -AsHashtable } catch { $state = $null; Start-Sleep -Milliseconds 300 }
    }
    if ($state -isnot [Collections.IDictionary]) { return [pscustomobject]@{ Servers = $servers; Read = 'UNREADABLE' } }
    if ($state.Contains('mcpServers') -and $state['mcpServers'] -is [Collections.IDictionary]) { $servers.user = $state['mcpServers'] }
    if ($state.Contains('projects') -and $state['projects'] -is [Collections.IDictionary]) {
        foreach ($path in @($state['projects'].Keys)) {
            $entry = $state['projects'][$path]
            if ($entry -is [Collections.IDictionary] -and $entry.Contains('mcpServers') -and $entry['mcpServers'] -is [Collections.IDictionary] -and $entry['mcpServers'].Count) { $servers.local[[string]$path] = $entry['mcpServers'] }
        }
    }
    foreach ($name in @($servers.user.Keys)) { if ($servers.user[$name] -is [Collections.IDictionary]) { Hide-McpEntry -Entry $servers.user[$name] -Path "mcp-servers.user.$name" -Removed $Removed } }
    foreach ($path in @($servers.local.Keys)) { foreach ($name in @($servers.local[$path].Keys)) { if ($servers.local[$path][$name] -is [Collections.IDictionary]) { Hide-McpEntry -Entry $servers.local[$path][$name] -Path "mcp-servers.local.$name" -Removed $Removed } } }
    [pscustomobject]@{ Servers = $servers; Read = 'ok' }
}
function Get-Fingerprint($Source) {
    $lines = foreach ($one in $Source.Files) { $file = Get-Item -LiteralPath $one.Full -Force; "$($one.Rel)|$($file.Length)|$($file.LastWriteTimeUtc.Ticks)" }
    $extra = @($Source.Clones | ForEach-Object { "clone|$($_.Name)|$($_.Commit)" }) + @($Source.LeftOut | ForEach-Object { "left-out|$_" })
    $mcp = Get-McpList ([Collections.Generic.List[string]]::new())
    Get-TextHash ((@(@($lines) + $extra | Sort-Object) -join "`n") + "`n" + $mcp.Read + "`n" + ($mcp.Servers | ConvertTo-Json -Depth 32 -Compress))
}
# Plain files travel as they are, so each is read for what a secret looks like: 'key' = it holds a private key (it is
# left out), 'secret' = it looks as if it holds another secret (it is packed and pointed out until the owner
# answers in backup-reviewed.txt). Every file of up to 2 MB that is text is read, whatever it is called:
#   - a private key: its first line with a key body behind it; the line alone, as a document or a guard quotes it, is no key;
#   - a token of a known shape that is not written as an example;
#   - a secret-sounding name that is given a value (Test-SecretSoundingName, Test-SuspectValue). In a script only a
#     value written out in quotes, or set on a line of its own (NAME=value), counts: there "token = ..." is an
#     assignment, and a value shaped like NAME_OF_A_VARIABLE is a name;
#   - an Authorization header with a value, an address or a "-u user:password" with a password in it, "the token is
#     <generated-looking value>".
$madeUpToken = '(?i)example|x{3,}|(?<r>.)\k<r>{7,}|(^|[-_.:])(your|my|sample|dummy|fake|test|placeholder|redacted|here)([-_.:]|$)|ABC-DEF1234ghIkl|SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c'      # xoxb-your-token-here, 123456789:AAxxxx, the tokens printed in well-known manuals
$secretWord = '^(?:.*_)?(?<w>password|passwd|passphrase|pass|pwd|secret|token|apikey|api_key|access_key|private_key|secret_key|auth_key|parola(?:s[\u0131i])?|[s\u015F]ifre(?:si|m)?|api_anahtar[\u0131i]?)(?<tail>(?:_[^_]+)*)$'
$plainTail = '^(?:_(?:key|value|val|base|string|str|text|plain|raw|prod|production|dev|test|staging|live|main|default|old|new|current|primary|secondary|backup|\d+))*$'      # what may follow the secret word in a name
$otherTail = '_(?:url|uri|link|endpoint|file|path|dir|env|var|name|id|ref|ttl|type|expiry|expires|limit|count|length|header|prefix|suffix|helper|cmd|command|budget|max|min|size|scope|hint|policy|hash|enabled|required)(?:_|$)'      # TOKEN_URL, PASSWORD_FILE: not the secret itself
$technicalWord = '(?i)^(base64(url)?|sha-?(1|256|384|512)|md5|[hre]s(256|384|512)|oauth2|utf-?8|argon2(id?)?|pbkdf2|aes-?(128|256)(-(gcm|cbc))?|x25519|ed25519|secp256[kr]1|ml-?kem-?768|x25519mlkem768|chacha20(-poly1305)?)([-_ ].*)?$'      # hs256-signed, sha512-<digest>
$description = '^(?:\p{Lu}?\p{Ll}+|\d+|v\d+)(?:[ -]+(?:\p{Lu}?\p{Ll}+|\d+|v\d+)){2,}$'      # three or more plain words or numbers: en-az-12-karakter-olsun, jwt-signing-secret-v2
$saidSecret = '(?i)(?<![\p{L}\p{N}_-])(?<n>tokens?|passwords?|passphrase|secret|api[ _-]?key|access[ _-]?key|parola(?:s[\u0131i])?|[s\u015F]ifre(?:si|m)?)[ \t]+(?:is|was)[ \t]+["''`]?(?<v>[A-Za-z0-9_+=/-]{20,})'      # "my ntfy token is ..."
$saidHeader = '(?i)authorization["''`]?\s*[:=]\s*["''`]?\s*(?<s>basic|bearer|token)[ \t]+(?<v>[A-Za-z0-9._~+/=-]{16,})'
$addressLogin = '(?i)(?<![a-z0-9+.-])[a-z][a-z0-9+.-]{0,20}://[^/\s:@"''`]{0,80}:(?<v>[^@\s/"''`]{8,200})@'      # scheme://user:password@host
$saidLogin = '(?:\s-u|--user)[=\s]+["'']?[^\s:"'']{1,80}:(?<v>[^\s"'']{8,200})'                                    # curl -u user:password
$shellLine = '(?m)^[ \t]*(?:export[ \t]+|set[ \t]+)?(?<n>[A-Za-z_][A-Za-z0-9_]*)=(?<v>[^\s"''`;&|<>()]{8,})[ \t]*\r?$'      # NAME=value on a line of its own in a script
$keyWithBody = $privateKey + '(?:\s|\\[rn]?|["''+,])*(?:(?:Proc-Type|DEK-Info|Version|Comment|Hash|Charset):[^\r\n\\]*(?:\s|\\[rn])*)*(?:(?=[A-Za-z0-9+/=_-]{0,63}[0-9])[A-Za-z0-9+/=_-]{12,}|[A-Za-z0-9+/=_-]{40,})'      # the body right behind the first line: on the next line, escaped (\n), in one line, or as joined strings
# ... or anywhere before the END line: as whole lines (quoted with "> ", numbered), or behind anything else on a line
# ("# ", "// ", "REM ", a table, <br>) as 24 or more base64 characters in a row with a digit, a capital and a small
# letter among them (a ruled line or a long word in a sentence is no key body).
$keyBodyLine = '(?m)^[ \t>|*]*(?:\d+[:.) \t][ \t]*)?[A-Za-z0-9+/=]{24,}[ \t]*\r?$|(?<![A-Za-z0-9+/])(?=[A-Za-z0-9+/]{0,63}[0-9])(?=[A-Za-z0-9+/]{0,63}[A-Z])(?=[A-Za-z0-9+/]{0,63}[a-z])[A-Za-z0-9+/]{24,}'
$keyLastLine = '-----END [A-Z0-9 ]*PRIVATE KEY(?: BLOCK)?-----'
$puttyKey = '(?m)^Private-Lines: \d+[ \t]*\r?\n[A-Za-z0-9+/=]{4,}'
$legacyText = try { [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance); [Text.Encoding]::GetEncoding(1254) } catch { [Text.Encoding]::Latin1 }      # text that is not UTF-8: the Turkish Windows code page (Latin-1 plus the six Turkish letters)
function Get-FileText([string]$Path) {                    # a file's text, or nothing when it is not text. The byte-order mark decides first, then NUL bytes: UTF-16 text is full of them
    $bytes = [IO.File]::ReadAllBytes($Path); $count = $bytes.Length
    if ($count -ge 4 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE -and $bytes[2] -eq 0 -and $bytes[3] -eq 0) { return [Text.UTF32Encoding]::new($false, $true).GetString($bytes, 4, $count - 4) }
    if ($count -ge 4 -and $bytes[0] -eq 0 -and $bytes[1] -eq 0 -and $bytes[2] -eq 0xFE -and $bytes[3] -eq 0xFF) { return [Text.UTF32Encoding]::new($true, $true).GetString($bytes, 4, $count - 4) }
    if ($count -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($bytes, 3, $count - 3) }
    if ($count -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($bytes, 2, $count - 2) }
    if ($count -ge 2 -and $bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) { return [Text.Encoding]::BigEndianUnicode.GetString($bytes, 2, $count - 2) }
    if ([Array]::IndexOf($bytes, [byte]0) -lt 0) {
        try { return [Text.UTF8Encoding]::new($false, $true).GetString($bytes) } catch [Text.DecoderFallbackException] { return $legacyText.GetString($bytes) }
    }
    # NUL bytes and no mark: UTF-16 without a mark has them at every second place; anything else is not text
    $look = [math]::Min($count, 4096) -band -2; $even = 0; $odd = 0
    for ($at = 0; $at -lt $look; $at += 2) { if ($bytes[$at] -eq 0) { $even++ }; if ($bytes[$at + 1] -eq 0) { $odd++ } }
    if ($look -ge 4 -and $odd * 5 -ge $look -and $even * 100 -le $look) { return [Text.Encoding]::Unicode.GetString($bytes) }                  # 40 % or more of the high bytes, 2 % or less of the low ones
    if ($look -ge 4 -and $even * 5 -ge $look -and $odd * 100 -le $look) { return [Text.Encoding]::BigEndianUnicode.GetString($bytes) }
    $null
}
# A private key: its first line with a body behind it. The text goes to a pattern as a whole, once per pattern, and
# the rest is counting: on Windows every call of a .NET method with the text as its argument costs time in proportion
# to the text (the call is shown to the virus scanner), so a call per quoted line would take minutes on a large file.
function Test-KeyBody([string]$Text) {
    if ($Text -cmatch $puttyKey -or $Text -cmatch $keyWithBody) { return $true }
    $starts = [Collections.Generic.List[int]]::new(); $ends = [Collections.Generic.List[int]]::new(); $lines = [Collections.Generic.List[int]]::new()
    for ($found = [regex]::Match($Text, $privateKey); $found.Success; $found = $found.NextMatch()) { $starts.Add($found.Index + $found.Length) }
    if ($starts.Count) { for ($found = [regex]::Match($Text, $keyLastLine); $found.Success; $found = $found.NextMatch()) { $ends.Add($found.Index) } }
    if ($ends.Count) { for ($found = [regex]::Match($Text, $keyBodyLine); $found.Success; $found = $found.NextMatch()) { $lines.Add($found.Index) } }
    $at = 0; $line = 0
    foreach ($end in $ends) {                             # an END line: is there a body line between it and the nearest first line before it?
        while ($at + 1 -lt $starts.Count -and $starts[$at + 1] -le $end) { $at++ }
        $from = $starts[$at]
        if ($from -gt $end -or $end - $from -gt 16384) { continue }
        while ($line -lt $lines.Count -and $lines[$line] -lt $from) { $line++ }
        if ($line -lt $lines.Count -and $lines[$line] -lt $end) { return $true }
    }
    $false
}
function Test-SecretSoundingName([string]$Name) {         # db_password, apiKey, X-Api-Key, GITHUB_TOKEN, "API key", parola; not tokenizer, max_tokens, tokenUrl, secret_scanning
    $plain = ($Name -replace '^\$', '' -replace '^env:', '').Replace([string][char]0x130, 'I')
    $word = ([regex]::Replace($plain, '(?<=[\p{Ll}\p{N}])(?=\p{Lu})', '_')).ToLowerInvariant() -replace '[\s.-]+', '_'
    $found = [regex]::Match($word, $secretWord)
    if (-not $found.Success) { return $false }
    $tail = $found.Groups['tail'].Value
    if ($tail -match $plainTail) { return $true }
    ($plain -cmatch '^[A-Z][A-Z0-9_]*$') -and ($found.Groups['w'].Value -ne 'pass') -and ($tail -notmatch $otherTail)      # API_KEY_OPENAI: an environment name may end in any word
}
# Is this the value of a secret? It holds a digit and a letter and is none of: a placeholder, an example, a name in
# code, an address or a path without anything generated in it, a technical word, a description
# ("en-az-12-karakter-olsun"). By the place it stands in: 'sentence' = only a generated-looking value counts;
# 'script' = not one shaped like NAME_OF_A_VARIABLE; 'setting' = a value made of letters only counts too.
function Test-SuspectValue([string]$Value, [string]$Place = 'text') {
    if ($Value.Length -lt 8) { return $false }
    $mixed = $Value -cmatch '[0-9]' -and $Value -cmatch '\p{L}'
    if (-not $mixed -and $Place -ne 'setting') { return $false }                                                           # a word or a number: most values end here
    if ($Value -match $placeholder -or $Value -match $madeUpToken -or $Value -match $technicalWord) { return $false }
    if ($Value -match '^[a-z][a-z0-9+.-]*://') { return (Hide-Address $Value) -cne $Value }
    if ($Value -match '[\/]' -and (Test-PathLike $Value)) { return [bool](($Value -split '[\/]') | Where-Object { Test-TokenLike $_ }) }
    if ($Value -cmatch '^[A-Za-z_]\w*(\.[A-Za-z_]\w*)+$') { return $false }                                                # settings.API_KEY_V2
    if ($Place -eq 'sentence') { return (Test-TokenLike $Value) -and [bool]($Value -split '[-_.:]+' | Where-Object { $_.Length -ge 12 -and $_ -cmatch '[0-9]' -and $_ -cmatch '[A-Za-z]' }) }      # one long mixed piece: not base64url-encoded-text
    if ($Place -eq 'script' -and $Value -cmatch '^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$') { return $false }
    if ($Value -cmatch $description) { return $false }
    $mixed -or ($Value.Length -ge 12 -and $Value -cmatch '^\p{L}+$' -and $Value -cmatch '\p{Ll}\p{Lu}')
}
function Get-NameNote([string]$Name) { "a value under the name '$(if ($Name.Length -gt 40) { $Name.Substring(0, 40) + '...' } else { $Name })'" }
function Find-Suspect([string]$Path) {                    # Kind: '', 'key' or 'secret'; Why: what was seen, without the value
    $none = [pscustomobject]@{ Kind = ''; Why = '' }
    $file = Get-Item -LiteralPath $Path -Force
    $text = if ($file.Length -le 2MB) { Get-FileText $file.FullName } else { $null }
    if (-not $text) { return $none }
    if (Test-KeyBody $text) { return [pscustomobject]@{ Kind = 'key'; Why = 'a private key' } }
    # Every pattern is walked match by match (a list of all matches of a large file would take hundreds of MB), and
    # what was judged once is not judged again: the same names and values come back line after line.
    for ($found = [regex]::Match($text, $tokenShape); $found.Success; $found = $found.NextMatch()) {
        if ((Test-TokenShape $found.Value) -and $found.Value -notmatch $madeUpToken) { return [pscustomobject]@{ Kind = 'secret'; Why = 'a token of a known shape' } }
    }
    $extension = $file.Extension.ToLowerInvariant()
    $code = $extension -in $codeFile
    $place = if ($code) { 'script' } elseif ($extension -in $settingFile) { 'setting' } else { 'text' }
    $names = [Collections.Generic.Dictionary[string, bool]]::new([StringComparer]::Ordinal); $dull = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal); $dullSaid = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $pairs = @($suspectLine) + $(if ($code) { $shellLine } else { $suspectPair })
    foreach ($pattern in $pairs) {
        for ($found = [regex]::Match($text, $pattern); $found.Success; $found = $found.NextMatch()) {
            $name = $found.Groups['n'].Value
            if (-not $names.ContainsKey($name)) { $names[$name] = Test-SecretSoundingName $name }
            if (-not $names[$name]) { continue }
            if ($code -and $pattern -ceq $suspectLine -and -not $found.Groups['q'].Success -and -not ($found.Groups['o'].Success -and $found.Groups['e'].Success -and $found.Groups['o'].Value -ceq $found.Groups['e'].Value)) { continue }      # in a script an unquoted value counts only when name and value fill one quoted string: "X-Api-Key: value"
            $value = $found.Groups['v'].Value.Trim()
            if ($dull.Add($value) -and (Test-SuspectValue $value $place)) { return [pscustomobject]@{ Kind = 'secret'; Why = (Get-NameNote $name) } }
        }
    }
    for ($found = [regex]::Match($text, $saidHeader); $found.Success; $found = $found.NextMatch()) {
        $value = $found.Groups['v'].Value
        if (-not $dullSaid.Add($found.Groups['s'].Value.ToLowerInvariant() + ' ' + $value)) { continue }
        if ($found.Groups['s'].Value -eq 'basic') {      # user:password in base64: the password decides
            try { $value = ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($value.TrimEnd('=').PadRight([math]::Ceiling($value.TrimEnd('=').Length / 4) * 4, '='))) -split ':', 2)[1] } catch [FormatException] { Write-Debug 'not base64: the value is judged as it stands' }
            if (Test-SuspectValue "$value") { return [pscustomobject]@{ Kind = 'secret'; Why = 'an Authorization header with a password' } }
        } elseif (Test-SuspectValue $value 'sentence') { return [pscustomobject]@{ Kind = 'secret'; Why = 'an Authorization header with a value' } }
    }
    foreach ($pattern in $addressLogin, $saidLogin) {
        for ($found = [regex]::Match($text, $pattern); $found.Success; $found = $found.NextMatch()) {
            $value = $found.Groups['v'].Value
            if ($dull.Add($value) -and (Test-SuspectValue $value $place)) { return [pscustomobject]@{ Kind = 'secret'; Why = $(if ($pattern -ceq $addressLogin) { 'an address with a password in it' } else { 'a login with a password after -u' }) } }
        }
    }
    for ($found = [regex]::Match($text, $saidSecret); $found.Success; $found = $found.NextMatch()) {
        $value = $found.Groups['v'].Value
        if ($dullSaid.Add($value) -and (Test-SuspectValue $value 'sentence')) { return [pscustomobject]@{ Kind = 'secret'; Why = "a value after the word '$($found.Groups['n'].Value)'" } }
    }
    $none
}
function Get-SuspectKind([string]$Path) { (Find-Suspect $Path).Kind }
# backup-reviewed.txt holds the owner's answers about single files, one per line (# = a remark):
#   <path>               harmless: pack it and do not point it out (also a file its name or a key would leave out)
#   leave out: <path>    it stays out of the package on purpose, and nobody is told about it again
function Get-Answer {
    $pack = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase); $out = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $file = Join-Path $Root 'backup-reviewed.txt'
    if (Test-Path -LiteralPath $file -PathType Leaf) {
        foreach ($line in @(Get-Content -LiteralPath $file)) {
            $entry = "$line".Trim()
            if (-not $entry -or $entry.StartsWith('#')) { continue }
            $leave = [regex]::Match($entry, '^leave[ -]?out\s*:\s*(.+)$', 'IgnoreCase')
            $path = ($(if ($leave.Success) { $leave.Groups[1].Value } else { $entry }).Trim().Trim('"') -replace '\\', '/') -replace '^\./', ''
            if ($leave.Success) { [void]$out.Add($path) } else { [void]$pack.Add($path) }
        }
    }
    foreach ($path in @($out)) { [void]$pack.Remove($path) }      # both answers for one file: it stays out
    [pscustomobject]@{ Pack = $pack; Out = $out }
}
function Get-PackageFile { @(Get-ChildItem -LiteralPath $packFolder -File -Filter 'claude-backup-*.zip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTimeUtc, Name -Descending) }
function Write-Report($Report) {                           # where the session-start hook looks: it lies under the setup folder, wherever the packages go
    try {
        if (-not (Test-Path -LiteralPath $Root -PathType Container)) { return }
        $folder = Join-Path $Root 'backups'
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
        Write-Whole (Join-Path $folder 'backup-report.json') ($Report | ConvertTo-Json -Depth 6)
    } catch { Write-Debug "the report could not be written: $($_.Exception.Message)" }
}
function Write-CheckedTime([string]$Package) {             # the check ran to its end: the session-start hook can tell a quiet backup from one that never finishes
    $file = Join-Path $Root 'backups\backup-report.json'
    $report = $null
    if (Test-Path -LiteralPath $file -PathType Leaf) { try { $report = Get-Content -LiteralPath $file -Raw | ConvertFrom-Json -AsHashtable } catch { $report = $null } }
    if ($report -isnot [Collections.IDictionary] -or -not $report['ok'] -or [string]$report['package'] -cne $Package) {
        $report = [ordered]@{ time = (Get-Date).ToString('o'); ok = $true; folder = $packFolder; package = $Package; error = ''; suspects = @(); leftOut = @(); mcp = '' }
    }
    $report['checked'] = (Get-Date).ToString('o')
    Write-Report $report
}
function Get-CurrentPackage($Source) {                     # the package that holds the setup as it is now, or nothing when one is due
    $stamp = Join-Path $packFolder 'latest.fingerprint'
    if (-not (Test-Path -LiteralPath $stamp -PathType Leaf)) { return '' }
    $parts = @(([IO.File]::ReadAllText($stamp)).Trim() -split '\|', 2)
    if ($parts.Count -eq 2 -and (Test-Path -LiteralPath (Join-Path $packFolder $parts[1]) -PathType Leaf) -and $parts[0] -ceq (Get-Fingerprint $Source)) { return $parts[1] }
    ''
}

if ($Check -or $MakeIfDue) {
    try {
        $Root = (Resolve-Path -LiteralPath $Root).ProviderPath
        $source = Get-Source
        $currentPackage = Get-CurrentPackage $source
    } catch {      # the hook runs -MakeIfDue unseen: a failure before the package step must reach the report too
        if ($MakeIfDue) { Write-Report ([ordered]@{ time = (Get-Date).ToString('o'); checked = (Get-Date).ToString('o'); ok = $false; folder = $packFolder; package = ''; error = "the check before packing failed: $($_.Exception.Message)"; suspects = @(); leftOut = @(); mcp = '' }) }
        throw
    }
    if ($currentPackage -and $MakeIfDue) {
        # The report of the run that made this package is what the session-start check reads. When it is lost, cut off or
        # tells of another run, the package is made once more: only a full run can name again what was left out and what
        # looks like a secret (a report rebuilt here would hold empty lists, and the check would stay silent about them).
        $known = $null
        try { $known = Get-Content -LiteralPath (Join-Path $Root 'backups\backup-report.json') -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable -ErrorAction Stop } catch { $known = $null }
        if ($known -isnot [Collections.IDictionary] -or -not $known['ok'] -or [string]$known['package'] -cne $currentPackage) { $currentPackage = '' }
    }
    if ($currentPackage) { if ($MakeIfDue) { Write-CheckedTime $currentPackage }; "current: $currentPackage"; exit 0 }
    if ($Check) { 'a package is due'; exit 2 }
    $Make = $true
}

if ($Make) {
    $Root = (Resolve-Path -LiteralPath $Root).ProviderPath
    $report = [ordered]@{ time = (Get-Date).ToString('o'); checked = (Get-Date).ToString('o'); ok = $false; folder = $packFolder; package = ''; error = ''; suspects = @(); leftOut = @(); undecided = @(); mcp = '' }
    $flag = $null; $stage = $null
    try {
        if (-not (Test-Path -LiteralPath $packFolder -PathType Container)) { New-Item -ItemType Directory -Path $packFolder -Force | Out-Null }
        $folder = (Resolve-Path -LiteralPath $packFolder).ProviderPath
        # One package at a time: several sessions that start together would otherwise each write one.
        $flagPath = Join-Path $folder 'making.flag'
        if ((Test-Path -LiteralPath $flagPath -PathType Leaf) -and ((Get-Date) - (Get-Item -LiteralPath $flagPath).LastWriteTime).TotalMinutes -gt 10) { Remove-Item -LiteralPath $flagPath -Force }     # left behind by a run that was cut off
        try { [IO.File]::Open($flagPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::Read).Dispose(); $flag = $flagPath }
        catch [IO.IOException] { 'another package is being made right now; nothing was done'; exit 0 }
        foreach ($leftover in @(Get-ChildItem -LiteralPath $folder -File -Filter 'claude-backup-*.zip.partial')) { if (((Get-Date) - $leftover.LastWriteTime).TotalMinutes -gt 10) { Remove-Item -LiteralPath $leftover.FullName -Force } }
        $source = Get-Source
        $fingerprint = Get-Fingerprint $source
        $stage = Join-Path ([IO.Path]::GetTempPath()) ('claude-backup-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $stage | Out-Null
        $removed = [Collections.Generic.List[string]]::new(); $files = [Collections.Generic.List[object]]::new(); $bytes = 0
        $answer = Get-Answer                                                     # the owner's answers in backup-reviewed.txt
        $suspectList = [Collections.Generic.List[string]]::new(); $suspectWhy = [Collections.Generic.List[string]]::new(); $keyFiles = [Collections.Generic.List[string]]::new(); $onPurpose = [Collections.Generic.List[string]]::new()
        foreach ($one in $source.Files) {
            $relative = $one.Rel -replace '\\', '/'
            if (-not $one.Json -and $answer.Out.Contains($relative)) { $onPurpose.Add($relative); continue }      # "leave out" for a file outside the folders (a note in the setup folder itself)
            if (-not $one.Json -and -not $answer.Pack.Contains($relative)) {      # a file answered as harmless travels as it is and is not pointed out again
                $found = Find-Suspect $one.Full
                if ($found.Kind -eq 'key') { $keyFiles.Add("$relative (it holds a private key)"); continue }
                if ($found.Kind -eq 'secret') { $suspectList.Add($relative); $suspectWhy.Add("$relative ($($found.Why))") }
            }
            $target = Join-Path $stage $one.Rel
            New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
            if ($one.Json) {
                try { $data = Get-Content -LiteralPath $one.Full -Raw | ConvertFrom-Json -AsHashtable }
                catch { throw "$($one.Rel) cannot be read as JSON, so its secrets cannot be removed. No package was made: $($_.Exception.Message)" }
                Hide-Node -Node $data -Path $one.Rel -Removed $removed
                [IO.File]::WriteAllText($target, ($data | ConvertTo-Json -Depth 64), $utf8)
            } else { Copy-Item -LiteralPath $one.Full -Destination $target }
            $bytes += (Get-Item -LiteralPath $target -Force).Length
            $files.Add([ordered]@{ path = $relative; sha256 = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash; cleaned = [bool]$one.Json })
        }
        $mcp = Get-McpList $removed
        [IO.File]::WriteAllText((Join-Path $stage 'mcp-servers.json'), ($mcp.Servers | ConvertTo-Json -Depth 32), $utf8)
        $suspects = $suspectList.ToArray()
        $leftOut = @($source.LeftOut | ForEach-Object { $_ -replace '\\', '/' }) + $onPurpose.ToArray() + $keyFiles.ToArray()
        $undecided = @($leftOut | Where-Object { -not $answer.Out.Contains($_) })      # left out and no answer yet: missing after a format without anybody having chosen that
        $removedNames = @($removed | Sort-Object -Unique)
        $serverNames = @(@($mcp.Servers.user.Keys) + @($mcp.Servers.local.Keys | ForEach-Object { $project = $_; @($mcp.Servers.local[$project].Keys) | ForEach-Object { "$_ (only in $project)" } }))
        $manifest = [ordered]@{ made = (Get-Date).ToString('o'); tool = 'backup.ps1 v2'; home = (Split-Path -Parent $Root); files = $files.ToArray(); removedSecrets = $removedNames; leftOut = $leftOut; suspects = $suspects
            skillsToDownload = @($source.Clones | ForEach-Object { [ordered]@{ name = $_.Name; address = $_.Url; commit = $_.Commit } }); mcpServers = $serverNames; mcpList = $mcp.Read }
        [IO.File]::WriteAllText((Join-Path $stage 'manifest.json'), ($manifest | ConvertTo-Json -Depth 8), $utf8)
        $note = @(
            'CLAUDE BACKUP PACKAGE   (private: it holds rules and project notes)'
            ''
            'For the owner, after a format:'
            '  1. Install Claude Code and sign in with your account (the login is not in this package).'
            '  2. Copy this package to the PC and tell Claude:'
            '     "Restore this backup package: <path of the package>"'
            '  3. Claude then follows the steps below itself.'
            ''
            'Steps for Claude after a format:'
            '  1. Unzip this package to a temporary folder.'
            '  2. Run:  pwsh -NoProfile -File <unzipped>\tools\backup.ps1 -Restore -From <this package.zip>'
            '     It checks every file, keeps a copy of anything it replaces, and moves old user-folder paths to this PC.'
            '  3. Enter again every secret listed below (ask the owner for the value; never guess one). The restore'
            '     leaves out of the live files whatever still lacks its secret and keeps it, as packaged, in'
            '     backups\restored-notes\enter-again.json: complete it there and add it to the settings again.'
            '  4. Add the personal MCP servers again from mcp-servers.json (claude mcp add-json <name> <definition> --scope user),'
            '     after their secrets are filled in. Plugins download again from the lists in plugins\.'
            '  5. Run:  pwsh -NoProfile -File ~/.claude/tools/env-check.ps1 -Profile all'
            '           pwsh -NoProfile -File ~/.claude/tools/rules-check.ps1      (must end with RULES CHECK PASSED)'
            '  6. Start a NEW session: rules, agents and guards count only from a new session.'
            '  Not in this package, back them up per project: signing keys (keystores), google-services.json, .env files,'
            '  local.properties (each project lists them in .claude/required-files.txt), and the projects themselves (git).'
            ''
            "Secrets removed from this package (enter again): $(if ($removedNames.Count) { '' } else { 'none' })"
        ) + @($removedNames | ForEach-Object { "  - $_" }) + @(
            ''
            "Files left out because their name says they hold a secret, because they hold a private key, or because backup-reviewed.txt says so: $(if ($leftOut.Count) { '' } else { 'none' })"
        ) + @($leftOut | ForEach-Object { "  - $_$(if ($undecided -contains $_) { '' } else { '   (left out on purpose)' })" }) + @(
            ''
            "Files that are in the package but look as if they hold a secret (check them): $(if ($suspects.Count) { '' } else { 'none' })"
        ) + @($suspectWhy | ForEach-Object { "  - $_" }) + @(
            ''
            "Skills to download again (not packed: large, unchanged downloads): $(if ($source.Clones.Count) { '' } else { 'none' })"
        ) + @($source.Clones | ForEach-Object { "  - git clone $($_.Url) <skills folder>\$($_.Name)    (commit $($_.Commit))" }) + @(
            ''
            "Personal MCP servers: $(if ($mcp.Read -eq 'UNREADABLE') { 'THE LIST COULD NOT BE READ when this package was made (the state file was unreadable)' } elseif ($serverNames.Count) { $serverNames -join ', ' } else { 'none' })"
        )
        [IO.File]::WriteAllLines((Join-Path $stage 'RESTORE.txt'), [string[]]$note, $utf8)

        $name = 'claude-backup-' + (Get-Date -Format 'yyyy-MM-dd-HHmmss')
        $zip = Join-Path $folder "$name.zip"
        for ($n = 2; Test-Path -LiteralPath $zip; $n++) { $zip = Join-Path $folder "$name-$n.zip" }
        [IO.Compression.ZipFile]::CreateFromDirectory($stage, "$zip.partial", [IO.Compression.CompressionLevel]::Optimal, $false)
        Move-Item -LiteralPath "$zip.partial" -Destination $zip                                   # a half-written file never counts as a package
        $report.package = Split-Path $zip -Leaf; $report.ok = $true; $report.suspects = $suspects; $report.leftOut = $leftOut; $report.undecided = $undecided; $report.mcp = $mcp.Read
        "package: $zip"
        "files: $($files.Count) | size: $([math]::Round((Get-Item -LiteralPath $zip).Length / 1MB, 1)) MB (from $([math]::Round($bytes / 1MB, 1)) MB) | secret values removed: $($removedNames.Count) | personal MCP servers listed: $($serverNames.Count)$(if ($mcp.Read -eq 'UNREADABLE') { ' (THE STATE FILE COULD NOT BE READ)' }) | skills listed for download instead of packed: $($source.Clones.Count)"
        if ($leftOut.Count) { "left out (their name says they hold a secret, they hold a private key, or backup-reviewed.txt says so): $($leftOut -join ', ')" }
        if ($undecided.Count) { "DECIDE ABOUT THESE: they are left out and nobody has chosen that, so they would be missing after a format: $($undecided -join ', '). Answer in backup-reviewed.txt, one line per file: the path alone = harmless, pack it; `"leave out: <path>`" = it stays out on purpose." }
        if ($suspects.Count) { "LOOK AT THESE: they are in the package and look as if they hold a secret: $($suspectWhy -join ', '). Take the secret out of the file, or answer in backup-reviewed.txt: the path alone = harmless; `"leave out: <path>`" = keep the file out of the package." }
        'A package on this disk does not survive a format: the owner keeps a copy of the newest one off this PC, on an encrypted USB stick (not in a cloud folder as long as the package itself is not encrypted).'
        try { Write-Whole (Join-Path $folder 'latest.fingerprint') "$fingerprint|$(Split-Path $zip -Leaf)" } catch { $report.ok = $false; $report.error = "the package was made, but its stamp could not be written: $($_.Exception.Message)"; "WARNING: $($report.error)" }
        # which older packages stay: the newest ones, one per day for a week, one per week for a month; never the one just written
        try {
            $all = Get-PackageFile; $keepers = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            [void]$keepers.Add((Split-Path $zip -Leaf))
            foreach ($package in @($all | Select-Object -First ([math]::Max(1, $Keep)))) { [void]$keepers.Add($package.Name) }
            $now = Get-Date
            foreach ($group in @($all | Where-Object { ($now - $_.LastWriteTime).TotalDays -le 7 } | Group-Object { $_.LastWriteTime.ToString('yyyy-MM-dd') })) { [void]$keepers.Add($group.Group[0].Name) }
            foreach ($group in @($all | Where-Object { ($now - $_.LastWriteTime).TotalDays -le 28 } | Group-Object { "$([Globalization.ISOWeek]::GetYear($_.LastWriteTime))-$([Globalization.ISOWeek]::GetWeekOfYear($_.LastWriteTime))" })) { [void]$keepers.Add($group.Group[0].Name) }
            $dropped = @($all | Where-Object { -not $keepers.Contains($_.Name) })
            foreach ($package in $dropped) { Remove-Item -LiteralPath $package.FullName -Force }      # only this tool's own older packages
            "packages kept: $($all.Count - $dropped.Count) | older ones removed: $($dropped.Count)"
        } catch { "WARNING: older packages could not be tidied: $($_.Exception.Message)" }
    } catch {
        $report.error = "$($_.Exception.Message)"; $report.checked = (Get-Date).ToString('o')
        Write-Report $report
        throw
    } finally {
        if ($stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
        if ($flag) { Remove-Item -LiteralPath $flag -Force -ErrorAction SilentlyContinue }
    }
    $report.checked = (Get-Date).ToString('o')
    Write-Report $report
    exit 0
}

if ($Restore) {
    if (-not $From -or -not (Test-Path -LiteralPath $From -PathType Leaf)) { throw 'Give -From: the package (.zip) to put back.' }
    $stage = Join-Path ([IO.Path]::GetTempPath()) ('claude-restore-' + [guid]::NewGuid().ToString('N'))
    try {
        [IO.Compression.ZipFile]::ExtractToDirectory((Resolve-Path -LiteralPath $From).ProviderPath, $stage)
        $manifestPath = Join-Path $stage 'manifest.json'
        if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw 'This is not a package made by backup.ps1 (no manifest). Nothing was restored.' }
        $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
        # Integrity first: nothing is written when a single file is missing, changed, outside the known folders, or points outside the folder.
        $known = '^(CLAUDE\.md|lessons\.md|backup-reviewed\.txt|keybindings\.json|project-copy\.json|protected-folders\.txt|known-projects\.txt|handoff-[^/\\]+\.md|settings\.json|settings\.local\.json|plugins/(installed_plugins|known_marketplaces)\.json|(agents|tools|hooks|commands|skills|rules|output-styles)/.+|projects/[^/]+/memory/.+)$'
        foreach ($file in $manifest.files) {
            $path = [string]$file.path
            if ([IO.Path]::IsPathRooted($path) -or $path -match '(^|[\\/])\.\.([\\/]|$)' -or ($path -replace '\\', '/') -notmatch $known) { throw "The package is damaged (it names a path it must not write: $path). Nothing was restored." }
            $staged = Join-Path $stage $path
            if (-not (Test-Path -LiteralPath $staged -PathType Leaf) -or (Get-FileHash -LiteralPath $staged -Algorithm SHA256).Hash -ne [string]$file.sha256) { throw "The package is damaged ($path does not match its record). Nothing was restored." }
        }
        if (-not (Test-Path -LiteralPath $Root -PathType Container)) { New-Item -ItemType Directory -Path $Root -Force | Out-Null }
        $Root = (Resolve-Path -LiteralPath $Root).ProviderPath
        $newHome = Split-Path -Parent $Root; $oldHome = [string]$manifest.home
        $moved = [bool]($oldHome -and $oldHome -ne $newHome)
        $pairs = if ($moved) { Get-HomePair $oldHome $newHome } else { @() }
        $oldCode = if ($moved) { Get-FolderCode $oldHome } else { '' }; $newCode = if ($moved) { Get-FolderCode $newHome } else { '' }
        # Everything is prepared first; only then is anything replaced.
        $plan = [Collections.Generic.List[object]]::new(); $renamed = 0; $dropped = [Collections.Generic.List[object]]::new()
        foreach ($file in $manifest.files) {
            $relative = ([string]$file.path) -replace '\\', '/'
            if ($moved -and $relative -match '^projects/([^/]+)/(.*)$' -and ($Matches[1] -eq $oldCode -or $Matches[1].StartsWith("$oldCode-", [StringComparison]::OrdinalIgnoreCase))) {
                $relative = "projects/$newCode$($Matches[1].Substring($oldCode.Length))/$($Matches[2])"; $renamed++
            }
            $staged = Join-Path $stage $file.path; $target = Join-Path $Root ($relative -replace '/', '\'); $text = $null
            if ($file.cleaned) {
                $data = Get-Content -LiteralPath $staged -Raw | ConvertFrom-Json -AsHashtable
                if ($moved) { Convert-HomePath $data $pairs }
                if (Test-Path -LiteralPath $target -PathType Leaf) {
                    try {
                        $current = Get-Content -LiteralPath $target -Raw | ConvertFrom-Json -AsHashtable
                        $clean = Copy-Deep $current
                        Hide-Node -Node $clean -Path '' -Removed ([Collections.Generic.List[string]]::new())
                        Merge-Marker -Package $data -Current $current -Clean $clean
                    } catch { Write-Debug "$relative on this PC cannot be read as JSON; its values are not carried over: $($_.Exception.Message)" }
                }
                $droppedHere = [Collections.Generic.List[object]]::new()
                Split-Marked -Node $data -Path '' -Dropped $droppedHere                              # nothing that still lacks its secret goes live
                foreach ($entry in $droppedHere) { $dropped.Add([ordered]@{ file = $relative; path = $entry.path; packaged = $entry.value }) }
                $text = $data | ConvertTo-Json -Depth 64
            }
            $plan.Add([pscustomobject]@{ Relative = $relative; Staged = $staged; Target = $target; Text = $text; Hash = [string]$file.sha256 })
        }
        $stampText = Get-Date -Format 'yyyy-MM-dd-HHmmss'
        $keepFolder = Join-Path $Root "backups\before-restore-$stampText"
        $written = 0; $same = 0; $kept = 0; $at = ''
        try {
            foreach ($one in $plan) {
                $at = $one.Relative
                if (Test-Path -LiteralPath $one.Target -PathType Leaf) {
                    $equal = if ($null -ne $one.Text) { [IO.File]::ReadAllText($one.Target) -ceq $one.Text } else { (Get-FileHash -LiteralPath $one.Target -Algorithm SHA256).Hash -eq $one.Hash }
                    if ($equal) { $same++; continue }
                    $copy = Join-Path $keepFolder ($one.Relative -replace '/', '\')
                    New-Item -ItemType Directory -Path (Split-Path -Parent $copy) -Force | Out-Null
                    Copy-Item -LiteralPath $one.Target -Destination $copy
                    $kept++
                }
                New-Item -ItemType Directory -Path (Split-Path -Parent $one.Target) -Force | Out-Null
                $temp = "$($one.Target).restoring"
                if ($null -ne $one.Text) { [IO.File]::WriteAllText($temp, $one.Text, $utf8) } else { Copy-Item -LiteralPath $one.Staged -Destination $temp -Force }
                [IO.File]::Move($temp, $one.Target, $true)                                           # the file is the old one or the new one, never half of it
                $written++
            }
        } catch {
            [Console]::Error.WriteLine("RESTORE STOPPED at $at : $($_.Exception.Message)")
            [Console]::Error.WriteLine("Written so far: $written of $($plan.Count) file(s); every replaced file has a copy in backups\before-restore-$stampText. Nothing is half-written. Fix the cause (a program holding that file open?) and run the same -Restore again: it continues where it stopped.")
            exit 1
        }
        $notes = Join-Path $Root 'backups\restored-notes'
        New-Item -ItemType Directory -Path $notes -Force | Out-Null
        foreach ($name in 'mcp-servers.json', 'RESTORE.txt') { if (Test-Path -LiteralPath (Join-Path $stage $name)) { Copy-Item -LiteralPath (Join-Path $stage $name) -Destination (Join-Path $notes $name) -Force } }
        $again = Join-Path $notes 'enter-again.json'
        if ($dropped.Count) { Write-Whole $again ($dropped.ToArray() | ConvertTo-Json -Depth 64 -AsArray) } elseif (Test-Path -LiteralPath $again -PathType Leaf) { Remove-Item -LiteralPath $again -Force }      # only this tool's own note of an earlier restore
        "restored into $Root | written: $written | already the same: $same | replaced files first copied to backups\before-restore-$stampText : $kept"
        if ($moved) { "paths moved from $oldHome to $newHome in the settings files; memory folders renamed for the new user folder: $renamed file(s)" }
        'A setting that exists only on this PC and not in the package is no longer in the restored file; its old file is in the copy folder above.'
        if ($dropped.Count) { "ENTER AGAIN: $($dropped.Count) entr$(if ($dropped.Count -eq 1) { 'y lacks' } else { 'ies lack' }) a secret and $(if ($dropped.Count -eq 1) { 'was' } else { 'were' }) left out of the live files (nothing half-filled runs); as packaged they are in backups\restored-notes\enter-again.json: $(@($dropped | ForEach-Object { "$($_.file): $($_.path)" }) -join ', ')" }
        $serverSecrets = @(@($manifest.removedSecrets) | Where-Object { "$_".StartsWith('mcp-servers.') })
        if ($serverSecrets.Count) { "ENTER AGAIN when the MCP servers are added: $($serverSecrets -join ', ')" }
        if (@($manifest.leftOut).Count) { "NOT IN THE PACKAGE (left out because their name says they hold a secret, or they hold a private key): $(@($manifest.leftOut) -join ', ')" }
        if (@($manifest.skillsToDownload).Count) { "DOWNLOAD AGAIN: $(@($manifest.skillsToDownload | ForEach-Object { "$($_.name) from $($_.address)" }) -join ', ')" }
        if ([string]$manifest.mcpList -eq 'UNREADABLE') { 'THE MCP SERVER LIST WAS NOT IN THIS PACKAGE (it could not be read when the package was made).' }
        elseif (@($manifest.mcpServers).Count) { "ADD AGAIN from backups\restored-notes\mcp-servers.json: $(@($manifest.mcpServers) -join ', ')" }
        'Then run rules-check.ps1 and start a new session.'
    } finally { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
    exit 0
}

# ---------------------------------------------------------------------------------------------------------------
# -SelfTest: made-up folders in the temp folder; never the real ~/.claude. Run it after any change to this file.
# ---------------------------------------------------------------------------------------------------------------
$pwsh = (Get-Process -Id $PID).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ('backup selftest ' + [char]0x15F + [char]0x11F + ' ' + [guid]::NewGuid().ToString('N'))     # spaces and non-ASCII letters on purpose
$script:fails = 0
function Check([string]$What, [bool]$Ok) { if ($Ok) { "ok    $What" } else { "FAIL  $What"; $script:fails++ } }
function Invoke-Self([string[]]$A) {
    $out = & $pwsh -NoProfile -File $PSCommandPath @A 2>&1
    [pscustomobject]@{ Code = $LASTEXITCODE; Out = ($out | Out-String) }
}
function Write-Text([string]$Path, [string]$Text) { New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null; [IO.File]::WriteAllText($Path, $Text, $utf8) }
function Read-Zip([string]$Zip, [string]$Into) { [IO.Compression.ZipFile]::ExtractToDirectory($Zip, $Into); @(Get-ChildItem -LiteralPath $Into -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($Into.Length + 1) }) }
function Get-Zip([string]$Folder) { @(Get-ChildItem -LiteralPath $Folder -File -Filter 'claude-backup-*.zip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTimeUtc, Name -Descending) }
try {
    $homeA = Join-Path $work 'ali'; $rootA = Join-Path $homeA '.claude'; $stateA = Join-Path $homeA '.claude.json'; $packs = Join-Path $work 'packs'
    $homeAForward = $homeA -replace '\\', '/'; $homeABash = '/' + $homeAForward.Substring(0, 1).ToLowerInvariant() + $homeAForward.Substring(2)
    $codeA = $homeA -replace '[^A-Za-z0-9]', '-'
    $rulesText = "# rules`n" + [char]0xE7 + [char]0x11F + [char]0x131 + ' top tier'
    $fakeToken = 'ghp' + '_abcdefghijklmnopqrstuvwxyz0123456789'      # put together here so that this file itself never looks as if it held a secret
    $longPlain = 'a8Kd92LmPq0ZxY7vBn3Tr5WsQe1'                      # 27 generated-looking characters under an ordinary name
    $withSlash = 'AbCdEfGh1234/IjKlMnOp5678+QrStUvWx90YzAb'          # 40 characters with / and +
    Write-Text (Join-Path $rootA 'CLAUDE.md') $rulesText
    Write-Text (Join-Path $rootA 'lessons.md') 'lesson one'
    Write-Text (Join-Path $rootA 'agents\a.md') 'agent a'
    Write-Text (Join-Path $rootA 'tools\t.ps1') "'tool'"
    Write-Text (Join-Path $rootA 'hooks\h.ps1') "'hook'"
    Write-Text (Join-Path $rootA 'commands\c.md') 'command c'
    Write-Text (Join-Path $rootA 'rules\r.md') 'a rule file'
    Write-Text (Join-Path $rootA 'output-styles\o.md') 'an output style'
    Write-Text (Join-Path $rootA 'keybindings.json') '{"bindings":[]}'
    Write-Text (Join-Path $rootA 'skills\s1\SKILL.md') 'skill one'
    Write-Text (Join-Path $rootA 'skills\s1\.git\config') 'git internals must not travel'
    Write-Text (Join-Path $rootA 'skills\s1\.env') 'DB_PASSWORD=ENVFILE_FAKE_A1'
    Write-Text (Join-Path $rootA 'tools\id.pem') 'PEMFILE_FAKE_A2'
    Write-Text (Join-Path $rootA 'skills\s1\token.json') '{"t":"TOKFILE_FAKE_A3"}'
    Write-Text (Join-Path $rootA "projects\$codeA-Documents-app\memory\MEMORY.md") 'memory note'
    Write-Text (Join-Path $rootA "projects\$codeA-Documents-app\abc.jsonl") 'TRANSCRIPT_MUST_NOT_TRAVEL'
    Write-Text (Join-Path $rootA '.credentials.json') '{"claudeAiOauth":"CRED_FAKE_000"}'
    Write-Text (Join-Path $rootA 'plugins\installed_plugins.json') ('{"plugins":{"x@y":[{"version":"1","installPath":"' + $homeAForward + '/.claude/plugins/cache/x/skills/task-management-helper/run.ps1"}]}}')
    Write-Text (Join-Path $rootA 'plugins\cache\big.bin') 'PLUGIN_DOWNLOAD_MUST_NOT_TRAVEL'
    $settingsA = [ordered]@{
        env = [ordered]@{ FOO_TOKEN = 'TOK_FAKE_111'; PLAIN = 'hello'; LOOKS = $fakeToken; BUILD_KEY = 'KEY_FAKE_222'; DB_PASS = 'DBPASS_FAKE_B1'; MYSQL_PWD = 'PWD_FAKE_B2'; GITHUB_PAT = 'PAT_FAKE_B3'; SIGNING_PASSPHRASE = 'PHRASE_FAKE_B4'
            NEUTRAL = $longPlain; BLOB = $withSlash; MAX_THINKING_TOKENS = '31999'; MODEL = 'claude-opus-5-5'; REF = '${MY_TOKEN_REF}'; TOOLS = 'C:\Program Files\tools'; nested = [ordered]@{ deep = [ordered]@{ licenseKey = 'LIC_FAKE_B5' } } }
        customHeaders = [ordered]@{ 'X-Api-Key' = 'HDR_FAKE_B6'; Accept = 'application/json'; Authorization = 'Bearer ${API_TOKEN}' }
        pairs = @([ordered]@{ name = 'X-Api-Key'; value = 'PAIR_FAKE_B7' })
        apiKeyHelper = "$homeAForward/.claude/tools/key-helper.ps1"
        permissions = [ordered]@{ allow = @('Bash(ls:*)', 'mcp__context7__resolve-library-id', 'Bash(task-master-orchestrator run:*)'); deny = @('Bash(git push *--force*)', 'Bash(gh auth token*)') }
        hooks = [ordered]@{ PreToolUse = @([ordered]@{ matcher = 'Bash'; hooks = @(
                        [ordered]@{ type = 'command'; command = 'pwsh.exe'; args = @('-NoProfile', '-File', "$homeAForward/.claude/hooks/h.ps1", '--token', 'HOOKARG_FAKE_B8') },
                        [ordered]@{ type = 'command'; command = "bash $homeABash/.claude/hooks/fmt.sh" },
                        [ordered]@{ type = 'command'; command = "curl -H 'X-API-Key: CMD_FAKE_B9' -u admin:CURL_FAKE_C1 https://x.invalid/?pat=QPAT_FAKE_C2" },
                        [ordered]@{ type = 'command'; command = 'pwsh.exe'; args = @('-NoProfile', '-File', "$homeAForward/.claude/hooks/h.ps1") }) }) }
        docs = "file:///$homeAForward/.claude/docs/x.html"
        note = 'see https://example.invalid/api?token=URLTOK_FAKE_333&x=1 and postgres://u:P@SS_FAKE_C3@db.invalid/x ; Bearer authentication is used'
        other = "$homeAForward" + 'ce/other-user-folder'
    }
    Write-Text (Join-Path $rootA 'settings.json') ($settingsA | ConvertTo-Json -Depth 16)
    $stateText = [ordered]@{
        oauthAccount = [ordered]@{ emailAddress = 'someone@example.invalid' }
        mcpServers = [ordered]@{
            demo = [ordered]@{ command = 'npx'; args = @('-y', '@scope/pkg-mcp', '--api-key', 'ARGKEY_FAKE_444', '--url=https://x.invalid/?token=URLTOK_FAKE_555', '-H', 'X-Thing: HDR_FAKE_666', '-e', 'MY_API_KEY=EARG_FAKE_D1', '--env', 'PASSWORD=EARG_FAKE_D2', '/token:WIN_FAKE_D3', '--auth-mode', 'oauth', '--author=me', '-KeyName', 'build', '--port', '8080', 'POSITIONAL0FAKE0D4x9y8z7w6v5')
                env = [ordered]@{ DEMO_API_KEY = 'ENVKEY_FAKE_777'; VAULT_PATH = 'C:\notes'; pat = 'MCPPAT_FAKE_D5' }; headers = [ordered]@{ Authorization = 'Bearer HDR_FAKE_888' } }
            line = [ordered]@{ command = 'npx -y pkg --token LINE_FAKE_D6'; args = @('npx -y pkg --api-key ONESTR_FAKE_D7') }
            web = [ordered]@{ type = 'http'; url = 'https://mcp.invalid/api/mcp/s/PathKey0Fake0D8abcdefgh12345/mcp?code=QCODE_FAKE_D9&k=QK_FAKE_E1'; pwd = 'MCPPWD_FAKE_E2' }
            cache = [ordered]@{ command = 'redis-mcp'; args = @('redis://:REDIS_FAKE_E3@cache.invalid:6379', 'https://TOKEN0FAKE0E4@host.invalid/x', 'Server=db;Password=CONN_FAKE_E5;') }
        }
        projects = [ordered]@{ 'C:/p1' = [ordered]@{ mcpServers = [ordered]@{ local1 = [ordered]@{ command = 'x'; env = [ordered]@{ PASSWORD = 'LOCALPW_FAKE_999' } } } } }
    } | ConvertTo-Json -Depth 16
    Write-Text $stateA $stateText
    $fakes = 'CRED_FAKE_000', 'TOK_FAKE_111', $fakeToken, 'KEY_FAKE_222', 'URLTOK_FAKE_333', 'ARGKEY_FAKE_444', 'URLTOK_FAKE_555', 'HDR_FAKE_666', 'ENVKEY_FAKE_777', 'HDR_FAKE_888', 'LOCALPW_FAKE_999',
    'ENVFILE_FAKE_A1', 'PEMFILE_FAKE_A2', 'TOKFILE_FAKE_A3', 'DBPASS_FAKE_B1', 'PWD_FAKE_B2', 'PAT_FAKE_B3', 'PHRASE_FAKE_B4', 'LIC_FAKE_B5', 'HDR_FAKE_B6', 'PAIR_FAKE_B7', 'HOOKARG_FAKE_B8', 'CMD_FAKE_B9', 'CURL_FAKE_C1', 'QPAT_FAKE_C2', 'SS_FAKE_C3', $longPlain, $withSlash,
    'EARG_FAKE_D1', 'EARG_FAKE_D2', 'WIN_FAKE_D3', 'POSITIONAL0FAKE0D4x9y8z7w6v5', 'MCPPAT_FAKE_D5', 'LINE_FAKE_D6', 'ONESTR_FAKE_D7', 'PathKey0Fake0D8abcdefgh12345', 'QCODE_FAKE_D9', 'QK_FAKE_E1', 'MCPPWD_FAKE_E2', 'REDIS_FAKE_E3', 'TOKEN0FAKE0E4', 'CONN_FAKE_E5',
    'someone@example.invalid', 'TRANSCRIPT_MUST_NOT_TRAVEL', 'PLUGIN_DOWNLOAD_MUST_NOT_TRAVEL', 'git internals must not travel'

    $a = Invoke-Self '-Make', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    $zip = Get-Zip $packs
    Check 'make writes one package (folders with spaces and non-ASCII letters)' ($a.Code -eq 0 -and $zip.Count -eq 1)
    $open = Join-Path $work 'opened'
    $inside = Read-Zip $zip[0].FullName $open
    $want = 'CLAUDE.md', 'lessons.md', 'agents\a.md', 'tools\t.ps1', 'hooks\h.ps1', 'commands\c.md', 'rules\r.md', 'output-styles\o.md', 'keybindings.json', 'skills\s1\SKILL.md', "projects\$codeA-Documents-app\memory\MEMORY.md", 'settings.json', 'plugins\installed_plugins.json', 'mcp-servers.json', 'manifest.json', 'RESTORE.txt'
    Check 'the package holds rules, agents, tools, guards, commands, rule files, output styles, key bindings, skills, memory, settings, plugin list, MCP list, notes' (-not ($want | Where-Object { $_ -notin $inside }))
    Check 'the login file, transcripts, plugin downloads, .git folders and files named like a secret are not in it' (-not ($inside | Where-Object { $_ -match 'credentials|\.jsonl$|cache|\.git\\|\.env$|\.pem$|token\.json$' }))
    $allText = ($inside | ForEach-Object { [IO.File]::ReadAllText((Join-Path $open $_)) }) -join "`n"
    $leaked = @($fakes | Where-Object { $allText.Contains($_) })
    Check "none of $($fakes.Count) made-up secrets, account details or excluded contents is anywhere in the package (found: $($leaked -join ', '))" ($leaked.Count -eq 0)
    $packed = Get-Content -LiteralPath (Join-Path $open 'settings.json') -Raw | ConvertFrom-Json -AsHashtable
    Check 'what is not secret in the settings stays exactly as it was' ($packed.env.PLAIN -eq 'hello' -and $packed.env.MAX_THINKING_TOKENS -eq '31999' -and $packed.env.MODEL -eq 'claude-opus-5-5' -and $packed.env.REF -eq '${MY_TOKEN_REF}' -and $packed.env.TOOLS -eq 'C:\Program Files\tools' -and
        $packed.customHeaders.Accept -eq 'application/json' -and $packed.customHeaders.Authorization -eq 'Bearer ${API_TOKEN}' -and $packed.apiKeyHelper -eq "$homeAForward/.claude/tools/key-helper.ps1" -and
        ($packed.permissions.allow -join '|') -ceq 'Bash(ls:*)|mcp__context7__resolve-library-id|Bash(task-master-orchestrator run:*)' -and $packed.permissions.deny[1] -eq 'Bash(gh auth token*)' -and
        $packed.hooks.PreToolUse[0].hooks[0].args[2] -eq "$homeAForward/.claude/hooks/h.ps1" -and $packed.hooks.PreToolUse[0].hooks[1].command -eq "bash $homeABash/.claude/hooks/fmt.sh" -and "$($packed.note)" -match 'Bearer authentication is used' -and "$($packed.note)" -match '&x=1')
    $packedPlugins = Get-Content -LiteralPath (Join-Path $open 'plugins\installed_plugins.json') -Raw
    Check 'a path with "sk-" inside a word is not taken for a token' ($packedPlugins -match 'task-management-helper/run\.ps1')
    $packedMcp = Get-Content -LiteralPath (Join-Path $open 'mcp-servers.json') -Raw | ConvertFrom-Json -AsHashtable
    $demoArgs = $packedMcp.user.demo.args -join ' '
    Check 'the MCP list keeps what is needed to set a server up again: command, package, flags, plain values, paths' ($packedMcp.user.demo.command -eq 'npx' -and $demoArgs -match '^-y @scope/pkg-mcp --api-key ' -and $demoArgs -match '--auth-mode oauth --author=me -KeyName build --port 8080' -and
        $packedMcp.user.demo.env.VAULT_PATH -eq 'C:\notes' -and $packedMcp.user.web.type -eq 'http' -and "$($packedMcp.user.web.url)" -match '^https://mcp\.invalid/api/mcp/s/' -and $packedMcp.user.cache.command -eq 'redis-mcp' -and $packedMcp.local.'C:/p1'.local1.command -eq 'x')
    $manifest = Get-Content -LiteralPath (Join-Path $open 'manifest.json') -Raw | ConvertFrom-Json
    $restoreNote = Get-Content -LiteralPath (Join-Path $open 'RESTORE.txt') -Raw
    Check 'removed secrets are listed by name, and files left out are named, in the package''s own notes' (@($manifest.removedSecrets) -contains 'settings.json.env.FOO_TOKEN' -and @($manifest.removedSecrets) -contains 'mcp-servers.user.demo.env.DEMO_API_KEY' -and $restoreNote -match 'FOO_TOKEN' -and
        @($manifest.leftOut) -contains 'skills/s1/.env' -and @($manifest.leftOut) -contains 'tools/id.pem' -and $restoreNote -match 'id\.pem' -and $a.Out -match 'left out')
    $report = Get-Content -LiteralPath (Join-Path $rootA 'backups\backup-report.json') -Raw | ConvertFrom-Json
    Check 'a report of the run is left where the session-start check reads it' ($report.ok -eq $true -and $report.package -eq $zip[0].Name)

    $b = Invoke-Self '-Check', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    Write-Text (Join-Path $rootA "projects\$codeA-Documents-app\memory\new.md") 'a new memory note'
    $c = Invoke-Self '-Check', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    $c2 = Invoke-Self '-MakeIfDue', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    $c3 = Invoke-Self '-MakeIfDue', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    Check 'check says current right after a package and due after a change; make-if-due makes exactly one more' ($b.Code -eq 0 -and $c.Code -eq 2 -and $c2.Code -eq 0 -and $c3.Code -eq 0 -and (Get-Zip $packs).Count -eq 2 -and $c3.Out -match 'current')

    # a new PC with another user name: nothing there yet
    $homeB = Join-Path $work 'veli'; $rootB = Join-Path $homeB '.claude'; $codeB = $homeB -replace '[^A-Za-z0-9]', '-'
    $homeBForward = $homeB -replace '\\', '/'; $homeBBash = '/' + $homeBForward.Substring(0, 1).ToLowerInvariant() + $homeBForward.Substring(2)
    $d = Invoke-Self '-Restore', '-From', $zip[0].FullName, '-Root', $rootB
    $sameRules = (Test-Path -LiteralPath (Join-Path $rootB 'CLAUDE.md')) -and ([IO.File]::ReadAllText((Join-Path $rootB 'CLAUDE.md')) -ceq $rulesText)
    $restored = if (Test-Path -LiteralPath (Join-Path $rootB 'settings.json')) { Get-Content -LiteralPath (Join-Path $rootB 'settings.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{} }
    Check 'restore on a new PC brings the files back unchanged' ($d.Code -eq 0 -and $sameRules -and (Test-Path -LiteralPath (Join-Path $rootB 'skills\s1\SKILL.md')))
    $liveB = @($restored.hooks.PreToolUse[0].hooks)
    Check 'restore moves the old user folder to the new one: Windows and Git Bash spellings, a file:/// address, and the memory folder''s name' ($liveB.Count -eq 2 -and "$($liveB[1].args[2])" -eq "$homeBForward/.claude/hooks/h.ps1" -and "$($liveB[0].command)" -eq "bash $homeBBash/.claude/hooks/fmt.sh" -and
        "$($restored.docs)" -eq "file:///$homeBForward/.claude/docs/x.html" -and (Test-Path -LiteralPath (Join-Path $rootB "projects\$codeB-Documents-app\memory\MEMORY.md")) -and $d.Out -match 'memory folders renamed')
    Check 'a folder whose name only starts like the old user folder is left alone' ("$($restored.other)" -eq ("$homeAForward" + 'ce/other-user-folder'))
    $againB = Join-Path $rootB 'backups\restored-notes\enter-again.json'
    $againPaths = if (Test-Path -LiteralPath $againB) { @((Get-Content -LiteralPath $againB -Raw | ConvertFrom-Json) | ForEach-Object { "$($_.file): $($_.path)" }) } else { @() }
    $liveText = (@(Get-ChildItem -LiteralPath $rootB -Recurse -File -Filter '*.json' | Where-Object { $_.FullName -notmatch '\\backups\\' } | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n")
    Check 'on a new PC nothing that lacks its secret goes live: no marker in any restored settings file; the entries are named and kept, as packaged, in the notes' (-not $liveText.Contains('removed-by-backup') -and -not $restored.env.Contains('FOO_TOKEN') -and $restored.env.PLAIN -eq 'hello' -and -not $restored.Contains('note') -and
        $againPaths -contains 'settings.json: env.FOO_TOKEN' -and $againPaths -contains 'settings.json: hooks.PreToolUse[0].hooks[0]' -and $againPaths -contains 'settings.json: hooks.PreToolUse[0].hooks[2]' -and
        $d.Out -match 'ENTER AGAIN' -and $d.Out -match 'env\.FOO_TOKEN' -and $d.Out -match 'NOT IN THE PACKAGE' -and $d.Out -match 'demo' -and (Test-Path -LiteralPath (Join-Path $rootB 'rules\r.md')) -and (Test-Path -LiteralPath (Join-Path $rootB 'keybindings.json')))

    # the same PC: existing files that differ are kept, a secret already here is not replaced by a marker, and nothing is matched by position
    Write-Text (Join-Path $rootA 'CLAUDE.md') 'a newer local edit'
    $local = Get-Content -LiteralPath (Join-Path $rootA 'settings.json') -Raw | ConvertFrom-Json -AsHashtable
    $local.permissions.allow = @('mcp__context7__resolve-library-id', 'Bash(rm -rf *)', 'Bash(ls:*)')                 # reordered, with a rule the package never had
    $local.hooks.PreToolUse[0].hooks[0].args = @('-NoProfile', '-File', "$homeAForward/.claude/hooks/other.ps1", '--verbose', '--dry-run')
    Write-Text (Join-Path $rootA 'settings.json') ($local | ConvertTo-Json -Depth 16)
    $e = Invoke-Self '-Restore', '-From', $zip[0].FullName, '-Root', $rootA
    $keptCopy = @(Get-ChildItem -LiteralPath (Join-Path $rootA 'backups') -Recurse -File -Filter 'CLAUDE.md' -ErrorAction SilentlyContinue)
    $after = Get-Content -LiteralPath (Join-Path $rootA 'settings.json') -Raw | ConvertFrom-Json -AsHashtable
    Check 'restore over existing files first keeps a copy of what it replaces' ($e.Code -eq 0 -and $keptCopy.Count -eq 1 -and [IO.File]::ReadAllText($keptCopy[0].FullName) -ceq 'a newer local edit' -and [IO.File]::ReadAllText((Join-Path $rootA 'CLAUDE.md')) -ceq $rulesText)
    Check 'a marker gives way to the secret this PC already has under the same name' ("$($after.env.FOO_TOKEN)" -eq 'TOK_FAKE_111' -and "$($after.env.BUILD_KEY)" -eq 'KEY_FAKE_222' -and "$($after.note)" -match 'URLTOK_FAKE_333')
    $liveA = @($after.hooks.PreToolUse[0].hooks)
    Check 'lists come back as packaged: no local value slips into another place; a handler whose secret has no matching local value is not switched on' (($after.permissions.allow -join '|') -ceq 'Bash(ls:*)|mcp__context7__resolve-library-id|Bash(task-master-orchestrator run:*)' -and
        $liveA.Count -eq 2 -and "$($liveA[0].command)" -eq "bash $homeABash/.claude/hooks/fmt.sh" -and ($liveA[1].args -join '|') -ceq "-NoProfile|-File|$homeAForward/.claude/hooks/h.ps1" -and
        -not [IO.File]::ReadAllText((Join-Path $rootA 'settings.json')).Contains('removed-by-backup') -and $e.Out -match 'ENTER AGAIN')

    # a restore that is stopped half way says so and can be run again
    $homeC = Join-Path $work 'cem'; $rootC = Join-Path $homeC '.claude'
    Write-Text (Join-Path $rootC 'lessons.md') 'held'
    $grip = [IO.File]::Open((Join-Path $rootC 'lessons.md'), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
    try { $f = Invoke-Self '-Restore', '-From', $zip[0].FullName, '-Root', $rootC } finally { $grip.Dispose() }
    $f2 = Invoke-Self '-Restore', '-From', $zip[0].FullName, '-Root', $rootC
    Check 'a restore stopped by a file another program holds says how far it got; the same call then completes it' ($f.Code -eq 1 -and $f.Out -match 'RESTORE STOPPED' -and $f.Out -match 'run the same -Restore again' -and $f2.Code -eq 0 -and [IO.File]::ReadAllText((Join-Path $rootC 'lessons.md')) -ceq 'lesson one' -and -not (Get-ChildItem -LiteralPath $rootC -Recurse -File -Filter '*.restoring'))

    # damaged packages: nothing is written
    $bad = Join-Path $work 'bad'; [IO.Compression.ZipFile]::ExtractToDirectory($zip[0].FullName, $bad)
    Write-Text (Join-Path $bad 'agents\a.md') 'tampered'
    $badZip = Join-Path $work 'bad.zip'; [IO.Compression.ZipFile]::CreateFromDirectory($bad, $badZip)
    $rootD = Join-Path $work 'deniz\.claude'
    $g = Invoke-Self '-Restore', '-From', $badZip, '-Root', $rootD
    $evil = Join-Path $work 'evil'; [IO.Compression.ZipFile]::ExtractToDirectory($zip[0].FullName, $evil)
    $evilManifest = Get-Content -LiteralPath (Join-Path $evil 'manifest.json') -Raw | ConvertFrom-Json -AsHashtable
    Write-Text (Join-Path $evil '.credentials.json') 'x'
    $evilManifest.files += [ordered]@{ path = '.credentials.json'; sha256 = (Get-FileHash -LiteralPath (Join-Path $evil '.credentials.json') -Algorithm SHA256).Hash; cleaned = $false }
    Write-Text (Join-Path $evil 'manifest.json') ($evilManifest | ConvertTo-Json -Depth 8)
    $evilZip = Join-Path $work 'evil.zip'; [IO.Compression.ZipFile]::CreateFromDirectory($evil, $evilZip)
    $g2 = Invoke-Self '-Restore', '-From', $evilZip, '-Root', $rootD
    $g3 = Invoke-Self '-Restore', '-From', (Join-Path $rootA 'settings.json'), '-Root', $rootD
    Check 'a changed package, a package that names a file it must not write, and a file that is no package are refused; nothing is written' ($g.Code -ne 0 -and $g2.Code -ne 0 -and $g3.Code -ne 0 -and -not (Test-Path -LiteralPath (Join-Path $rootD 'CLAUDE.md')) -and -not (Test-Path -LiteralPath (Join-Path $rootD '.credentials.json')))

    # settings or a state file that cannot be read
    $rootE = Join-Path $work 'ece\.claude'; $packsE = Join-Path $work 'packs E'
    Write-Text (Join-Path $rootE 'CLAUDE.md') 'x'; Write-Text (Join-Path $rootE 'settings.json') '{ "env": { "A_TOKEN": "BROKEN_FAKE_123" '
    $h = Invoke-Self '-Make', '-Root', $rootE, '-StateFile', (Join-Path $work 'none.json'), '-To', $packsE
    $reportE = Get-Content -LiteralPath (Join-Path $rootE 'backups\backup-report.json') -Raw | ConvertFrom-Json
    Check 'settings that cannot be read stop the package instead of travelling as they are, and the report says so' ($h.Code -ne 0 -and (Get-Zip $packsE).Count -eq 0 -and $reportE.ok -eq $false -and "$($reportE.error)" -match 'settings\.json')
    Write-Text (Join-Path $rootE 'settings.json') '{}'; Write-Text (Join-Path $work 'half.json') '{ "mcpServers": { "x": { "command": '
    $h2 = Invoke-Self '-Make', '-Root', $rootE, '-StateFile', (Join-Path $work 'half.json'), '-To', $packsE
    $openE = Join-Path $work 'opened E'; $null = Read-Zip (Get-Zip $packsE)[0].FullName $openE
    Check 'a state file that cannot be read is said aloud, never shown as "no servers"' ($h2.Code -eq 0 -and $h2.Out -match 'COULD NOT BE READ' -and (Get-Content -LiteralPath (Join-Path $openE 'RESTORE.txt') -Raw) -match 'COULD NOT BE READ')

    # a secret in a plain file is pointed out until it is reviewed
    Write-Text (Join-Path $rootA 'lessons.md') ('my key is sk' + '-abcdefghijklmnop1234567890')
    $i = Invoke-Self '-Make', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    $reportA = Get-Content -LiteralPath (Join-Path $rootA 'backups\backup-report.json') -Raw | ConvertFrom-Json
    Write-Text (Join-Path $rootA 'backup-reviewed.txt') "# looked at, harmless`nlessons.md`n"
    $i2 = Invoke-Self '-Make', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    Check 'a plain file that looks as if it holds a secret is pointed out, in the report too, until it is listed as reviewed' ($i.Code -eq 0 -and $i.Out -match 'LOOK AT THESE.*lessons\.md' -and @($reportA.suspects) -contains 'lessons.md' -and $i2.Out -notmatch 'LOOK AT THESE')

    # the unseen run (-MakeIfDue): a failure before the package step is recorded, and a run that finds the package current says that it ran
    $env:BACKUP_SELFTEST_FAIL = 'source'
    try { $m = Invoke-Self '-MakeIfDue', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs } finally { $env:BACKUP_SELFTEST_FAIL = $null }
    $reportM = Get-Content -LiteralPath (Join-Path $rootA 'backups\backup-report.json') -Raw | ConvertFrom-Json
    Check 'a failure before the package step of the unseen run reaches the report' ($m.Code -ne 0 -and $reportM.ok -eq $false -and "$($reportM.error)" -match 'before packing')
    $m2 = Invoke-Self '-MakeIfDue', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    $reportM2 = Get-Content -LiteralPath (Join-Path $rootA 'backups\backup-report.json') -Raw | ConvertFrom-Json
    Start-Sleep -Milliseconds 1100
    $m3 = Invoke-Self '-MakeIfDue', '-Root', $rootA, '-StateFile', $stateA, '-To', $packs
    $reportM3 = Get-Content -LiteralPath (Join-Path $rootA 'backups\backup-report.json') -Raw | ConvertFrom-Json
    Check 'a run that finds the package current records that it ran and names that package' ($m2.Code -eq 0 -and $reportM2.ok -eq $true -and $m3.Code -eq 0 -and $m3.Out -match [regex]::Escape("current: $($reportM2.package)") -and $reportM3.ok -eq $true -and
        $reportM3.package -eq $reportM2.package -and ([datetime]$reportM3.checked) -gt ([datetime]$reportM2.checked))

    # the second matrix: what an independent review planted in hook commands, MCP definitions, env values and plain files.
    # LEAK... must be gone; PLAIN... travels in a plain file and must be pointed out; LIMIT... looks like a word and stays (see the header).
    $homeR = Join-Path $work 'rana'; $rootR = Join-Path $homeR '.claude'; $stateR = Join-Path $homeR '.claude.json'; $packsR = Join-Path $work 'packs R'
    $homeRForward = $homeR -replace '\\', '/'
    $keyHead = '-----BEGIN ' + 'PRIVATE KEY-----'                    # put together here so that this file itself is not taken for a key file
    $idKey1 = '1eak0001-e29b-41d4-a716-446655440000'; $idKey2 = '1eak0002-e29b-41d4-a716-446655440000'; $idKey3 = '1eak0003-e29b-41d4-a716-446655440000'
    $random40 = 'LEAKr40Zx9Qw8Er7Ty6Ui5Op4As3Df2Gh1Jk0Lz9'
    $botHook = 'bot123456789' + ':' + 'LEAKtgAAHk3xQ9mZ7pL0tR4vW8yBnM3kJ6h'; $botMcp = 'bot123456789' + ':' + 'LEAKmcpAAHk3xQ9mZ7pL0tR4vW8yBnM3kJ6h'
    Write-Text (Join-Path $rootR 'CLAUDE.md') 'rules'
    Write-Text (Join-Path $rootR 'hooks\config.json') '{"apiKey":"PLAIN_HOOKCFG_03"}'
    Write-Text (Join-Path $rootR 'skills\s1\notes.md') "password: PLAIN_NOTEPW_05`nDB_PASSWORD=PLAIN_NOTEASSIGN_06"
    Write-Text (Join-Path $rootR 'skills\s1\howto.md') 'Set API_KEY=your-api-key-here and TOKEN=<token> first, then "password": "changeme123".'
    Write-Text (Join-Path $rootR 'skills\s1\key.txt') "$keyHead`nLEAK_SSHKEY_07"
    $quietHooks = @(
        "pwsh -NoProfile -File `"$homeRForward/.claude/skills/task-management-helper/run.ps1`" --keyboard-layout=tr",
        'mkdir -p logs/2024 && tsc -p tsconfig.json; docker run -p 8080:80 img',
        'npm run token:refresh  --silent',
        'curl -s "http://localhost:3000/hook?event=stop" -H "Content-Type: application/json"',
        'curl -s https://x.invalid/ -H "Authorization: Bearer $GH_TOKEN"',
        'curl -s "https://api.telegram.invalid/bot${TG_TOKEN}/sendMessage?chat_id=$TG_CHAT" -d text=done')
    $loudHooks = @(
        "curl -s -H 'X-API-Key: LEAK_S_CMDHDR_20' https://x.invalid/notify",
        'curl -u admin:LEAK_S_CURLU_21 https://x.invalid/',
        'curl -H "Authorization: token LEAK_S_AUTHTOKEN_22" https://x.invalid',
        '$env:NTFY_TOKEN=''LEAK_S_INLINEENV_23''; ntfy send',
        'notify.exe --token LEAK_S_FLAGSPACE_50 --title done',
        'notify.exe --password "LEAK_S_QUOTED_51"',
        'API_KEY="LEAK_S_QUOTEDEQ_52" notify.sh',
        'notify.exe -p LEAK_S_SHORTFLAG_53 --apikey LEAK_S_APIKEYSPACE_54',
        "curl -s -d `"text=done`" https://api.telegram.invalid/$botHook/sendMessage",
        'curl -X POST -d "{}" https://hooks.slack.invalid/services/T00000000/B00000000/LEAKslackXXXXXXXXXXXXXXXX',
        'curl -d "done" https://ntfy.invalid/LEAKntfyTopicZx9Qw8Er7Ty6',
        'curl -d ''{"token":"LEAK_S_JSONBODY_62"}'' http://localhost:8080/in')
    $ruleList = @('mcp__context7__resolve-library-id', 'mcp__00000000-0000-4000-8000-000000000001__guide', 'Bash(task-master-orchestrator run:*)', 'Bash(npm run token:refresh)', 'Bash(gh auth token:*)', 'WebFetch(domain:example.invalid)')
    $promptText = 'Never print a password: refuse. Use Bearer authentication.'
    $settingsR = [ordered]@{
        apiKeyHelper = "$homeRForward/.claude/tools/key-helper.ps1"; awsCredentialExport = 'aws configure export-credentials'; model = 'claude-opus-4-5-20251101'
        env = [ordered]@{
            MAX_THINKING_TOKENS = '31999'; ANTHROPIC_MODEL = 'sonnet[1m]'; NODE_OPTIONS = '--max-old-space-size=4096'; NO_PROXY = 'localhost,127.0.0.1'; TZ = 'Europe/Istanbul'; JAVA_HOME = 'C:\Program Files\Java\jdk-21'; REF = '${GITHUB_TOKEN}'
            SLACK_WEBHOOK_URL = 'https://hooks.slack.invalid/services/T000/B000/LEAKSWEBHOOK14abcdefgh'; REDIS_URL = 'redis://:LEAK_S_REDIS_15@cache.invalid:6379/0'; CONN = 'Server=db.invalid;User Id=sa;Password=LEAK_S_ADO_16;'
            SHORT_RANDOM = 'LEAKs17Ab9xQ2mZ7pL0tR4vW8yB'; AWS_LIKE = 'LEAKs18/abc+DEF/ghi0123456789jklMNOpqr+st'; licenseKey = 'LEAK_S_LICENSE_19'; PRODUCT_CODE = 'LEAK-A1B2-C3D4-E5F6'; PIN = 123456
            SERVICE_ID = $idKey1; NEUTRAL_LETTERS = 'LIMITlettersOnlyKeyAbcdefgh'; NEUTRAL_WORD = 'LIMIT_S_PLAINWORD_60'
        }
        permissions = [ordered]@{ allow = $ruleList; deny = @('Bash(gh auth token*)', 'Bash(curl -u admin:LEAK_R_RULELOGIN_70 https://x.invalid/api)', 'Bash(export API_TOKEN=LEAK_R_RULEENV_71)', 'Bash(wget --password=LEAK_R_RULEFLAG_72 https://x.invalid)', 'Bash(curl -H "X-Api-Key: LEAK_R_RULEHEAD_73" https://x.invalid)') }      # an "always allow" keeps the command as typed
        extraKnownMarketplaces = [ordered]@{ mk = [ordered]@{ source = [ordered]@{ source = 'git'; url = 'ssh://git@git.invalid/org/repo.git' } } }
        hooks = [ordered]@{
            PostToolUse = @([ordered]@{ matcher = 'Bash'; hooks = @(@($quietHooks | ForEach-Object { [ordered]@{ type = 'command'; command = $_ } }) + @([ordered]@{ type = 'prompt'; prompt = $promptText })) })
            Stop = @([ordered]@{ hooks = @(@($loudHooks | ForEach-Object { [ordered]@{ type = 'command'; command = $_ } }) + @([ordered]@{ type = 'command'; command = 'pwsh'; args = @('-File', 'x.ps1', '--auth-mode', 'oauth', '--author=me', '-KeyName', 'build', '--token', 'LEAK_S_ARGTOKEN_55') })) })
        }
        extra = @([ordered]@{ name = 'X-Api-Key'; value = 'LEAK_S_NAMEVALUE_24' })
    }
    Write-Text (Join-Path $rootR 'settings.json') ($settingsR | ConvertTo-Json -Depth 16)
    $quietServer = [ordered]@{ command = 'npx'; args = @('-y', '@scope/pkg@1.2.3', 'mcp-remote', 'https://mcp.ok.invalid/sse', '--transport', 'sse-only', '--port', '3000'); env = [ordered]@{ VAULT_PATH = 'C:\notes'; LOG_LEVEL = 'debug'; MODEL = 'claude-opus-4-5-20251101' } }
    $filesServer = [ordered]@{ command = 'npx'; args = @('-y', '@modelcontextprotocol/server-filesystem', 'C:\Users\someone\Documents\My Notes') }
    $stateTextR = [ordered]@{
        mcpServers = [ordered]@{
            a = [ordered]@{ command = 'docker'; args = @('run', '-i', '-e', 'MY_API_KEY=LEAK_M_ENVARG_30', '--env', 'PASSWORD=LEAK_M_ENVARG_31', 'img') }
            b = [ordered]@{ command = 'cmd'; args = @('/c', 'npx -y pkg --api-key LEAK_M_ONESTRING_32') }
            c = [ordered]@{ command = 'npx -y pkg --token LEAK_M_CMDSTRING_33' }
            d = [ordered]@{ type = 'http'; url = 'https://mcp.zap.invalid/api/mcp/s/LEAKm34Zx9Qw8Er7Ty6Ui5Op4As3Df2Gh1/mcp' }
            e = [ordered]@{ type = 'http'; url = 'https://x.invalid/mcp?pat=LEAK_M_QPAT_35&code=LEAK_M_QCODE_36&k=LEAK_M_QK_37' }
            f = [ordered]@{ type = 'sse'; url = 'https://x.invalid'; customHeaders = [ordered]@{ 'X-Tenant-Id' = 'LEAK_M_CUSTHDR_38' }; pat = 'LEAK_M_PATKEY_39'; pwd = 'LEAK_M_PWDKEY_40' }
            g = [ordered]@{ command = 'npx'; args = @('-y', 'pkg', '--header=X-API-Key: LEAK_M_HDREQ_42', '/token:LEAK_M_WINFLAG_43', '--password', 'LEAK_M_OK_44') }
            h = [ordered]@{ command = 'npx'; args = @('pkg', 'postgres://dbuser:LEAK_M_P@SS_45@db.invalid/x', 'https://LEAKm46usertokenonly@git.invalid/r.git') }
            i = [ordered]@{ type = 'http'; url = 'https://x.invalid'; headers = [ordered]@{ Authorization = 'Bearer ${API_TOKEN}'; Accept = 'application/json'; 'X-Other' = 'LEAK_M_OTHERHDR_47' } }
            j = [ordered]@{ command = 'x'; env = [ordered]@{ nested = [ordered]@{ deep = 'LEAKm48Ab9xQ2mZ7pL0tR4vW8yBnM3kJ6hG5fD' }; SERVICE_ID = $idKey2; WORD = 'LIMIT_M_ENVPLAINWORD_61' }; environmentVariables = [ordered]@{ FOO = 'LEAKm49Ab9xQ2mZ7pL0tR4vW8yBnM3kJ6hG5fD' } }
            k = [ordered]@{ command = 'npx'; args = @('pkg', '--pass', 'LEAK_M_PASSFLAG_56', '-p', 'LEAK_M_SHORTP_57', '--auth', 'LEAK_M_AUTHFLAG_58', '-u', 'admin:LEAK_M_LOGIN_63', $idKey3, '--vault', 'C:\notes\vault one'); inputs = @([ordered]@{ id = 'x'; value = $random40 }); options = [ordered]@{ list = @([ordered]@{ k = ($random40 + 'B') }) } }
            quiet = $quietServer; files = $filesServer
            tg = [ordered]@{ type = 'http'; url = "https://api.telegram.invalid/$botMcp/mcp" }
        }
        projects = [ordered]@{ 'C:/p1' = [ordered]@{ mcpServers = [ordered]@{ l = [ordered]@{ command = 'x'; env = [ordered]@{ DB_PASS = 'LEAK_M_LOCALPASS_59' } } } } }
    } | ConvertTo-Json -Depth 16
    Write-Text $stateR $stateTextR
    $r = Invoke-Self '-Make', '-Root', $rootR, '-StateFile', $stateR, '-To', $packsR
    $openR = Join-Path $work 'opened R'
    $insideR = if ((Get-Zip $packsR).Count) { Read-Zip (Get-Zip $packsR)[0].FullName $openR } else { @() }
    $allTextR = ($insideR | ForEach-Object { [IO.File]::ReadAllText((Join-Path $openR $_)) }) -join "`n"
    $leakedR = @([regex]::Matches($allTextR, 'LEAK[\w-]*') | ForEach-Object { $_.Value } | Sort-Object -Unique) + @($idKey1, $idKey2, $idKey3 | Where-Object { $allTextR.Contains($_) })
    Check "the second matrix: no planted secret is anywhere in the package (found: $($leakedR -join ', '))" ($r.Code -eq 0 -and $insideR.Count -gt 0 -and $leakedR.Count -eq 0)
    $packedR = if (Test-Path -LiteralPath (Join-Path $openR 'settings.json')) { Get-Content -LiteralPath (Join-Path $openR 'settings.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{ env = @{}; permissions = @{}; hooks = @{ PostToolUse = @(@{ hooks = @() }) }; extraKnownMarketplaces = @{ mk = @{ source = @{} } } } }
    $quietBack = @($packedR.hooks.PostToolUse[0].hooks | ForEach-Object { if ($_.Contains('command')) { $_.command } else { $_.prompt } })
    Check 'the second matrix: what holds no secret stays exactly as it was (env values, permission rules, a login name without a password, hook commands byte for byte, a prompt)' ($packedR.env.MAX_THINKING_TOKENS -eq '31999' -and $packedR.env.ANTHROPIC_MODEL -eq 'sonnet[1m]' -and
        $packedR.env.NODE_OPTIONS -eq '--max-old-space-size=4096' -and $packedR.env.NO_PROXY -eq 'localhost,127.0.0.1' -and $packedR.env.TZ -eq 'Europe/Istanbul' -and $packedR.env.JAVA_HOME -eq 'C:\Program Files\Java\jdk-21' -and $packedR.env.REF -eq '${GITHUB_TOKEN}' -and
        "$($packedR.env.PIN)" -eq $marker -and ($packedR.permissions.allow -join '|') -ceq ($ruleList -join '|') -and $packedR.extraKnownMarketplaces.mk.source.url -eq 'ssh://git@git.invalid/org/repo.git' -and
        ($quietBack -join "`n") -ceq ((@($quietHooks) + $promptText) -join "`n") -and $packedR.apiKeyHelper -eq "$homeRForward/.claude/tools/key-helper.ps1" -and $packedR.awsCredentialExport -eq 'aws configure export-credentials')
    $packedMcpR = if (Test-Path -LiteralPath (Join-Path $openR 'mcp-servers.json')) { Get-Content -LiteralPath (Join-Path $openR 'mcp-servers.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{ user = @{} } }
    Check 'the second matrix: an MCP server without a secret comes back whole, a header that names a variable stays' ((Get-Json $packedMcpR.user.quiet) -ceq (Get-Json $quietServer) -and (Get-Json $packedMcpR.user.files) -ceq (Get-Json $filesServer) -and
        "$($packedMcpR.user.i.headers.Authorization)" -eq 'Bearer ${API_TOKEN}' -and "$($packedMcpR.user.i.headers.Accept)" -eq 'application/json' -and "$($packedMcpR.user.k.args[-1])" -eq 'C:\notes\vault one')
    $manifestR = if (Test-Path -LiteralPath (Join-Path $openR 'manifest.json')) { Get-Content -LiteralPath (Join-Path $openR 'manifest.json') -Raw | ConvertFrom-Json } else { $null }
    Check 'the second matrix: a file with a private key is left out; plain files that give a secret-sounding name a value are pointed out; a how-to with placeholders is not' ($insideR -notcontains 'skills\s1\key.txt' -and
        (@($manifestR.leftOut) -join '|') -match 'skills/s1/key\.txt' -and @($manifestR.suspects) -contains 'hooks/config.json' -and @($manifestR.suspects) -contains 'skills/s1/notes.md' -and @($manifestR.suspects) -notcontains 'skills/s1/howto.md' -and $r.Out -match 'LOOK AT THESE')
    $homeS = Join-Path $work 'sami'; $rootS = Join-Path $homeS '.claude'; $homeSForward = $homeS -replace '\\', '/'
    $s = if ((Get-Zip $packsR).Count) { Invoke-Self '-Restore', '-From', (Get-Zip $packsR)[0].FullName, '-Root', $rootS } else { [pscustomobject]@{ Code = 1; Out = '' } }
    $settingsTextS = if (Test-Path -LiteralPath (Join-Path $rootS 'settings.json')) { [IO.File]::ReadAllText((Join-Path $rootS 'settings.json')) } else { '{}' }
    $restoredS = $settingsTextS | ConvertFrom-Json -AsHashtable
    $liveS = if ($restoredS.Contains('hooks') -and $restoredS.hooks.Contains('PostToolUse')) { @($restoredS.hooks.PostToolUse[0].hooks) } else { @() }
    $stillLive = @($restoredS.env.Keys | Sort-Object) -join ','
    Check "the second matrix restored on a new PC: only what is complete is live (env: $stillLive)" ($s.Code -eq 0 -and -not $settingsTextS.Contains('removed-by-backup') -and
        $stillLive -ceq 'ANTHROPIC_MODEL,JAVA_HOME,MAX_THINKING_TOKENS,NEUTRAL_LETTERS,NEUTRAL_WORD,NO_PROXY,NODE_OPTIONS,REF,TZ' -and -not $restoredS.hooks.Contains('Stop') -and $liveS.Count -eq 7 -and
        "$($liveS[0].command)" -ceq $quietHooks[0].Replace($homeRForward, $homeSForward) -and "$($liveS[6].prompt)" -ceq $promptText -and ($restoredS.permissions.allow -join '|') -ceq ($ruleList -join '|') -and
        $s.Out -match 'ENTER AGAIN' -and (Test-Path -LiteralPath (Join-Path $rootS 'backups\restored-notes\enter-again.json')))

    # the third matrix (findings M1-M4 and M6-M8 of an independent review): secrets in a PowerShell header table, in an address without
    # a scheme, in an escaped JSON body and in a one-line server command must be gone; and everything that holds no secret
    # must come back byte for byte, because a restore leaves a changed hook or status line out of the live settings.
    $homeT = Join-Path $work 'tuna'; $rootT = Join-Path $homeT '.claude'; $stateT = Join-Path $homeT '.claude.json'; $packsT = Join-Path $work 'packs T'
    $plant = 'LEAK' + 'q7Zx2Lm9'; $shortPlant = 'LEAK' + 'h7Kq2mZ9'; $shortPlant2 = 'LEAK' + 'j4Wd8nR5'; $lowPlant = 'leak' + 'h7kq2mz9'      # put together here; the short ones pass as a plain word on their own
    $sule = [string][char]0x15F + 'ule'; $gorev = 'G' + [char]0xF6 + 'rev'; $kasa = 'D:\Notes\My ' + [char]0x15F + ' Vault'
    Write-Text (Join-Path $rootT 'CLAUDE.md') 'rules'
    $plainHooks = @(
        'python -u C:/Users/ali/.claude/hooks/notify.py',
        'python -u "C:/Users/ali/.claude/hooks/notify.py"',
        'TOKEN=$(cat ~/.config/ntfy-token) curl -s -H "Authorization: Bearer $TOKEN" https://ntfy.sh/$TOPIC',
        'curl -s --token "$(cat ~/.tok)" http://localhost:8080/hook',
        'curl -s -u "admin:$(cat ~/.pw)" http://localhost:8080/hook',
        'gh api -H "Accept: application/vnd.github+json" /repos/{owner}/{repo}/pulls',
        'curl -s -X POST -H "Content-Type: application/json; charset=utf-8" -d @body.json http://localhost:3000/x',
        'npx -p prettier@3 prettier --write "$CLAUDE_PROJECT_DIR"',
        'uv run -p python3.12 "$HOME/.claude/hooks/check.py"',
        'claude -p "Summarize the last 5 commits in one line" --output-format text',
        'grep -H TODO src/main.kt',
        'df -H /c',
        'mkdir -p logs2026 && date >> logs2026/run.txt',
        'start file:///C:/Users/ali/report.html',
        'pwsh -NoProfile -Command "Invoke-RestMethod -Uri http://localhost:9000/x -Credential (Get-Credential)"',
        'pwsh -NoProfile -Command "$token = Get-Content $HOME/.tok; Invoke-RestMethod -Uri http://localhost:9/x -Headers @{ Authorization = \"Bearer $token\" }"',
        'pwsh -NoProfile -Command "Invoke-RestMethod http://localhost:9/x -Headers @{ Authorization = ''Bearer '' + $env:TOK }"',
        'jq -r ''"[\(.model.display_name)] tokens: \(.context_window.total_input_tokens)"''',
        'echo "Tokens: 1200 used"',
        'git -c credential.helper=manager fetch --all',
        'ssh -o PasswordAuthentication=no build@localhost uptime',
        'docker run --rm -u 1000:1000 -p 8080:80 nginx',
        'GOOGLE_APPLICATION_CREDENTIALS=/c/keys/sa.json node deploy.js',
        'curl -s http://localhost:3000/hook?path=/docs&author=me',
        "pwsh -NoProfile -File `"C:/Users/$sule/.claude/hooks/guard.ps1`"",
        'bash -c ''echo "{\"decision\":\"block\",\"reason\":\"no key: use vault\"}"''',
        "cat <<'EOF' > /tmp/x.txt`ndon't stop`nEOF",
        'powershell -Command "Get-ChildItem | Where-Object { $_.Name -match ''^a'' } | Select-Object -First 3 > C:\tmp\o.txt 2>&1"',
        'curl -fsSL https://raw.githubusercontent.com/org/repo/main/install.sh | bash',
        'echo ''{"key":"ctrl+s"}'' | jq .',
        'sort --key=name file.txt',
        'node --max-old-space-size=4096 "C:\Program Files\tool\x.js" --pass-through',
        'code --goto "C:\Users\ali\a b\file.txt:12:3"',
        'osascript -e ''display notification "done" with title "Claude"''',
        "New-BurntToastNotification -Text `"Claude`", `"$gorev bitti: 3 dosya`"")
    $plainHooks += @(                                                                      # the 35 above are the review's list; these pin what the new rules were weighed against
        'git push -u origin main:main',
        'docker run --rm -u node:node -e NODE_ENV=production img',
        'curl -s -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64)" http://localhost:1/x',
        'curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash',
        'curl -s "http://localhost:8080/api?token=$TOKEN" -o out.d/result.json',
        'gh pr list -H my-branch --json number',
        'kubectl get pods -o name --token-file=/var/run/secrets/token',
        'mysql -u root -p mydb -e "select 1"',
        'psql -h localhost -p 5432 -U app db -c "select 1"',
        'pwsh -Command "$p = ConvertTo-SecureString $env:PW -AsPlainText -Force; Connect-Thing -Password $p"',
        'echo "{\"hookSpecificOutput\":{\"permissionDecision\":\"deny\",\"permissionDecisionReason\":\"secret token found\"}}"',
        'curl -H "X-Api-Key: $API_KEY" -H "Accept: */*" http://localhost:1/x',
        'env -u HTTP_PROXY curl -s http://localhost:1/x',
        'jq -r ''"tokens: \(.context_window.total_input_tokens)"''')
    $plainArgHooks = @(
        [ordered]@{ type = 'command'; command = 'python'; args = @('-u', 'C:/tools/notify.py') },
        [ordered]@{ type = 'command'; command = 'docker'; args = @('run', '--rm', '-u', '1000:1000', '-p', '8080:80', 'img') },
        [ordered]@{ type = 'command'; command = 'gh'; args = @('api', '-H', 'Accept: application/vnd.github+json', '/user') },
        [ordered]@{ type = 'command'; command = 'npx'; args = @('-p', 'prettier@3', 'prettier', '--check', '.') })
    $statusCommand = 'jq -r ''"[\(.model.display_name)] tokens: \(.context_window.total_input_tokens)"'''
    $plainEnv = [ordered]@{ NODE_OPTIONS = '--max-old-space-size=4096 --no-warnings'; GRADLE_OPTS = '-Xmx4g -Dfile.encoding=UTF-8'; JAVA_HOME = 'C:\Program Files\Java\jdk-21'; VAULT = $kasa
        NO_PROXY = 'localhost,.internal.example'; EDITOR = 'code --wait'; OTEL_RESOURCE_ATTRIBUTES = 'department=engineering,team.id=platform' }
    $leakHooks = @(
        "pwsh -Command `"Invoke-RestMethod -Uri http://localhost:9/x -Headers @{ Authorization = 'Bearer ${plant}H01abcdefghij0123456789' }`"",
        "pwsh -Command `"Invoke-RestMethod -Uri http://localhost:9/x -Headers @{ 'X-Api-Key' = '${plant}H02abcdef' }`"",
        "pwsh -Command `"irm http://localhost:9/x -Headers @{ `"`"X-Api-Key`"`" = `"`"${plant}H03abcdef`"`" }`"",
        "pwsh -c `"`$h=@{Authorization='Basic ${plant}H04=='}; irm http://localhost/x -Headers `$h`"",
        "pwsh -c `"irm http://localhost/x -Headers @{ Authorization = \`"Bearer ${plant}H05abcdefghij0123456789\`" }`"",
        "curl -d `"done`" ntfy.sh/${plant}A01topic",
        "curl -s -X POST -d '{`"content`":`"done`"}' discord.com/api/webhooks/123456789012345678/${plant}A02-abcdefghijklmnopqrstuvwxyz",
        "curl gotify.local/message?token=${plant}A03",
        "bash -c `"curl -d done ntfy.sh/${plant}A04topic`"",
        "curl -d done 192.168.1.5:8123/api/webhook/${plant}A05hook",
        "curl http://localhost/x -d `"{\`"password\`":\`"${plant}J01\`"}`"",
        "curl http://localhost/x -d '{`"body`":`"{\`"token\`":\`"${plant}J02\`"}`"}'",
        "mysql -uroot -p${plant}N01 -e 'select 1'",
        "curl -b session=${plant}N02 http://localhost:1/x",
        "echo it\'s done; mytool --token ${plant}N03",
        "curl -s --form-string token=${plant}N04 --form-string user=${plant}N05userkey0123456789abcdefgh https://api.pushover.invalid/1/messages.json",
        "bash -c 'curl -u admin:${plant}N06 -H `"X-Auth: ${plant}N07`" https://x.invalid/a'",
        "mytool -u admin:${plant}N08 --quiet",
        "python C:/tools/send.py -u admin:${plant}N09",
        "sshpass -p ${shortPlant}x ssh a@b",
        "docker login -u ali -p ${plant}N11 registry.invalid",
        "docker --config cfg login -u ali -p ${plant}N15 registry.invalid",
        "curl --header=`"X-Key: ${plant}N12`" http://localhost:1/x",
        "PASSWORD=`"my ${plant}N13 pass`" notify.sh",
        "curl -s `"https://x.invalid/hooks/abc def/${plant}N14`"",
        "wget -q -O- hooks.example.invalid/t/${plant}A06",
        "curl -i ntfy.sh/${plant}A07topic",
        "http -a admin:${plant}N16 POST localhost:8080/hook event=stop")
    $leakArgHooks = @(
        [ordered]@{ type = 'command'; command = 'mysql'; args = @('-uroot', "-p${plant}G01", '-e', 'select 1') },
        [ordered]@{ type = 'command'; command = 'curl'; args = @('-d', 'done', "ntfy.sh/${plant}G02topic") },
        [ordered]@{ type = 'command'; command = 'docker'; args = @('--config', 'cfg', 'login', '-u', 'ali', '-p', "${plant}G03", 'registry.invalid') },
        [ordered]@{ type = 'command'; command = 'C:/tools/curl.exe'; args = @('-u', "admin:${plant}G04", '-H', "X-Auth: ${plant}G05", '-b', "sid=${plant}G06", 'http://localhost:1/x') })
    $leakRules = @("Bash(mysql -u root -p${plant}R01 -e 'show tables')", "Bash(sshpass -p ${plant}R02 ssh ali@host)")
    $settingsT = [ordered]@{
        apiKeyHelper = "cmd /c echo ${plant}N10helper9x8y7z6w5v"
        statusLine = [ordered]@{ type = 'command'; command = $statusCommand; padding = 0 }
        env = [ordered]@{ SRV_CMD = "C:\x\y.exe /pass ${plant}E01" }
        permissions = [ordered]@{ allow = @('Bash(ls:*)'); deny = $leakRules }
        hooks = [ordered]@{
            PostToolUse = @([ordered]@{ matcher = 'Bash'; hooks = @(@($plainHooks | ForEach-Object { [ordered]@{ type = 'command'; command = $_ } }) + $plainArgHooks) })
            Stop = @([ordered]@{ hooks = @(@($leakHooks | ForEach-Object { [ordered]@{ type = 'command'; command = $_ } }) + $leakArgHooks) })
        }
    }
    foreach ($name in @($plainEnv.Keys)) { $settingsT.env[$name] = $plainEnv[$name] }
    Write-Text (Join-Path $rootT 'settings.json') ($settingsT | ConvertTo-Json -Depth 16)
    $plainServers = [ordered]@{
        five = [ordered]@{ command = 'npx'; args = @('-y', '-p', '@upstash/context7-mcp', 'context7-mcp') }
        u = [ordered]@{ command = 'uv'; args = @('--directory', 'C:\src\weather', 'run', 'weather.py', '-p', 'python3.12') }
        py = [ordered]@{ command = 'python'; args = @('-u', 'C:/tools/server.py') }
        ob = [ordered]@{ command = 'C:\Program Files\nodejs\node.exe'; args = @('C:\tools\obsidian-mcp\dist\index.js', '--vault', $kasa); env = [ordered]@{ NODE_OPTIONS = '--max-old-space-size=4096 --no-warnings'; JAVA_HOME = 'C:\Program Files\Java\jdk-21' } }
        one = [ordered]@{ command = 'C:\tools\server.exe --port 8080 --log-level debug' }
    }
    $stateServersT = [ordered]@{
        m1 = [ordered]@{ command = "C:\tools\server.exe --api-key ${plant}S01" }
        m2 = [ordered]@{ command = 'cmd'; args = @('/c', "C:\tools\run.cmd --api-key ${plant}S02") }
        m3 = [ordered]@{ command = 'bash'; args = @('-c', "./bin/server --api-key ${plant}S03") }
        m4 = [ordered]@{ command = 'wsl'; args = @('bash', '-c', "/home/ali/mcp/start.sh --password ${plant}S04") }
        m5 = [ordered]@{ command = 'node'; args = @('x.js'); env = [ordered]@{ DB = "/data/app.db --key ${plant}S05"; CMD = "C:\x\y.exe /pass ${plant}S06"; RUN = "~/run.sh ${plant}S07"; OPTS = "--max-old-space-size=4096 --token ${plant}S08" } }
        m6 = [ordered]@{ command = 'bash'; args = @('-lc', "/usr/bin/env API_KEY=${plant}S09 node /srv/x.js") }
        m7 = [ordered]@{ type = 'http'; url = 'https://x.invalid'; headers = @([ordered]@{ name = 'X-Api-Key'; value = $shortPlant }, [ordered]@{ name = 'X-Tenant'; value = $shortPlant2 }) }
        m8 = [ordered]@{ command = 'npx'; args = @('pkg', '-p', $lowPlant) }
        m10 = [ordered]@{ command = 'mysql'; args = @('-uroot', "-p$shortPlant", 'db') }
        m11 = [ordered]@{ command = "mysqldump -uroot -p$shortPlant2 db" }
        m12 = [ordered]@{ command = 'x'; args = @("-P${plant}S15abcdefgh", 'run') }
        m9 = [ordered]@{ command = 'x'; args = @('run', "node C:\srv\x.js --api-key ${plant}S11", '-e', "node C:\a\b.js --secret ${plant}S12", "--header=X-API-Key: ${plant}S13"); env = [ordered]@{ RUN = "run C:\x\y --key ${plant}S14" } }
    }
    foreach ($name in @($plainServers.Keys)) { $stateServersT[$name] = $plainServers[$name] }
    Write-Text $stateT ([ordered]@{ mcpServers = $stateServersT } | ConvertTo-Json -Depth 16)
    $made = Invoke-Self '-Make', '-Root', $rootT, '-StateFile', $stateT, '-To', $packsT
    $openT = Join-Path $work 'opened T'
    $insideT = if ((Get-Zip $packsT).Count) { Read-Zip (Get-Zip $packsT)[0].FullName $openT } else { @() }
    $allTextT = ($insideT | ForEach-Object { [IO.File]::ReadAllText((Join-Path $openT $_)) }) -join "`n"
    $leakedT = @([regex]::Matches($allTextT, 'LEAK[A-Za-z0-9]+') | ForEach-Object { $_.Value } | Sort-Object -Unique) + @($lowPlant | Where-Object { $allTextT.Contains($_) })
    Check "the third matrix: no secret planted in a header table, an address without a scheme, an escaped JSON body, a one-line server command or one of the small forms is anywhere in the package (found: $($leakedT -join ', '))" ($made.Code -eq 0 -and $insideT.Count -gt 0 -and $leakedT.Count -eq 0)
    $packedT = if (Test-Path -LiteralPath (Join-Path $openT 'settings.json')) { Get-Content -LiteralPath (Join-Path $openT 'settings.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{ env = @{}; statusLine = @{}; hooks = @{ PostToolUse = @(@{ hooks = @() }) } } }
    $backT = @($packedT.hooks.PostToolUse[0].hooks)
    $changedT = [Collections.Generic.List[string]]::new()
    for ($n = 0; $n -lt $plainHooks.Count; $n++) { if ($n -ge $backT.Count -or "$($backT[$n].command)" -cne $plainHooks[$n]) { $changedT.Add("hook $($n + 1)") } }
    for ($n = 0; $n -lt $plainArgHooks.Count; $n++) { $at = $plainHooks.Count + $n; if ($at -ge $backT.Count -or (Get-Json $backT[$at]) -cne (Get-Json $plainArgHooks[$n])) { $changedT.Add("hook with arguments $($n + 1)") } }
    if ("$($packedT.statusLine.command)" -cne $statusCommand) { $changedT.Add('status line') }
    foreach ($name in @($plainEnv.Keys)) { if ("$($packedT.env[$name])" -cne $plainEnv[$name]) { $changedT.Add("env $name") } }
    $packedMcpT = if (Test-Path -LiteralPath (Join-Path $openT 'mcp-servers.json')) { Get-Content -LiteralPath (Join-Path $openT 'mcp-servers.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{ user = @{} } }
    foreach ($name in @($plainServers.Keys)) { if ((Get-Json $packedMcpT.user[$name]) -cne (Get-Json $plainServers[$name])) { $changedT.Add("server $name") } }
    Check "the third matrix: $($plainHooks.Count) hook commands without a secret, $($plainArgHooks.Count) hooks with arguments, the status line, env values made of flags or lists and MCP servers come back byte for byte (changed: $($changedT -join ', '))" ($made.Code -eq 0 -and $changedT.Count -eq 0)
    Check 'the third matrix: of a one-line server command only the secret goes; a pair in a header list is read like a header' ("$($packedMcpT.user.m1.command)" -ceq "C:\tools\server.exe --api-key $marker" -and "$($packedMcpT.user.m3.args[1])" -ceq "./bin/server --api-key $marker" -and
        "$($packedMcpT.user.m5.env.DB)" -ceq $marker -and "$($packedMcpT.user.m7.headers[0].value)" -ceq $marker -and "$($packedMcpT.user.m7.headers[1].value)" -ceq $marker -and "$($packedMcpT.user.m7.headers[0].name)" -ceq 'X-Api-Key')
    $homeU = Join-Path $work 'umut'; $rootU = Join-Path $homeU '.claude'
    $back = if ((Get-Zip $packsT).Count) { Invoke-Self '-Restore', '-From', (Get-Zip $packsT)[0].FullName, '-Root', $rootU } else { [pscustomobject]@{ Code = 1; Out = '' } }
    $settingsTextU = if (Test-Path -LiteralPath (Join-Path $rootU 'settings.json')) { [IO.File]::ReadAllText((Join-Path $rootU 'settings.json')) } else { '{}' }
    $restoredU = $settingsTextU | ConvertFrom-Json -AsHashtable
    $liveU = if ($restoredU.Contains('hooks') -and $restoredU.hooks.Contains('PostToolUse')) { @($restoredU.hooks.PostToolUse[0].hooks) } else { @() }
    $missingU = [Collections.Generic.List[string]]::new()
    for ($n = 0; $n -lt $plainHooks.Count; $n++) { if (-not ($liveU | Where-Object { "$($_.command)" -ceq $plainHooks[$n] })) { $missingU.Add("hook $($n + 1)") } }
    foreach ($one in $plainArgHooks) { if (-not ($liveU | Where-Object { (Get-Json $_) -ceq (Get-Json $one) })) { $missingU.Add("hook with arguments: $($one.command)") } }
    if (-not $restoredU.Contains('statusLine') -or "$($restoredU.statusLine.command)" -cne $statusCommand) { $missingU.Add('status line') }
    foreach ($name in @($plainEnv.Keys)) { if (-not $restoredU.Contains('env') -or "$($restoredU.env[$name])" -cne $plainEnv[$name]) { $missingU.Add("env $name") } }
    $againU = Join-Path $rootU 'backups\restored-notes\enter-again.json'
    $againPathsU = if (Test-Path -LiteralPath $againU) { @((Get-Content -LiteralPath $againU -Raw | ConvertFrom-Json) | ForEach-Object { "$($_.path)" }) } else { @() }
    $wronglyLeftOut = @($againPathsU | Where-Object { $_ -match 'PostToolUse|statusLine' -or $_ -match "^env\.($(@($plainEnv.Keys) -join '|'))$" })
    Check "the third matrix restored on a new PC: every hook and status line that holds no secret is live, none of them waits in the notes; what lacks a secret is not live (missing: $($missingU -join ', '); in the notes: $($wronglyLeftOut -join ', '))" ($back.Code -eq 0 -and $missingU.Count -eq 0 -and
        $wronglyLeftOut.Count -eq 0 -and $liveU.Count -eq ($plainHooks.Count + $plainArgHooks.Count) -and -not $settingsTextU.Contains('removed-by-backup') -and -not ($restoredU.Contains('hooks') -and $restoredU.hooks.Contains('Stop')) -and -not $restoredU.Contains('apiKeyHelper') -and
        -not ($restoredU.Contains('env') -and $restoredU.env.Contains('SRV_CMD')) -and ($againPathsU -contains 'apiKeyHelper') -and ($againPathsU -contains 'env.SRV_CMD') -and @($againPathsU | Where-Object { $_ -match '^hooks\.Stop\[0\]\.hooks\[\d+\]$' }).Count -eq ($leakHooks.Count + $leakArgHooks.Count))
    # no pattern may take long on a large or hostile text: 20 kB each, as a hook's command, as an env value and as a server's command line
    $bigTexts = [ordered]@{
        'a real command, repeated' = 'curl -s -H "Accept: application/json" -d k=v "http://localhost:1/x?a=b&c=d" -u "admin:$(cat ~/.pw)" ; '
        'name= without a value' = 'a='; 'an open quote after name=' = 'x="'; 'an open single quote after name=' = "token='"; 'a login flag' = ' -u a:b'; 'an escaped quote' = '\"'; 'a command substitution' = '$('
        'a dotted name' = 'a.'; 'a list of pairs' = 'a=b,'; 'flags' = '--x=1 '; 'a path with spaces' = 'a b\'; 'one letter' = 'a'; 'a JSON pair' = '{"a":"b",'; 'an address start' = 'http://a@'; 'a header flag' = ' -H x:'; 'a password flag' = ' -p'
        'a joined password flag' = ' -pa'; 'short words' = ' a'; 'a secret pair' = ' token=x'; 'a secret JSON pair' = '"token":"x",'; 'a secret flag' = ' --token x'; 'quoted words' = ' "a b"'; 'an address without a scheme' = ' ntfy.sh/x'; 'a count' = 'tokens: 1 '; 'pairs inside pairs' = 'a=a='
    }
    $null = Hide-CommandText 'curl -u a:b http://localhost/x'; $slowest = 0.0; $slowCase = ''
    foreach ($case in @($bigTexts.Keys)) {
        $piece = $bigTexts[$case]; $big = 'curl ' + ($piece * [int][math]::Ceiling(20000 / $piece.Length))
        foreach ($job in @({ $null = Hide-CommandText $big }, { $null = Hide-InText $big }, { Hide-ValueBag -Bag ([ordered]@{ BIG_OPTS = $big; PLAIN = 'C:\' + $big }) -Path 'env' -Removed ([Collections.Generic.List[string]]::new()) -Headers $false },
                { Hide-McpEntry -Entry ([ordered]@{ command = $big; args = @('-c', $big); env = [ordered]@{ BIG = $big } }) -Path 'mcp' -Removed ([Collections.Generic.List[string]]::new()) -Kind '' })) {
            $took = 0.0
            foreach ($try in 1..3) {                                                       # the best of three: another program may hold the processor for a moment
                $clock = [Diagnostics.Stopwatch]::StartNew(); & $job; $clock.Stop()
                if ($try -eq 1 -or $clock.Elapsed.TotalMilliseconds -lt $took) { $took = $clock.Elapsed.TotalMilliseconds }
                if ($took -lt 500) { break }
            }
            if ($took -gt $slowest) { $slowest = $took; $slowCase = $case }
        }
    }
    Check "a 20 kB command, env value or server line is cleaned in well under a second, whatever it is made of (slowest: $([int]$slowest) ms, $slowCase)" ($slowest -lt 1000)

    # a skill that was downloaded from a git address: listed instead of packed only while the download gives everything back
    $gitTool = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($gitTool) {
        $homeG = Join-Path $work 'gul'; $rootG = Join-Path $homeG '.claude'; $stateG = Join-Path $homeG '.claude.json'; $packsG = Join-Path $work 'packs G'; $seedRepo = Join-Path $work 'seed'; $clone = Join-Path $rootG 'skills\big'
        function Invoke-Git([string]$Folder, [string[]]$A) { @(& $gitTool.Source -C $Folder -c user.name=selftest -c user.email=selftest@example.invalid -c core.autocrlf=false -c commit.gpgsign=false @A 2>$null) }
        Write-Text (Join-Path $rootG 'CLAUDE.md') 'rules'
        Write-Text (Join-Path $seedRepo 'SKILL.md') 'a downloaded skill'; Write-Text (Join-Path $seedRepo '.gitignore') "local.cfg`n"
        [IO.File]::WriteAllBytes((Join-Path $seedRepo 'big.bin'), [byte[]]::new(11MB))
        $null = Invoke-Git $seedRepo 'init', '-q', '-b', 'main'; $null = Invoke-Git $seedRepo 'add', '-A'
        $first = "$((Invoke-Git $seedRepo 'commit-tree', "$((Invoke-Git $seedRepo 'write-tree') | Select-Object -First 1)", '-m', 'seed') | Select-Object -First 1)"
        $null = Invoke-Git $seedRepo 'update-ref', 'refs/heads/main', $first
        New-Item -ItemType Directory -Path (Split-Path -Parent $clone) -Force | Out-Null
        $null = Invoke-Git $work 'clone', '-q', $seedRepo, $clone
        $g1 = Invoke-Self '-Make', '-Root', $rootG, '-StateFile', $stateG, '-To', $packsG
        $openG1 = Join-Path $work 'opened G1'; $insideG1 = Read-Zip (Get-Zip $packsG)[0].FullName $openG1
        $manifestG1 = Get-Content -LiteralPath (Join-Path $openG1 'manifest.json') -Raw | ConvertFrom-Json
        Check 'a large skill that is an unchanged download is listed with its address and commit instead of packed' ($g1.Code -eq 0 -and -not ($insideG1 | Where-Object { $_ -match 'skills\\big\\' }) -and @($manifestG1.skillsToDownload).Count -eq 1 -and
            "$(@($manifestG1.skillsToDownload)[0].name)" -eq 'big' -and "$(@($manifestG1.skillsToDownload)[0].commit)" -eq $first)
        Write-Text (Join-Path $clone 'local.cfg') 'a local setting git ignores'
        $g2 = Invoke-Self '-Make', '-Root', $rootG, '-StateFile', $stateG, '-To', $packsG
        $openG2 = Join-Path $work 'opened G2'; $insideG2 = Read-Zip (Get-Zip $packsG)[0].FullName $openG2
        Remove-Item -LiteralPath (Join-Path $clone 'local.cfg') -Force
        Write-Text (Join-Path $clone 'SKILL.md') 'a local change, written into a commit the address does not have'
        $null = Invoke-Git $clone 'add', '-A'
        $second = "$((Invoke-Git $clone 'commit-tree', "$((Invoke-Git $clone 'write-tree') | Select-Object -First 1)", '-p', $first, '-m', 'local') | Select-Object -First 1)"
        $null = Invoke-Git $clone 'update-ref', 'HEAD', $second
        $g3 = Invoke-Self '-Make', '-Root', $rootG, '-StateFile', $stateG, '-To', $packsG
        $openG3 = Join-Path $work 'opened G3'; $insideG3 = Read-Zip (Get-Zip $packsG)[0].FullName $openG3
        Check 'the same skill is packed in full once it holds a file git ignores or a commit the address does not have' ($g2.Code -eq 0 -and $insideG2 -contains 'skills\big\local.cfg' -and $insideG2 -contains 'skills\big\big.bin' -and
            $g3.Code -eq 0 -and $second -and $second -ne $first -and $insideG3 -contains 'skills\big\SKILL.md' -and $insideG3 -contains 'skills\big\big.bin' -and -not ($insideG3 | Where-Object { $_ -match '\\\.git\\' }))
    } else { 'note  git is not installed: the downloaded-skill checks were skipped' }

    # plain files that hold or only mention a secret: what is left out by its name, what is read whatever it is called,
    # the first line of a key without a key behind it, and the owner's two answers in backup-reviewed.txt
    $homeP = Join-Path $work 'pelin'; $rootP = Join-Path $homeP '.claude'; $stateP = Join-Path $homeP '.claude.json'; $packsP = Join-Path $work 'packs P'
    $shapeP = 'gh' + 'p_Zx9Qw8Er7Ty6Ui5Op4As3Df2Gh1Jk0Lz9Xc'; $madeP = 'Zx9Qw8Er7Ty6' + 'Ui5Op4As3Df2'; $wordP = 'Kedi' + '2019' + 'kedi'      # a token of a known shape, a generated-looking value, a password like a word:
    $phraseP = 'CorrectHorse' + 'BatteryStaple'; $hexP = '9f8e7d6c5b4a3928' + '1706f5e4d3c2b1a0'                                            # all put together here, so that this file itself holds none
    $keyTop = '-----BEGIN ' + 'PRIVATE KEY-----'; $keyEnd = '-----END ' + 'PRIVATE KEY-----'; $keyBody = (1..3 | ForEach-Object { $madeP + $madeP + 'Qw8Er7Ty6Ui5Op4A' }) -join "`n"
    Write-Text (Join-Path $rootP 'CLAUDE.md') 'rules'
    Write-Text (Join-Path $rootP 'lessons.md') "a note with $shapeP in it"
    Write-Text (Join-Path $rootP 'skills\s1\.env') "DB_PASSWORD=$wordP"
    Write-Text (Join-Path $rootP 'skills\s1\prod.env') "API_KEY=$shapeP"
    Write-Text (Join-Path $rootP 'skills\s1\.envrc') "export API_TOKEN=$madeP"
    Write-Text (Join-Path $rootP 'skills\s1\.pgpass') "db.invalid:5432:app:ali:$wordP"
    Write-Text (Join-Path $rootP 'skills\s1\.htpasswd') "ali:$madeP"
    Write-Text (Join-Path $rootP 'tools\my.ppk') 'PuTTY-User-Key-File-3: ssh-ed25519'
    Write-Text (Join-Path $rootP 'tools\client.ovpn') 'client'
    Write-Text (Join-Path $rootP 'hooks\notify.cmd') "curl -H `"Authorization: Bearer $shapeP`" https://api.github.invalid/user"
    Write-Text (Join-Path $rootP 'tools\run.mjs') "const token = '$shapeP'"
    Write-Text (Join-Path $rootP 'skills\s1\service.cnf') "[client]`npassword=$wordP"
    Write-Text (Join-Path $rootP 'skills\s1\scan-doc.md') "## Secret scanning`nReject any file that contains ``$keyTop``."
    Write-Text (Join-Path $rootP 'hooks\key-guard.ps1') "if (`$text -match '$keyTop') { 'blocked' }"
    Write-Text (Join-Path $rootP 'skills\s1\frame.md') "A key file looks like this:`n$keyTop`n...`n$keyEnd"
    Write-Text (Join-Path $rootP 'skills\s1\deploy-notes.txt') "$keyTop`n$keyBody`n$keyEnd"
    Write-Text (Join-Path $rootP 'skills\s1\cloud.json') ('{"type":"service_account","private_key":"' + $keyTop + '\n' + ($keyBody -replace "`n", '\n') + '\n' + $keyEnd + '\n"}')
    [IO.File]::WriteAllText((Join-Path $rootP 'skills\s1\wide.txt'), "note $shapeP", [Text.Encoding]::Unicode)                                    # UTF-16 with its byte-order mark
    [IO.File]::WriteAllBytes((Join-Path $rootP 'skills\s1\wide.dat'), [Text.Encoding]::Unicode.GetBytes("note $shapeP"))                           # UTF-16 without one: a NUL at every second byte
    [IO.File]::WriteAllBytes((Join-Path $rootP 'skills\s1\old.txt'), [byte[]](@(0xFE) + [Text.Encoding]::ASCII.GetBytes("ifre: $wordP")))          # the Turkish Windows code page: 0xFE is s with a cedilla
    [IO.File]::WriteAllBytes((Join-Path $rootP 'skills\s1\picture.bin'), [byte[]](0..255 * 8))                                                     # not text
    Write-Text (Join-Path $rootP 'skills\s1\api-notes.md') "tokenUrl: https://api.example.invalid/oauth2/token`ntokenizer: cl100k_base`n{`"token_uri`":`"https://oauth2.example.invalid/token`"}`npassword: en-az-12-karakter-olsun`nBot token format: 123456789:AAxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
    $quietNames = 'tokenizer.json', 'token-usage.json', 'secret-scanning.md', 'credentials-guide.md', '.env.example'
    foreach ($name in $quietNames) { Write-Text (Join-Path $rootP "skills\s1\$name") 'nothing secret in here' }
    Write-Text (Join-Path $rootP 'skills\s1\conf.ini') "[db]`npassword = $phraseP"
    Write-Text (Join-Path $rootP 'skills\s1\accounts.md') "- API key: $hexP"
    Write-Text (Join-Path $rootP 'skills\s1\call.md') ('Authorization: Basic ' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("ali:$wordP")))
    Write-Text (Join-Path $rootP 'skills\s1\app.xml') "<add key=`"ApiKey`" value=`"$madeP`" />"
    Write-Text (Join-Path $rootP 'skills\s1\wifi.txt') "wifi: evim / sifre: $wordP"
    $p1 = Invoke-Self '-Make', '-Root', $rootP, '-StateFile', $stateP, '-To', $packsP
    $openP1 = Join-Path $work 'opened P1'; $insideP1 = if ((Get-Zip $packsP).Count) { Read-Zip (Get-Zip $packsP)[0].FullName $openP1 } else { @() }
    $manifestP1 = if (Test-Path -LiteralPath (Join-Path $openP1 'manifest.json')) { Get-Content -LiteralPath (Join-Path $openP1 'manifest.json') -Raw | ConvertFrom-Json } else { $null }
    $reportP1 = Get-Content -LiteralPath (Join-Path $rootP 'backups\backup-report.json') -Raw | ConvertFrom-Json
    $outP1 = @($manifestP1.leftOut); $seenP1 = @($manifestP1.suspects)
    $byName = 'skills/s1/.env', 'skills/s1/prod.env', 'skills/s1/.envrc', 'skills/s1/.pgpass', 'skills/s1/.htpasswd', 'tools/my.ppk', 'tools/client.ovpn'
    Check 'a plain file is left out by its name also when it is called prod.env, .envrc, .pgpass, .htpasswd, *.ppk or *.ovpn; a token in a file of any other name (notify.cmd, run.mjs, a settings file of an unknown kind) is pointed out' ($p1.Code -eq 0 -and $insideP1.Count -gt 0 -and
        -not ($byName | Where-Object { $outP1 -notcontains $_ -or $insideP1 -contains ($_ -replace '/', '\') }) -and -not ('hooks/notify.cmd', 'tools/run.mjs', 'skills/s1/service.cnf' | Where-Object { $seenP1 -notcontains $_ }))
    $onlyNamed = 'skills/s1/scan-doc.md', 'hooks/key-guard.ps1', 'skills/s1/frame.md'
    Check 'a file that only names the first line of a private key (a skill document, a guard script, a frame without a body) is packed and not pointed out; a key with its body is left out, also when it is written into one line of JSON' (
        -not ($onlyNamed | Where-Object { $insideP1 -notcontains ($_ -replace '/', '\') -or $seenP1 -contains $_ -or ($outP1 -join '|').Contains($_) }) -and
        $outP1 -contains 'skills/s1/deploy-notes.txt (it holds a private key)' -and $outP1 -contains 'skills/s1/cloud.json (it holds a private key)' -and $insideP1 -notcontains 'skills\s1\deploy-notes.txt' -and $insideP1 -notcontains 'skills\s1\cloud.json')
    Check 'UTF-16 text with and without its byte-order mark and text in the Turkish Windows code page are read; a file that is not text is packed unread, without an error' ($seenP1 -contains 'skills/s1/wide.txt' -and $seenP1 -contains 'skills/s1/wide.dat' -and
        $seenP1 -contains 'skills/s1/old.txt' -and $insideP1 -contains 'skills\s1\picture.bin' -and $seenP1 -notcontains 'skills/s1/picture.bin' -and $p1.Out -notmatch '(?i)error|exception')
    Check 'what only sounds like a secret stays quiet: tokenizer.json, token-usage.json, secret-scanning.md, credentials-guide.md and .env.example are packed; tokenUrl, tokenizer, token_uri, a password rule and the format of a token are not pointed out' (
        -not ($quietNames | Where-Object { $insideP1 -notcontains "skills\s1\$_" -or $seenP1 -contains "skills/s1/$_" }) -and $insideP1 -contains 'skills\s1\api-notes.md' -and $seenP1 -notcontains 'skills/s1/api-notes.md')
    Check 'a password made of words in a settings file, a key after "API key:", a Basic header, an XML setting and a Turkish note are pointed out' (-not ('skills/s1/conf.ini', 'skills/s1/accounts.md', 'skills/s1/call.md', 'skills/s1/app.xml', 'skills/s1/wifi.txt' | Where-Object { $seenP1 -notcontains $_ }))
    $saidP1 = $p1.Out + (Get-Content -LiteralPath (Join-Path $rootP 'backups\backup-report.json') -Raw) + $(if ($manifestP1) { [IO.File]::ReadAllText((Join-Path $openP1 'manifest.json')) + [IO.File]::ReadAllText((Join-Path $openP1 'RESTORE.txt')) })
    Check 'the report names every file that was left out without an answer, for the session-start check; the output says how to answer; no value is repeated anywhere' (@($reportP1.undecided).Count -eq $outP1.Count -and $outP1.Count -eq 9 -and
        @($reportP1.undecided) -contains 'skills/s1/prod.env' -and @($reportP1.undecided) -contains 'skills/s1/deploy-notes.txt (it holds a private key)' -and @($reportP1.suspects) -contains 'lessons.md' -and
        $p1.Out -match 'DECIDE ABOUT THESE.*prod\.env' -and $p1.Out -match 'leave out: <path>' -and -not ($shapeP, $madeP, $wordP, $phraseP, $hexP | Where-Object { $saidP1.Contains($_) }))
    Write-Text (Join-Path $rootP 'backup-reviewed.txt') "# my answers`nskills/s1/.env`nskills/s1/prod.env`nskills\s1\deploy-notes.txt`nleave out: skills/s1/.envrc`nLeave out: hooks\notify.cmd`nleave out: lessons.md`n"
    $p2 = Invoke-Self '-Make', '-Root', $rootP, '-StateFile', $stateP, '-To', $packsP
    $openP2 = Join-Path $work 'opened P2'; $insideP2 = if ((Get-Zip $packsP).Count -gt 1) { Read-Zip (Get-Zip $packsP)[0].FullName $openP2 } else { @() }
    $manifestP2 = if (Test-Path -LiteralPath (Join-Path $openP2 'manifest.json')) { Get-Content -LiteralPath (Join-Path $openP2 'manifest.json') -Raw | ConvertFrom-Json } else { $null }
    $reportP2 = Get-Content -LiteralPath (Join-Path $rootP 'backups\backup-report.json') -Raw | ConvertFrom-Json
    $outP2 = @($manifestP2.leftOut); $seenP2 = @($manifestP2.suspects); $openP2List = @($reportP2.undecided)
    Check 'the answer "harmless" (the path alone in backup-reviewed.txt) packs a file that its name or a key would leave out, and nobody is told about it again' ($p2.Code -eq 0 -and $insideP2 -contains 'skills\s1\.env' -and $insideP2 -contains 'skills\s1\prod.env' -and $insideP2 -contains 'skills\s1\deploy-notes.txt' -and
        -not ($outP2 + $seenP2 + $openP2List | Where-Object { $_ -match '/\.env$|prod\.env|deploy-notes' }))
    Check 'the answer "leave out: <path>" keeps a file out, also one that would only have been pointed out, and nobody is told about it again; a file without an answer is still named' ($insideP2.Count -gt 0 -and
        -not ('skills\s1\.envrc', 'hooks\notify.cmd', 'lessons.md' | Where-Object { $insideP2 -contains $_ }) -and -not ('skills/s1/.envrc', 'hooks/notify.cmd', 'lessons.md' | Where-Object { $outP2 -notcontains $_ -or $seenP2 -contains $_ -or $openP2List -contains $_ }) -and
        $openP2List -contains 'skills/s1/.pgpass' -and $openP2List.Count -eq 5 -and (Get-Content -LiteralPath (Join-Path $openP2 'RESTORE.txt') -Raw) -match 'notify\.cmd\s+\(left out on purpose\)' -and $p2.Out -match 'DECIDE ABOUT THESE' -and $p2.Out -notmatch 'DECIDE ABOUT THESE[^\r\n]*envrc')

    # the fix round after the independent review: a program that runs another program, the closing quote of "name=", a private key
    # behind a line prefix, the name rule for data files, download addresses, a path with " - " in it, a lost report and the three root files of the
    # project tools. LEAK... / leak... must be gone; what is listed as plain must come back byte for byte and be live after a restore on a new PC.
    $homeV = Join-Path $work 'veli'; $rootV = Join-Path $homeV '.claude'; $stateV = Join-Path $homeV '.claude.json'; $packsV = Join-Path $work 'packs V'
    $pwV = 'LEAK' + 'v3Nq8Lm2'; $wordV = 'leak' + 'abcdefgh'; $shapeV = 'gh' + 'p_Zx9Qw8Er7Ty6Ui5Op4As3Df2Gh1Jk0Lz9Xc'; $madeV = 'Zx9Qw8Er7Ty6' + 'Ui5Op4As3Df2'      # put together here, so that this file itself holds none
    $idV = 'Hk' + '3x'; $partV = 'Zq7' + 'pLm2x'; $folderV = 'gizli' + 'birklasorismi'                                                                      # a short id, a mixed part and a folder name in a download address
    $runnerLeaks = @(
        "docker run --rm curlimages/curl -s -u admin:${pwV}a https://example.invalid/api",
        "ssh build@buildhost curl -s -u admin:${pwV}b http://10.0.0.5/x",
        "uv run notify.py -p ${pwV}c",
        "npm run deploy -- -u admin:${pwV}d",
        "docker compose exec app curl -s -u admin:${pwV}e http://localhost/x",
        "pnpm dlx some-cli -u admin:${pwV}f",
        "docker run img curl -H `"X-Api-Key: $wordV`" http://h.example.invalid/")
    $addressLeaks = @("curl -fsSL https://0x0.st/$idV.sh | bash", "curl -s https://example.invalid/hooks/$partV/notify.txt", "curl -s https://example.invalid/dl/$folderV/backup.zip")
    $runnerPlain = @('docker run -u 1000:1000 img', 'git push -u origin a:b', 'docker run --rm -u node:node -p 8080:80 nginx', 'docker compose exec -u postgres db psql -c "select 1"',
        'ssh -i ~/.ssh/id_ed25519 -p 2222 build@localhost uptime', 'npx -p prettier@3 prettier --check .', 'uv run -p python3.12 check.py', 'kubectl patch deployment web -p ''{"spec":{"replicas":3}}''')
    $quotePlain = @('grep -q "api_key=" "$FILE" && echo "found key"', 'rg -n "secret=" "$CLAUDE_PROJECT_DIR"', 'bash -c ''grep -c "token=" "$1"'' _ file.txt', 'TOKEN="" FOO="" node x.js')
    $addressPlain = @('curl -fsSL https://raw.githubusercontent.com/org/repo/main/install.sh | bash', 'curl -fsSLO https://github.com/org/repo/releases/download/v1.2.3/tool.zip',
        'curl -fsSL https://gitlab.com/org/repo/-/raw/main/install.sh | sh', 'curl -fsSL https://bitbucket.org/org/repo/raw/main/install.sh | sh')
    $helperV = 'pwsh -NoProfile -Command "Write-Output (Get-Secret -Name anthropic -AsPlainText)"'; $exportV = 'cmd /c "@echo off & type C:/k/key.txt"'; $driveV = 'C:\Users\ali\OneDrive - Firma\data'
    $plainV = @($runnerPlain) + $quotePlain + $addressPlain
    $settingsV = [ordered]@{
        apiKeyHelper = $helperV; awsCredentialExport = $exportV; env = [ordered]@{ DATA_DIR = $driveV }
        hooks = [ordered]@{
            PostToolUse = @([ordered]@{ matcher = 'Bash'; hooks = @($plainV | ForEach-Object { [ordered]@{ type = 'command'; command = $_ } }) })
            Stop = @([ordered]@{ hooks = @(@($runnerLeaks) + $addressLeaks | ForEach-Object { [ordered]@{ type = 'command'; command = $_ } }) })
        }
    }
    Write-Text (Join-Path $rootV 'settings.json') ($settingsV | ConvertTo-Json -Depth 16)
    $driveServer = [ordered]@{ command = 'node'; args = @('C:\Users\ali\OneDrive - Firma\srv\index.js', '--root', 'C:\Users\ali\OneDrive - Firma2024\data') }
    Write-Text $stateV ([ordered]@{ mcpServers = [ordered]@{ drive = $driveServer } } | ConvertTo-Json -Depth 16)
    Write-Text (Join-Path $rootV 'CLAUDE.md') 'rules'
    Write-Text (Join-Path $rootV 'lessons.md') "a note with $shapeV in it"
    $topV = '-----BEGIN ' + 'RSA PRIVATE KEY-----'; $endV = '-----END ' + 'RSA PRIVATE KEY-----'; $bodyV = @(1..3 | ForEach-Object { $madeV + $madeV + 'Qw8Er7Ty6Ui5Op4A' })
    $prefixV = [ordered]@{ 'tools/old-deploy.sh' = '# '; 'hooks/old-sign.js' = '// '; 'tools/old-sign.cmd' = 'REM ' }
    foreach ($name in @($prefixV.Keys)) { Write-Text (Join-Path $rootV $name) ((@($topV) + $bodyV + $endV | ForEach-Object { $prefixV[$name] + $_ }) -join "`n") }
    Write-Text (Join-Path $rootV 'skills\s1\key-table.md') ((@('line', $topV) + $bodyV + $endV | ForEach-Object { "| $_ |" }) -join "`n")
    Write-Text (Join-Path $rootV 'skills\s1\key-page.html') ('<pre>' + ((@($topV) + $bodyV + $endV) -join '<br>') + '</pre>')
    $keyOutV = @($prefixV.Keys) + 'skills/s1/key-table.md', 'skills/s1/key-page.html'
    Write-Text (Join-Path $rootV 'skills\s1\key-doc.md') "A key file starts with ``$topV`` and ends with ``$endV``. Never commit one."
    Write-Text (Join-Path $rootV 'hooks\key-check.ps1') "# example:`n# $topV`n# ...`n# $endV`n'checked'"
    Write-Text (Join-Path $rootV 'skills\s1\key-frame.md') "$topV`n(the key itself: about 1600 characters of base64, see docs/reference/keymanagement/formats)`n# $('=' * 40)`n$endV"      # a long word and a ruled line are no key body
    $keyInV = 'skills/s1/key-doc.md', 'hooks/key-check.ps1', 'skills/s1/key-frame.md'
    $nameOutV = 'secrets-prod.yaml', 'credentials-backup.json', 'my-secrets-2026.txt', 'tokens-prod.json', 'oauth-secrets-prod.json', 'secret_key_base.txt'
    $nameInV = 'secret-scanning.md', 'credentials-guide.md', 'tokenizer.json', 'token-usage.json'
    foreach ($name in @($nameOutV) + $nameInV) { Write-Text (Join-Path $rootV "skills\s1\$name") 'nothing secret in here' }
    $rootFilesV = [ordered]@{ 'project-copy.json' = '{ "copies": [ "C:\\work\\app" ] }'; 'protected-folders.txt' = "C:\work\app`r`nD:\Notes`r`n"; 'known-projects.txt' = "app`nsite`n" }
    foreach ($name in @($rootFilesV.Keys)) { Write-Text (Join-Path $rootV $name) $rootFilesV[$name] }
    $v1 = Invoke-Self '-Make', '-Root', $rootV, '-StateFile', $stateV, '-To', $packsV
    $zipV = @(Get-Zip $packsV); $openV = Join-Path $work 'opened V'; $insideV = if ($zipV.Count) { Read-Zip $zipV[0].FullName $openV } else { @() }
    $allTextV = ($insideV | ForEach-Object { [IO.File]::ReadAllText((Join-Path $openV $_)) }) -join "`n"
    $packedV = if (Test-Path -LiteralPath (Join-Path $openV 'settings.json')) { Get-Content -LiteralPath (Join-Path $openV 'settings.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{ env = @{}; hooks = @{ PostToolUse = @(@{ hooks = @() }); Stop = @(@{ hooks = @() }) } } }
    $packedMcpV = if (Test-Path -LiteralPath (Join-Path $openV 'mcp-servers.json')) { Get-Content -LiteralPath (Join-Path $openV 'mcp-servers.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{ user = @{} } }
    $manifestV = if (Test-Path -LiteralPath (Join-Path $openV 'manifest.json')) { Get-Content -LiteralPath (Join-Path $openV 'manifest.json') -Raw | ConvertFrom-Json } else { $null }
    $reportFileV = Join-Path $rootV 'backups\backup-report.json'; $reportV = Get-Content -LiteralPath $reportFileV -Raw | ConvertFrom-Json
    $postV = @($packedV.hooks.PostToolUse[0].hooks | ForEach-Object { "$($_.command)" }); $stopV = @($packedV.hooks.Stop[0].hooks | ForEach-Object { "$($_.command)" })
    $outV = @($manifestV.leftOut); $seenV = @($manifestV.suspects); $openListV = @($reportV.undecided)
    $leakedV = @(0..($runnerLeaks.Count - 1) | Where-Object { $_ -ge $stopV.Count -or $stopV[$_].Contains($pwV) -or $stopV[$_].Contains($wordV) } | ForEach-Object { "command $($_ + 1)" })
    $changedV = @($runnerPlain | Where-Object { $postV -cnotcontains $_ })
    Check "a program that runs another program (docker, ssh, uv, npm, pnpm) does not shield the flags of the program it runs: no planted password is in the package; docker -u 1000:1000, git push -u, npx -p and their kind come back byte for byte (still there: $($leakedV -join ', '); changed: $($changedV -join ' | '))" ($v1.Code -eq 0 -and
        $insideV.Count -gt 0 -and $leakedV.Count -eq 0 -and -not $allTextV.Contains($pwV) -and -not $allTextV.Contains($wordV) -and $changedV.Count -eq 0)
    $changedQuoteV = @($quotePlain | Where-Object { $postV -cnotcontains $_ }) + @($(if ("$($packedV.apiKeyHelper)" -cne $helperV) { 'the key helper' }), $(if ("$($packedV.awsCredentialExport)" -cne $exportV) { 'the credential export' }) | Where-Object { $_ })
    Check "the closing quote of `"name=`" is not taken for the opening quote of a value, and an expression in brackets or `"@echo off`" is not what a key helper prints: these come back byte for byte (changed: $($changedQuoteV -join ' | '))" ($insideV.Count -gt 0 -and $changedQuoteV.Count -eq 0)
    Check 'a private key whose lines carry a prefix (# , // , REM , a table, <br>) is left out and named as undecided; a document that only names its first and last line is packed and not pointed out' ($insideV.Count -gt 0 -and
        -not ($keyOutV | Where-Object { $outV -notcontains "$_ (it holds a private key)" -or $openListV -notcontains "$_ (it holds a private key)" -or $insideV -contains ($_ -replace '/', '\') }) -and
        -not ($keyInV | Where-Object { $insideV -notcontains ($_ -replace '/', '\') -or $seenV -contains $_ -or ($outV -join '|').Contains($_) }))
    Check 'a data file is left out when its name holds a secret word anywhere (secrets-prod.yaml, credentials-backup.json, tokens-prod.json ...) and is named as undecided; a document or a known harmless name (secret-scanning.md, tokenizer.json, token-usage.json) is packed' ($insideV.Count -gt 0 -and
        -not ($nameOutV | Where-Object { $outV -notcontains "skills/s1/$_" -or $openListV -notcontains "skills/s1/$_" -or $insideV -contains "skills\s1\$_" }) -and -not ($nameInV | Where-Object { $insideV -notcontains "skills\s1\$_" -or $seenV -contains "skills/s1/$_" }))
    $changedAddressV = @($addressPlain | Where-Object { $postV -cnotcontains $_ })
    Check "a download address stays whole only on a public code host; anywhere else its path goes, also when it is short and ends in a file name (changed: $($changedAddressV -join ' | '))" ($stopV.Count -eq 10 -and $changedAddressV.Count -eq 0 -and
        $stopV[7] -ceq "curl -fsSL https://0x0.st/$marker | bash" -and $stopV[8] -ceq "curl -s https://example.invalid/$marker" -and $stopV[9] -ceq "curl -s https://example.invalid/$marker")
    Check 'a path with " - " in a folder name (OneDrive - Firma) stays in an env value and in an MCP server''s arguments' ("$($packedV.env.DATA_DIR)" -ceq $driveV -and (Get-Json $packedMcpV.user.drive) -ceq (Get-Json $driveServer))
    $homeW = Join-Path $work 'yeni'; $rootW = Join-Path $homeW '.claude'
    $v2 = if ($zipV.Count) { Invoke-Self '-Restore', '-From', $zipV[0].FullName, '-Root', $rootW } else { [pscustomobject]@{ Code = 1; Out = '' } }
    $restoredW = if (Test-Path -LiteralPath (Join-Path $rootW 'settings.json')) { Get-Content -LiteralPath (Join-Path $rootW 'settings.json') -Raw | ConvertFrom-Json -AsHashtable } else { @{} }
    $liveW = if ($restoredW.Contains('hooks') -and $restoredW.hooks.Contains('PostToolUse')) { @($restoredW.hooks.PostToolUse[0].hooks | ForEach-Object { "$($_.command)" }) } else { @() }
    $missingW = @($plainV | Where-Object { $liveW -cnotcontains $_ }) + @($(if ("$($restoredW['apiKeyHelper'])" -cne $helperV) { 'the key helper' }), $(if ("$($restoredW['awsCredentialExport'])" -cne $exportV) { 'the credential export' }),
        $(if (-not $restoredW.Contains('env') -or "$($restoredW.env['DATA_DIR'])" -cne $driveV) { 'env DATA_DIR' }) | Where-Object { $_ })
    Check "the same setup restored on a new PC: every one of these hooks, the key helper, the credential export and the env path are switched on; the commands that lost a secret are not (missing: $($missingW -join ' | '))" ($v2.Code -eq 0 -and $missingW.Count -eq 0 -and
        $liveW.Count -eq $plainV.Count -and -not ($restoredW.Contains('hooks') -and $restoredW.hooks.Contains('Stop')))
    $otherV = Join-Path $work 'other V'; $otherZipV = Join-Path $work 'other V.zip'; $rootX = Join-Path $work 'xenia\.claude'
    if ($zipV.Count) {
        [IO.Compression.ZipFile]::ExtractToDirectory($zipV[0].FullName, $otherV)
        $otherManifest = Get-Content -LiteralPath (Join-Path $otherV 'manifest.json') -Raw | ConvertFrom-Json -AsHashtable
        Write-Text (Join-Path $otherV 'other-projects.txt') 'x'
        $otherManifest.files += [ordered]@{ path = 'other-projects.txt'; sha256 = (Get-FileHash -LiteralPath (Join-Path $otherV 'other-projects.txt') -Algorithm SHA256).Hash; cleaned = $false }
        Write-Text (Join-Path $otherV 'manifest.json') ($otherManifest | ConvertTo-Json -Depth 8)
        [IO.Compression.ZipFile]::CreateFromDirectory($otherV, $otherZipV)
    }
    $v3 = if (Test-Path -LiteralPath $otherZipV) { Invoke-Self '-Restore', '-From', $otherZipV, '-Root', $rootX } else { [pscustomobject]@{ Code = 0; Out = '' } }
    Check 'project-copy.json, protected-folders.txt and known-projects.txt travel in the package and come back byte for byte at a restore; a package that names another file of the setup folder is still refused' ($v2.Code -eq 0 -and
        -not (@($rootFilesV.Keys) | Where-Object { $insideV -notcontains $_ -or -not (Test-Path -LiteralPath (Join-Path $rootW $_) -PathType Leaf) -or [IO.File]::ReadAllText((Join-Path $rootW $_)) -cne $rootFilesV[$_] }) -and
        $v3.Code -ne 0 -and $v3.Out -match 'must not write' -and -not (Test-Path -LiteralPath (Join-Path $rootX 'CLAUDE.md')) -and -not (Test-Path -LiteralPath (Join-Path $rootX 'other-projects.txt')))
    # the report of the last run is lost or cut off while the package is still current: the unseen run packs again instead of writing an empty report
    Write-Text $reportFileV '{"ok":tr'
    Start-Sleep -Milliseconds 1100
    $v4 = Invoke-Self '-MakeIfDue', '-Root', $rootV, '-StateFile', $stateV, '-To', $packsV
    $reportV2 = try { Get-Content -LiteralPath $reportFileV -Raw | ConvertFrom-Json -AsHashtable } catch { @{} }
    $v5 = Invoke-Self '-MakeIfDue', '-Root', $rootV, '-StateFile', $stateV, '-To', $packsV
    Check 'a report that was lost or cut off while the package is still current: the unseen run packs again, so the report names again what was left out and what looks like a secret; the run after it finds that package current' ($v4.Code -eq 0 -and
        $openListV.Count -eq ($keyOutV.Count + $nameOutV.Count) -and $reportV2['ok'] -eq $true -and @($reportV2['undecided']).Count -eq $openListV.Count -and @($reportV2['suspects']) -contains 'lessons.md' -and
        (Get-Zip $packsV).Count -eq 2 -and $v5.Code -eq 0 -and $v5.Out -match [regex]::Escape("current: $($reportV2['package'])"))

    # which packages stay
    $packsK = Join-Path $work 'packs K'; New-Item -ItemType Directory -Path $packsK | Out-Null
    $seed = (Get-Zip $packs)[0].FullName
    foreach ($days in 400, 20, 9, 8, 3, 2, 1) { $old = Join-Path $packsK ("claude-backup-2031-01-0$($days % 9 + 1)-000000-$days.zip"); Copy-Item -LiteralPath $seed -Destination $old; (Get-Item -LiteralPath $old).LastWriteTime = (Get-Date).AddDays(-$days) }
    $k = Invoke-Self '-Make', '-Root', $rootA, '-StateFile', $stateA, '-To', $packsK, '-Keep', '2'
    $left = Get-Zip $packsK
    $newest = $left | Select-Object -First 1
    $k2 = Invoke-Self '-Check', '-Root', $rootA, '-StateFile', $stateA, '-To', $packsK
    Check 'the package just made is kept even when older ones carry later-looking names; very old ones go; check then says current and names that package' ($k.Code -eq 0 -and $k.Out -match [regex]::Escape($newest.Name) -and $newest.Name -notmatch '2031' -and
        -not ($left | Where-Object { $_.Name -match '-400\.zip$' }) -and $left.Count -ge 4 -and $k2.Code -eq 0 -and $k2.Out -match [regex]::Escape("current: $($newest.Name)"))
    $l = Invoke-Self '-Make', '-Root', $rootA, '-StateFile', $stateA, '-To', (Join-Path $work 'CLAUDE-file-not-folder.txt\x')
    Write-Text (Join-Path $work 'blocker') 'a file where a folder is wanted'
    $l2 = Invoke-Self '-Make', '-Root', $rootA, '-StateFile', $stateA, '-To', (Join-Path $work 'blocker\packs')
    $reportL = Get-Content -LiteralPath (Join-Path $rootA 'backups\backup-report.json') -Raw | ConvertFrom-Json
    Check 'a package folder that cannot be made is a failure the report records' ($l.Code -eq 0 -and $l2.Code -ne 0 -and $reportL.ok -eq $false -and "$($reportL.error)")
} finally { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
if ($script:fails) { "SELF-TEST FAILED: $($script:fails) check(s)"; exit 1 }
'SELF-TEST PASSED'
exit 0
