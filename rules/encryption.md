---
paths:
  - "**/*crypt*"
  - "**/*Crypt*"
  - "**/*cipher*"
  - "**/*Cipher*"
  - "**/*keystore*"
  - "**/*KeyStore*"
  - "**/*Keystore*"
  - "**/*keychain*"
  - "**/*Keychain*"
  - "**/network_security_config.xml"
  - "**/*backup*"
  - "**/*Backup*"
  - "**/*sync*"
  - "**/*Sync*"
  - "**/*tls*"
  - "**/*Tls*"
  - "**/*database*"
  - "**/*Database*"
  - "**/*DataStore*"
  - "**/*storage*"
  - "**/*Storage*"
  - "**/*network*"
  - "**/*Network*"
  - "**/*Http*"
  - "**/*Api*"
  - "**/*.sql"
  - "**/migrations/**"
  - "**/supabase/**"
  - "**/*.rules"
---

# Encryption

Part of the global constitution (`~/.claude/CLAUDE.md`) and a hard guardrail: read it before any work that stores users' data, sends it over a network, backs it up or syncs it between devices, before any key exchange, and before a database, a table, a view, a function, a storage bucket, a live channel or its access rules are created or changed; a file name that carries none of the usual words does not load it, so the task decides, not the file name.

- **Post-Quantum Encryption by Default (ML-KEM, FIPS 203):** In every project, new or existing, every key exchange that protects user data (network connections, end-to-end or shared-data encryption, backups and sync between devices) uses **hybrid ML-KEM**: classical X25519 plus ML-KEM-768 (e.g. the `X25519MLKEM768` TLS group), never ML-KEM alone and never the classical part alone. The data itself is encrypted with **AES-256-GCM** or **ChaCha20-Poly1305**; data kept only on the device is encrypted with AES-256-GCM under a key held in the platform keystore (Android Keystore / iOS Keychain/Secure Enclave), which is already quantum-resistant and needs no ML-KEM. A page in a browser has no such keystore, and a key that lies beside the data protects little: a page keeps on the device only what must survive a reload, says so to its user, never a password, card data or a secret key, and a sign-in token only where the sign-in provider's own library keeps it, removes a draft only once it is saved, and a sign-in token at sign-out, and `security-auditor` decides whether encrypting it there is worth its cost, naming the threat it would stop. Use only the platform's own crypto API or a vetted library under an allowed licence (e.g. BoringSSL/Conscrypt, Bouncy Castle, CryptoKit); never write crypto primitives by hand. Existing projects move over the next time their security, network, or storage layer is touched: old data must still decrypt, migration is tested on a copy first, and nothing the user stored is lost. `security-auditor` checks this rule in every review and verifies the exact API against official docs (`context7`) before use.
- **Every Row Has an Owner (owner rule):** wherever an app, a page or a game reaches a database, file storage or a live channel without our own server in between, the provider's own access rules decide who reads and writes what, never the app's code. They are written in the migration or rules file that creates the table, collection, bucket or channel, and both change only through such files, never by hand in the provider's console. In Postgres row-level security (RLS) is on for every table a client role can reach, with a policy only for the operations the app needs (none means denied) that names the signed-in user or the row's group; another provider's security rules do the same. A rule for adding or changing checks the row as it will be: nobody adds a row for someone else or hands one over. What its owner must not change (role, price, balance, score) sits where that user cannot write. Who the caller is and the caller's group or role come only from what the provider verified and the caller cannot edit, never from profile data or a field the request sends. Rules add up, so one loose rule opens the data: a rule that lets everyone in (`true`, "signed in" alone, a test mode) is written only for reading what is meant to be public, with a comment that says so. A view runs with the caller's rights (`security_invoker`); a function that runs with its owner's rights checks the caller itself and is callable only by the roles named for it; the key that skips these rules (service role, admin SDK) never leaves the server (`paid-services.md`). Behind our own server every query is bound to the caller likewise. The proof is a kept test on a local emulator (where the provider has none, a test project with made-up data and its own row in `paid-services.md`), never on live data, through the public key: it takes its list from the database's own catalog or the rules file, fails on anything unlisted, tries to list, read, add, change, hand over and delete each as its owner, as another signed-in user, as a guest and as nobody, and reads each row back afterwards (a refusal can be silent), and passes only when everything not meant to be allowed was refused; plus, before release and after each deployment of rules or migrations, a read-only check of the live project (the provider's advisor or a catalog query, within `paid-services.md`) showing nothing reachable without rules and nothing that differs from the repository. `security-auditor` runs both for every change that creates or alters a table, a view, a function, a bucket, a channel or an access rule, whatever the project's type or size; an existing project is checked the first time a session works on its data, and anything found open is reported to the owner (of the Owner Profile) at once and closed together with its rules and test. Where the platform the product lives in fixes the rule, we write none, and it gives no emulator or second account, the promise is "by hand" and its trial is what the one account tried on another user's data: the report names it and the platform's sentence, says that no second person tried it, and the product defines nothing that loosens that rule.
