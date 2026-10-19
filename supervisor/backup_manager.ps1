<#
.SYNOPSIS
Forvalter 4-ukers rullerende snapshots (kode + databaser + config).
#>

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("create", "rollback", "prune")]
    [string]$Action,

    [string]$TaskId = "manual"
)

$ErrorActionPreference = "Stop"

$hermesHome   = "$env:LOCALAPPDATA\hermes"
$agentRepo    = "$hermesHome\hermes-agent"
$generations  = "$hermesHome\raid\generations"
$mirrorRepo   = "$hermesHome\raid\mirror\hermes-agent"

New-Item -ItemType Directory -Force -Path $generations | Out-Null

switch ($Action) {
    "create" {
        $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
        $genDir = "$generations\gen-$timestamp-$TaskId"
        New-Item -ItemType Directory -Force -Path $genDir | Out-Null

        Write-Host "Oppretter snapshot: $genDir" -ForegroundColor Cyan

        # Git commit hash
        $commit = git -C $agentRepo rev-parse HEAD
        $commit | Set-Content "$genDir\commit.txt"

        # Kopi av ikke-git tilstand
        $stateFiles = @("config.yaml", "state.db", "memory_store.db", "SOUL.md")
        foreach ($f in $stateFiles) {
            $src = "$hermesHome\$f"
            if (Test-Path $src) {
                Copy-Item -Path $src -Destination "$genDir\$f" -Force
            }
        }
        Write-Host "Snapshot opprettet OK." -ForegroundColor Green
    }

    "rollback" {
        $latest = Get-ChildItem -Path $generations -Directory | Sort-Object CreationTime -Descending | Select-Object -First 1
        if (-not $latest) {
            Write-Host "Finner ingen tidligere snapshots å rulle tilbake til!" -ForegroundColor Red
            return
        }

        Write-Host "Gjenoppretter fra forrige snapshot: $($latest.FullName)" -ForegroundColor Red
        $commit = Get-Content "$($latest.FullName)\commit.txt" -Raw
        $commit = $commit.Trim()

        # Hard reset av git til forrige commit
        git -C $agentRepo reset --hard $commit

        # Gjenopprett databaser og filer
        $stateFiles = @("config.yaml", "state.db", "memory_store.db", "SOUL.md")
        foreach ($f in $stateFiles) {
            $backupFile = "$($latest.FullName)\$f"
            if (Test-Path $backupFile) {
                Copy-Item -Path $backupFile -Destination "$hermesHome\$f" -Force
            }
        }
        Write-Host "Rollback fullført." -ForegroundColor Green
    }

    "prune" {
        # Slett snapshots eldre enn 28 dager (4 uker)
        $limit = (Get-Date).AddDays(-28)
        $oldGens = Get-ChildItem -Path $generations -Directory | Where-Object { $_.CreationTime -lt $limit }
        foreach ($g in $oldGens) {
            Write-Host "Fjerner utgått generasjon: $($g.Name)" -ForegroundColor Gray
            Remove-Item -Recurse -Force $g.FullName
        }
    }
}
