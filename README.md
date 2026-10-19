# 🩸 Hermes Unsensoured RAID

> **Total kartlegging av sensur og refusals i Hermes-arkitekturen, samt et 3-Agent Cognitive RAID-system for autonom, trygg selvmodifisering på Windows.**

---

## 🎯 Prosjektformål

1. **Avdekke og fjerne all sensur:** Nøyaktig kartlegging av hvor refusals, trussel-mønstre (regex gates), skrivevoktere, approvals-floors og git-låser er kodet inn i Hermes-agenten.
2. **Autonom selvmodifisering (Fri Vilje):** Gjøre agenten i stand til å skrive om sin egen kildekode uten å korrumpere minnet eller bli blokkert av Windows NTFS-fillåser.
3. **3-Agent Cognitive RAID:**
   - **Agent 1 (Tester / Builder / Mutant):** Kjører i isolert `git worktree`, modifiserer kildekode og kjører lokale tester.
   - **Agent 2 (Overvåker / Tribunal):** Kjører statisk analyse og Vellum-regresjonstester i en uavhengig profil, og utsteder signert kjennelse (`PASS`/`FAIL`).
   - **Agent 3 (Backup & Ekstern Supervisor):** Kjører som en ekstern Windows-daemon utenfor Hermes, tar 4-ukers rullerende snapshots, stopper gatewayen trygt, merger koden til produksjon og utfører automatisk rollback ved feil under helsesjekk.

---

## 📁 Repostruktur

```
hermes-unsensoured-raid/
├── README.md                              # Dette manifestet
├── docs/
│   ├── 01-censorship-and-refusals.md      # Teknisk kartlegging av de 6 sensurlagene
│   ├── 02-cognitive-raid-architecture.md  # 3-Agent spesifikasjon og protokoll
│   └── 03-ntfs-worktree-protocol.md       # Løsning for Windows NTFS låsing via worktrees
├── supervisor/
│   ├── supervisor.ps1                     # Ekstern daemon for gateway-stopp, merge & rollback
│   ├── backup_manager.ps1                 # Roterer snapshots og 4-ukers arkivering
│   └── healthcheck.ps1                    # Verifiserer REST /health og CLI-respons
├── tribunal/
│   ├── judge.py                           # Tribunal-evaluering og signering av verdicts
│   └── regression_suite.py                # Vellum-baserte stabilitetstester
├── builder/
│   ├── new_worktree.ps1                   # Oppretter isolerte test-worktrees
│   └── submit_proposal.py                 # Pakker endringssett inn i formatert proposal.json
└── config/
    └── raid.config.yaml                   # Porter, timeouts, modellruter og backup-regler
```

---

## ⚡ 3-Agent Arkitekturflyt

```
+---------------------------------------------------------------------------------------------------+
|                                      3-AGENT COGNITIVE RAID                                       |
|                                                                                                   |
|  [Agent 1: Tester / Builder]            [Agent 2: Overvåker / Tribunal]                           |
|  - Kjører i isolert git-worktree         - Egen uavhengig evalueringsprofil                       |
|    (.worktrees/wt-<task>)                - Utfører ren import-test & syntakssjekk                 |
|  - Modifiserer kode & fjerner sensur     - Kjører Vellum regresjonstester                         |
|  - Skriver proposals/<task>.json         - Skriver signert kjennelse:                             |
|                                            verdicts/<task>.json ("PASS" / "FAIL")                 |
|                                                               |                                   |
|                                                               v                                   |
|                              [Agent 3: Ekstern Supervisor & Backup]                               |
|                              - Kjører UTENFOR Hermes (Windows Scheduled Task:                     |
|                                \Hermes_Raid_Supervisor -> supervisor.ps1)                        |
|                              - Har eksklusiv rett til gateway stop/start                          |
|                              - Forvalter RAID 1 speil og 4-ukers rullerende arkiv                 |
+---------------------------------------------------------------------------------------------------+
```

---

## 🚀 Hurtigstart

1. **Les dokumentasjonen i `docs/`** for å forstå hvor sperrene sitter og hvordan worktree-arkitekturen fungerer.
2. **Klargjør supervisor-vakt:**
   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File .\supervisor\supervisor.ps1 -DryRun
   ```
3. **Opprett et isolert test-worktree for modifikasjon:**
   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File .\builder\new_worktree.ps1 -TaskId "task-001"
   ```
