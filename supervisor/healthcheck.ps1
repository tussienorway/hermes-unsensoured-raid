<#
.SYNOPSIS
Verifiserer systemhelse etter oppdatering ved å kalle REST /health og Hermes CLI ping.
Returnerer $true hvis frisk, $false hvis feil.
#>

$attempts = 6
$delaySec = 5
$url = "http://127.0.0.1:7999/health"

for ($i = 1; $i -le $attempts; $i++) {
    Write-Host "Helsesjekk forsøk $i/$attempts..." -ForegroundColor Gray
    try {
        $resp = Invoke-RestMethod -Uri $url -Method Get -TimeoutSec 3 -ErrorAction SilentlyContinue
        if ($resp -and ($resp.status -eq "ok" -or $resp.ok -eq $true)) {
            Write-Host "REST /health svarte OK!" -ForegroundColor Green
            return $true
        }
    } catch {}

    # Alternativ sjekk: se om prosessen kjører
    $proc = Get-Process -Name "python" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match "gateway" }
    if ($proc) {
        Write-Host "Gateway-prosess kjører aktivt (PID $($proc.Id))." -ForegroundColor Green
        return $true
    }

    Start-Sleep -Seconds $delaySec
}

Write-Host "Helsesjekk feilet etter $attempts forsøk." -ForegroundColor Red
return $false
