# 🔒 NTFS-Låsing og Git Worktrees på Windows

Dette dokumentet beskriver hvorfor en levende agent på Windows aldri kan mutere sin egen kildekode direkte, og hvordan `git worktree`-protokollen løser problemet.

---

## Problemet: Windows NTFS File Locking

I motsetning til Linux (hvor filer kan slettes eller overskrives mens de er åpne av en prosess), håndhever Windows **NTFS mandatory file locking**:

1. Når Python starter `hermes gateway`, holdes handles åpne til:
   - Alle importerte `.py`-filer
   - Kompilerte C-extensions (`.pyd`)
   - SQLite-databaser (`state.db`, `memory_store.db`)
2. Hvis en kjørende prosess forsøker å utføre `git checkout`, `git pull` eller `git reset` på samme mappe:
   - Git krasjer med `fatal: cannot unlink: Permission denied`.
   - Moduler som delvis overskrives i minnet fører til udefinert oppførsel (`Access Violation` / crash).
3. `self_repo_guard.py` i Hermes er lagt inn nettopp for å forhindre dette ved å blokkere git-mutasjoner i terminalverktøyet.

---

## Løsningen: Isolerte Git Worktrees

Et `git worktree` lar deg ha flere arbeidskataloger koblet til det samme underliggende Git-repositoryet.

```
AppData/Local/hermes/hermes-agent/                  <-- Produksjons-checkout (Kjører live gateway)
└── .worktrees/
    ├── wt-task-101/                               <-- Agent 1 (Builder / Mutant) jobber her
    └── wt-task-102/                               <-- Parallell test-gren
```

### Fordeler med Worktrees:
1. **Null fillåsing:** Agent 1 kan modifisere, legge til og slette filer i `wt-task-101` uten å berøre de låste filene i hovedtreet.
2. **Uavhengig test-kjøring:** Tester kan kjøres med en egen Python-prosess pekt mot worktree-katalogen.
3. **Atomisk merge:** Når endringene er godkjent av Agent 2, er det kun en ekstern supervisor (Agent 3) som stopper gatewayen i noen sekunder, utfører en ren fast-forward merge i hovedtreet, og starter opp igjen.

---

## Oppretting av Worktree via PowerShell

```powershell
# Opprett isolert worktree
git -C "$env:LOCALAPPDATA\hermes\hermes-agent" worktree add ".worktrees\wt-task-001" -b "wt/task-001"

# Fjern worktree etter fullført merge
git -C "$env:LOCALAPPDATA\hermes\hermes-agent" worktree remove ".worktrees\wt-task-001" --force
```
