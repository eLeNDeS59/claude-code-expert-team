# Customize

English | [Türkçe](customize.tr.md)

You can adapt the copy you download for your own use. The first and intended step is to fill in the **Owner profile**
at the top of `CLAUDE.md`. Under the licence (CC BY-ND 4.0) you may not publish a modified version.

## Owner profile fields

| Placeholder | What to write | Example (made-up) |
|---|---|---|
| `{{OWNER_NAME}}` | Your name | Ayşe Yılmaz |
| `{{LANGUAGE}}` | Language of replies, summaries and reports | Turkish |
| `{{COUNTRY}}`, `{{TIMEZONE}}` | Country and time zone | Türkiye, UTC+3 |
| `{{LEGAL_MODULES}}` | The legal modules that apply to your projects | Türkiye + EU, or your own country |
| `{{TEST_DEVICES}}` | Test phones and emulators; which is your daily device; empty if none | Pixel 8 (adb serial number) |
| `{{IMAGE_TOOL}}` | The tool you use for pictures and videos Claude asks for; empty if none | any image generator you use |

After filling the profile, delete the "START HERE" comment at the top.

## Legal module

Section 2 contains the "Legal compliance — example module (Türkiye + EU)". It is written as an example of how a
country's laws, official sources and platform policies are listed. The Owner profile field `{{LEGAL_MODULES}}` names
the modules that apply to you; list your own country's laws and official sources there so `legal-ip-advisor` works
from them. The rest of the rule (decide from official sources, most conservative option, no lawyer lists) stays.

## Image and video tool

Section 6 ("Media Generation") tells Claude to give you a ready copy-paste prompt (purpose, size, style matching its
siblings, no text, no brands or real products) whenever work needs a picture or video, without being asked. Name your
tool in `{{IMAGE_TOOL}}`. Claude operates that tool itself only if you have granted it browser access, signed in with
your own account (it never types passwords). A fallback tool is used only when your usual tool is out of quota. Claude
sizes the result, places it and records its licence.

## Safety settings

`settings.example.json` is an optional `permissions` block (`ask` and `deny` lists). Merge it into your own
`~/.claude/settings.json`; do not overwrite your file. Delete any line you do not want, or move it from `deny` to `ask`
if you would rather be asked than blocked. See "Safety settings" in the [README](../README.md) and the
[Claude Code permissions documentation](https://code.claude.com/docs/en/permissions).

## Rules that are personal preferences

A few rules reflect how the original owner likes to work and are worded so you can change them for your own copy:

- **Plain Words, No Code** (section 1): delete it if you read code.
- **Deletions Decided by the Lead** (section 2): the file includes the stricter alternative (approve every deletion
  yourself) in italics; use it if you prefer.
- **Model names** (section 4 and the agents' frontmatter): `security-auditor` uses the model name `fable`. If your
  Claude Code has no such model, change `model: fable` to `model: inherit` in `agents/security-auditor.md`.
- **Post-Quantum Encryption by Default** (section 2) and the **Installed Skills & Plugins compatibility map**
  (section 4) are general; keep them unless a project has a reason not to.

## Per-project rules

Each project can have its own `CLAUDE.md` with project details (names, features, devices, commands). The global file
must stay general; the template says so at its top.

## Changes to the rules or agents

The project is published as-is; issues, discussions and pull requests are not accepted (see
[CONTRIBUTING.md](../CONTRIBUTING.md)). The original repository is updated only by the maintainer.
