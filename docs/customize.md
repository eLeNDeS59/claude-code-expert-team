# Customize

English | [Türkçe](customize.tr.md)

You can adapt the copy you download for your own use. The first and intended step is the **Owner Profile**
near the top of `CLAUDE.md`. Under the licence (CC BY-ND 4.0) you may not publish a modified version.

## One thing to know first: every rule sentence is recorded

Every sentence of `CLAUDE.md` and of the files in `rules/` has an entry in the rule inventory
(`tools/rules-inventory.json`), and the rules check runs at every session start. So after **any** edit to those files
the check reports the changed sentences until the change is recorded and pinned:

1. record it: `rules-inventory.ps1 -Reword <id> -Why "<reason>"` for a changed sentence, `-Retire <id>` for a removed
   one, `-Add` for new ones (the check's own message names the id and the command);
2. pin it: replace the `$inventoryAnchor` line in `tools/rules-check.ps1` with the line `rules-inventory.ps1 -Pin`
   prints;
3. run `rules-check.ps1`: it must end with `RULES CHECK PASSED (26 agents)`.

The easy way: make the change by telling Claude what you want ("change rule X to ..., record it in the rule inventory
and pin it"). The lead's own rules (`rules/upkeep.md`) describe these steps. Agent files are not in the inventory; the
check only compares their model and effort with the tiering rule.

The core has a checked size limit (26,000 characters) and leaves about 150 characters for all six profile values
together, so keep each value to a few words, and whatever else you add to `CLAUDE.md` short; longer rules belong in a rule file.

## Owner Profile fields

| Placeholder | What to write | Example (made-up) |
|---|---|---|
| `{{OWNER_NAME}}` | Your name | Ayşe Yılmaz |
| `{{LANGUAGE}}` | Language of replies, summaries and reports | Turkish |
| `{{COUNTRY}}`, `{{TIMEZONE}}` | Country and time zone | Türkiye, UTC+3 |
| `{{LEGAL_MODULES}}` | The legal modules that apply to your projects | Türkiye + EU, or your own country |
| `{{TEST_DEVICES}}` | Test phones and emulators; which is your daily device; "none" if you have none | a phone (adb serial number) |
| `{{IMAGE_TOOL}}` | The tool you use for pictures and videos Claude asks for; "none" if you have none | any image generator you use |

You do not have to fill these in by hand: at your first session the lead introduces itself, asks your name and what it
cannot see for itself, writes the values and records them ("First Meeting" in `rules/upkeep.md`;
[install, step 3](install.md#3-meet-the-lead) says what you will see). If you edit them yourself, replace only the `{{...}}` part of each line and keep the
rest of the line (the recording step recognises a profile line by the words around the value), keep each value on one
line with no full stop, backtick or braces inside (a full stop splits the line for the rule inventory), then ask Claude
to record the profile in the rule inventory and pin it. A value you do not want to give becomes `not given`. If you do
not want to be asked at all, reword both places that ask: the "First Meeting" line at the top of `CLAUDE.md` and the
rule in `rules/upkeep.md` (and record the change).

## Legal module

`rules/legal-licences.md` contains an example module (Türkiye + EU). It is written as an example of how a country's
laws, official sources and platform policies are listed. The Owner Profile field `{{LEGAL_MODULES}}` names the modules
that apply to you; replace the example list with your own country's laws and official sources so `legal-ip-advisor`
works from them. The rest of the rule (decide from official sources, most conservative option) stays. The example list
is not complete (for example, it does not name the ePrivacy rules, the European Accessibility Act or the AI Act), and
`CC BY-SA` and `ODbL` in the licence rule also require adapted versions to be shared under the same licence.
The file's `paths:` list decides when it loads; add the file names your own legal texts use if they differ.

## Image and video tool

"Media Generation" in `rules/features-and-screens.md` tells Claude to make the pictures and videos a piece of work needs
itself, in the tool you name in `{{IMAGE_TOOL}}`, through the browser and signed in with your own account (it never
types passwords); style matching its siblings, no text, no brands or real products. When the browser cannot reach the
tool, Claude gives you a ready copy-paste prompt (purpose, size, style, exclusions) instead. Claude sizes the result,
places it and records its licence. Check that your tool's terms allow automated use; if not, tell Claude to give you
the prompt only.

## Safety settings and guards

`settings.example.json` holds an optional `permissions` block (`ask` and `deny` lists) and the `hooks` block for the
guards. Merge them into your own `~/.claude/settings.json`; do not overwrite your file. Delete any permission line you
do not want, or move it from `deny` to `ask` if you would rather be asked than blocked. For the hooks always take the
block `rules-check.ps1 -ExpectedHooks` prints for your own folder. See
[install, step 2](install.md#2-switch-the-guards-on-windows), [Safety settings](safety-and-backup.md#safety-settings) and
the Claude Code [permissions](https://code.claude.com/docs/en/permissions) and
[hooks](https://code.claude.com/docs/en/hooks) documentation.

- **Folders the delete guard also protects:** write one path per line into `~/.claude/protected-folders.txt` (a folder,
  or a single file). The delete guard finds project folders by itself.
- **Leaving a guard out:** do not register it. The rules check then fails and names it as not registered; the core's "Automatic guards" rule names all four, so reword that rule (and record it) if you leave one out
  for good.
- **Changing a guard:** each guard has a test file next to it. Run it after any change; a guard that fails its tests
  can block every command or protect nothing.

## Rules that are personal preferences

A few rules reflect how the original owner likes to work; change them for your own copy (and record the change):

- **Plain Words, No Code** (`CLAUDE.md` section 1): reword it if you read code.
- **Deletions Decided by the Lead** (`CLAUDE.md` section 2): agents list, the lead decides and tells you in one line.
  Reword it if you want to approve every deletion yourself.
- **Model names** (the agents' frontmatter and the tiering rule in `rules/lead-team.md`): only
  `security-auditor` uses the model name `fable`. If your Claude Code has no such model, change `model: fable` to
  `model: opus` in `agents/security-auditor.md` **and** move that one name in the tiering rule's "Defaults" sentence,
  then record it; the rules check compares the two places and does not accept `inherit` for an agent other than `project-lead`.
- **No lawyer referrals** (`rules/legal-licences.md`, `agents/legal-ip-advisor.md`): reword it if you want agents to
  say when a qualified person should decide.
- **The backup at session start:** read
  [Backup: what happens by itself](safety-and-backup.md#backup-what-happens-by-itself) before you register the session
  check.
- **Post-Quantum Encryption by Default** (`rules/encryption.md`) and the **skills and plugins compatibility map**
  (`rules/skills-plugins.md`) are general; keep them unless a project has a reason not to.

## Per-project rules

Each project can have its own `CLAUDE.md` with project details (names, features, devices, commands, the shared lock
folder, a standing approval you gave). The global files must stay general; the core says so at its top.

## Changes to the rules or agents

The project is published as-is; issues, discussions and pull requests are not accepted (see
[CONTRIBUTING.md](../CONTRIBUTING.md)). The original repository is updated only by the maintainer.
