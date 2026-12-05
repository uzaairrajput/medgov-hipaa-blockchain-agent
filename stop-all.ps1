# Stops everything from both projects: web apps (8000, 8100), both MultiChain nodes (cleanly), Ollama.
$impl = "D:\blockchain-implementation"
$ref = "D:\blockchain-referral"

foreach ($port in 8000, 8100) {
    $c = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    if ($c) { Stop-Process -Id $c.OwningProcess -Force -Confirm:$false; Write-Host "web app on port $port stopped" }
}

# clean MultiChain shutdown so the chain data is never corrupted
if (Test-Path "$impl\data\multichain\medgov-audit") {
    & "$impl\tools\multichain\multichain-cli.exe" medgov-audit "-datadir=$impl\data\multichain" stop 2>$null | Out-Null
    Write-Host "MultiChain medgov-audit stopped"
}
if (Test-Path "$ref\data\multichain\referral-gov") {
    & "$ref\tools\multichain\multichain-cli.exe" referral-gov "-datadir=$ref\data\multichain" stop 2>$null | Out-Null
    Write-Host "MultiChain referral-gov stopped"
}

Get-Process | Where-Object { $_.Path -like "$impl\tools\ollama\*" } | Stop-Process -Force -Confirm:$false
Write-Host "Ollama stopped"
Start-Sleep 3
$left = Get-NetTCPConnection -LocalPort 8000, 8100, 6820, 6830, 11434 -State Listen -ErrorAction SilentlyContinue
if ($left) { Write-Host "Still listening on: $($left.LocalPort -join ', ')" } else { Write-Host "All stopped." }
