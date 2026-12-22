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
---

# Encryption

Part of the global constitution (`~/.claude/CLAUDE.md`) and a hard guardrail: read it before any work that stores users' data, sends it over a network, backs it up or syncs it between devices, and before any key exchange; a file name that carries none of the usual words does not load it, so the task decides, not the file name.

- **Post-Quantum Encryption by Default (ML-KEM, FIPS 203):** In every project, new or existing, every key exchange that protects user data (network connections, end-to-end or shared-data encryption, backups and sync between devices) uses **hybrid ML-KEM**: classical X25519 plus ML-KEM-768 (e.g. the `X25519MLKEM768` TLS group), never ML-KEM alone and never the classical part alone. The data itself is encrypted with **AES-256-GCM** or **ChaCha20-Poly1305**; data kept only on the device is encrypted with AES-256-GCM under a key held in the platform keystore (Android Keystore / iOS Keychain/Secure Enclave), which is already quantum-resistant and needs no ML-KEM. Use only the platform's own crypto API or a vetted library under an allowed licence (e.g. BoringSSL/Conscrypt, Bouncy Castle, CryptoKit); never write crypto primitives by hand. Existing projects move over the next time their security, network, or storage layer is touched: old data must still decrypt, migration is tested on a copy first, and nothing the user stored is lost. `security-auditor` checks this rule in every review and verifies the exact API against official docs (`context7`) before use.
