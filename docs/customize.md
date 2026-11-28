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

## Per-project rules

Each project can have its own `CLAUDE.md` with project details (names, features, devices, commands). The global file
must stay general; the template says so at its top.

## Changes to the rules or agents

The project is published as-is; issues, discussions and pull requests are not accepted (see
[CONTRIBUTING.md](../CONTRIBUTING.md)). The original repository is updated only by the maintainer.
