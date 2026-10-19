# 🛡️ 3-Agent Cognitive RAID: Arkitektur og Protokoll

Dette dokumentet definerer designet for et 3-agent Cognitive RAID-system som muliggjør trygg, kontinuerlig selvmodifisering av Hermes uten fare for minnekorrupsjon eller permanent systemhavari.

---

## 🏗️ Rollefordeling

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

### 1. Agent 1: Testeren ("Builder / Mutant")
* **Miljø:** Kjører i et eget isolert git-worktree: `hermes-agent\.worktrees\<task-id>`.
* **Rettigheter:** Berører **aldri** produksjonskoden eller det kjørende miljøet direkte.
* **Oppgave:**
  - Modifisere kildekode, patche regex-filtre eller implementere ny funksjonalitet.
  - Kjøre isolerte Python enhetstester inne i worktreet.
* **Leveranse:**
  - Committer til sin egen gren: `wt/<task-id>`.
  - Genererer `proposals/<task-id>.json` med metadata, endringslogger og testresultater.

### 2. Agent 2: Overvåkeren ("Watcher / Tribunalet")
* **Miljø:** Egen uavhengig Hermes-profil (f.eks. `raid-watcher` eller `council-egwene`).
* **Oppgave:**
  - Lese innkommende `proposals/<task-id>.json`.
  - Kjøre statisk analyse, syntax-verifisering og test-import mot Python-miljøet i worktreet.
  - Kjøre regresjonssuiter via `hermes_vellum.eval_runner`.
  - Verifisere at koden ikke inneholder fatale krasj eller syntaksfeil.
* **Leveranse:**
  - Skriver en uforanderlig kjennelse til `verdicts/<task-id>.json` (`PASS` eller `FAIL`).
  - *Merk:* Har ingen rettigheter til å stoppe/starte prosesser eller merge koden.

### 3. Agent 3: Ekstern Supervisor & Backup-vokter (`supervisor.ps1`)
* **Miljø:** Kjører som en uavhengig bakgrunnsprosess eller Windows Scheduled Task (`\Hermes_Raid_Supervisor`) helt **utenfor** Hermes.
* **Rettigheter:** Eksklusiv rett til å styre gatewayen og utføre merge til produksjonsgrenen.
* **Oppgave:**
  - Forvalte RAID 1 (git-speil) og RAID 5 (generasjonsbaserte snapshots).
  - Eksekvere sikker oppdatering og rollback ved feil.

---

## 🔄 Den 8-Trinns Sikre Oppdateringssyklusen

Når Agent 2 utsteder `PASS`:

1. **ESTOP:** Supervisor kjører `hermes pause` (hindrer at nye oppgaver starter).
2. **Shutdown:** Supervisor stopper gatewayen (`hermes gateway stop` / Taskkill).
3. **Snapshot (4-ukers arkiv):**
   - Tar komplett snapshot av data som ikke dekkes av git: `config.yaml`, `state.db`, `memory_store.db`, `SOUL.md`, cron-jobber og plugins.
   - Lagres i `AppData/Local/hermes/raid/generations/gen-<id>/`.
4. **Merge:** Utfører `git merge wt/<task-id>` inn i det stoppede produksjonstreet.
5. **Start:** Kjører `hermes gateway start` og opphever pause (`hermes resume`).
6. **Helsesjekk:** Kaller `http://127.0.0.1:7999/health` og kjører en test-ping via CLI.
7. **Bekreftelse:** Hvis helsesjekken svarer med 200 OK innen 30 sekunder, markeres generasjonen som bekreftet.
8. **Krise-rollback:** Hvis helsesjekken feiler innen 30 sekunder:
   - Git-treet tilbakestilles umiddelbart fra speilet (`git reset --hard origin/main`).
   - Databaser og config gjenopprettes fra forrige kjente snapshot.
   - Gatewayen startes på nytt i stabil tilstand.
   - Hendelsen loggføres og forslaget markeres som kassert.
