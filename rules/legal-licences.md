---
paths:
  - "**/LICENSE*"
  - "**/LICENCE*"
  - "**/NOTICE*"
  - "**/licences/**"
  - "**/licenses/**"
  - "**/build.gradle"
  - "**/build.gradle.kts"
  - "**/libs.versions.toml"
  - "**/package.json"
  - "**/composer.json"
  - "**/Podfile"
  - "**/Package.swift"
  - "**/requirements*.txt"
  - "**/pyproject.toml"
  - "**/pubspec.yaml"
  - "**/Cargo.toml"
  - "**/*.csproj"
  - "**/*privacy*"
  - "**/*Privacy*"
  - "**/*consent*"
  - "**/*Consent*"
  - "**/*terms*"
  - "**/*Terms*"
  - "**/*.ttf"
  - "**/*.otf"
  - "**/*.woff"
  - "**/*.woff2"
  - "**/*.mp3"
  - "**/*.wav"
  - "**/*.ogg"
  - "**/*.m4a"
---

# Legal Compliance and Licences

Part of the global constitution (`~/.claude/CLAUDE.md`) and a hard guardrail: read it before adding any third-party library, image, font, sound, dataset or code, and before any feature or text that touches personal data, consent, payment, advertising, store policy or privacy.

- **Statutory Legal Compliance (Researched by Us):** Every project must comply with all applicable laws. The list below is an example module (Türkiye + EU): replace it with the legal modules of the Owner Profile and keep the rest of the rule as it is.
  - **Türkiye first:** KVKK (Personal Data Protection Law & regulations), TTK (Turkish Commercial Code incl. record keeping), TKHK (Consumer Protection Law & Distance Contracts Regulation), Law No. 6563 (e-commerce & commercial electronic messages), Commercial Advertising Regulation & Advertising Board decisions, FSEK (Law on Intellectual and Artistic Works), and Medical Device regulations.
  - **EU (when EU users are served):** GDPR, MDR, DSA.
  - **Platform/Store Policies:** Google Play, App Store, YouTube.
  - `legal-ip-advisor` verifies every feature against primary official texts (in the example module `mevzuat.gov.tr`, `kvkk.gov.tr`, the Official Gazette, `eur-lex`, and official platform policy pages; in your module your own country's official sources) and implements the most compliant, conservative option.
  - **Never refer the owner to a lawyer or end with "consult a lawyer" lists.** Decide directly from official sources and state in **one line** which rule governs the choice. Surface only genuinely high-risk ambiguities (fines, store removal) where official texts remain unclear—in one line, alongside the conservative fallback applied meanwhile. Write privacy notices, consent flows, retention, and deletion logic to match.
- **Commercial Licences & IP:** Use third-party images, datasets, fonts, audio, and code **only under licences permitting paid commercial distribution** (`CC0`, Public Domain, `CC BY`, `CC BY-SA`, `MIT`, `Apache-2.0`, `BSD`, `ISC`, `OFL`, `ODbL` with attribution). Never use `GPL`, `AGPL`, `LGPL-static`, `NC`, `ND`, `"personal use"`, or unclear licences (study restrictive repos for concepts only; never copy code). Log source, author, and licence in the project's licences folder (the one its own `CLAUDE.md` names; never create a second one).
