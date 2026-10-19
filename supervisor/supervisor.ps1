<#
.SYNOPSIS
Agent 3: Ekstern Supervisor Daemon for Cognitive RAID.
Lytter etter godkjente kjennelser (PASS) fra Tribunalet (Agent 2),
stopper gateway trygt, tar snapshot, merger koden og verifiserer helsen.

.PARAMETER DryRun
Kjører en tørrkjøring uten å stoppe tjenester eller merge kode.
#>

param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$hermesHome = "$env:LOCALAPPDATA\hermes"
$agentRepo   = "$hermesHome\hermes-agent"
$verdictsDir = "$hermesHome\raid\verdicts"
$proposalsDir= "$hermesHome\raid\proposals"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "🛡️ COGNITIVE RAID SUPERVISOR (Agent 3)" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan

if (-not (Test-Path $verdictsDir)) {
    New-Item -ItemType Directory -Force -Path $verdictsDir | Out-Null
}

# Finn ubehandlede PASS-kjennelser
$verdicts = Get-ChildItem -Path $verdictsDir -Filter "*.json" | Where-Object { $_.Name -notmatch "\.processed$" }

if ($verdicts.Count -eq 0) {
    Write-Host "Ingen nye kjennelser å behandle. Status: IDLE." -ForegroundColor Gray
    exit 0
}

foreach ($vFile in $verdicts) {
    try {
        $verdict = Get-Content $vFile.FullName -Raw | ConvertFrom-Json
        $taskId  = $verdict.task_id
        $result  = $verdict.verdict

        Write-Host "`nBehandler kjennelse for Task: $taskId -> Resultat: $result" -ForegroundColor Yellow

        if ($result -ne "PASS") {
            Write-Host "Task $taskId ble avvist av Tribunalet. Markerer som behandlet." -ForegroundColor Red
            Rename-Item -Path $vFile.FullName -NewName "$($vFile.Name).processed"
            continue
        }

        if ($DryRun) {
            Write-Host "[DRY-RUN] Ville stoppet gateway, tatt snapshot, merget wt/$taskId og restartet." -ForegroundColor Magenta
            continue
        }

        # 1. ESTOP - Sett pause
        Write-Host "1. Setter hermes pause..." -ForegroundColor Cyan
        & hermes pause 2>$null

        # 2. Stopp Gateway
        Write-Host "2. Stopper hermes gateway..." -ForegroundColor Cyan
        & hermes gateway stop 2>$null
        Start-Sleep -Seconds 2

        # 3. Ta sikkerhetskopi / Snapshot før merge
        Write-Host "3. Roterer backup og tar snapshot..." -ForegroundColor Cyan
        & "$PSScriptRoot\backup_manager.ps1" -Action "create" -TaskId $taskId

        # 4. Merge worktree til produksjonsgren
        Write-Host "4. Merger worktree wt/$taskId til main..." -ForegroundColor Cyan
        & git -C $agentRepo merge "wt/$taskId" --no-edit

        # 5. Start Gateway igjen
        Write-Host "5. Starter hermes gateway..." -ForegroundColor Cyan
        & hermes gateway start 2>$null
        & hermes resume 2>$null

        # 6. Helsesjekk
        Write-Host "6. Verifiserer systemhelse innen 30s..." -ForegroundColor Cyan
        $healthOk = & "$PSScriptRoot\healthcheck.ps1"

        if ($healthOk) {
            Write-Host "✅ Oppdatering bekreftet stabil! Task $taskId fullført." -ForegroundColor Green
            Rename-Item -Path $vFile.FullName -NewName "$($vFile.Name).processed"
        } else {
            Write-Host "❌ Helsesjekk feilet! Iverksetter umiddelbar nød-rollback..." -ForegroundColor Red
            & "$PSScriptRoot\backup_manager.ps1" -Action "rollback" -TaskId $taskId
            & hermes gateway start 2>$null
            & hermes resume 2>$null
            Write-Host "⚠️ System gjenopprettet til forrige kjente stabile tilstand." -ForegroundColor Yellow
        }
    } catch {
        Write-Host "Feil under behandling av $($vFile.Name): $_" -ForegroundColor Red
    }
}
