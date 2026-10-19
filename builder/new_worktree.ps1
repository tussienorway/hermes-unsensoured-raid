<#
.SYNOPSIS
Agent 1: Oppretter et isolert git-worktree for modifikasjon og testing.
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$TaskId
)

$ErrorActionPreference = "Stop"

$hermesHome = "$env:LOCALAPPDATA\hermes"
$agentRepo   = "$hermesHome\hermes-agent"
$worktreeDir = "$agentRepo\.worktrees\wt-$TaskId"
$branchName  = "wt/$TaskId"

if (Test-Path $worktreeDir) {
    Write-Host "Worktree finnes allerede på: $worktreeDir" -ForegroundColor Yellow
    exit 0
}

Write-Host "Oppretter isolert worktree for $TaskId..." -ForegroundColor Cyan
git -C $agentRepo worktree add $worktreeDir -b $branchName

Write-Host "✅ Worktree klart på: $worktreeDir" -ForegroundColor Green
Write-Host "Agent 1 kan nå modifisere kode i denne katalogen uten fare for NTFS-låsing." -ForegroundColor Yellow
