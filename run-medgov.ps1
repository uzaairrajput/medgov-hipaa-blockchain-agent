# Starts MedGov: MultiChain (6820) + Ollama/Llama 3.2 (11434) + web app (8000), then opens the browser.
# Run:  right-click -> "Run with PowerShell", or double-click run-medgov.bat
$root = $PSScriptRoot
Set-Location $root
. "$root\env.ps1"                  # all caches on D:, models, MultiChain credentials, crisis line
& "$root\start-services.ps1"       # MultiChain node + Ollama (skips whatever is already running)

if (Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue) {
    Write-Host "MedGov web app already running on port 8000"
    Start-Process "http://127.0.0.1:8000/"
    return
}

# open the browser once the app answers (models take ~20 s to load)
Start-Job -ScriptBlock {
    for ($i = 0; $i -lt 120; $i++) {
        try { Invoke-WebRequest -UseBasicParsing "http://127.0.0.1:8000/health" -TimeoutSec 2 | Out-Null; Start-Process "http://127.0.0.1:8000/"; break } catch { Start-Sleep 1 }
    }
} | Out-Null

Write-Host ""
Write-Host "MedGov starting on http://127.0.0.1:8000/  (keys: .cache\tmp\init.txt and .cache\tmp\teacher_key.txt)"
Write-Host "Keep this window open. Press Ctrl+C to stop the web app."
python -m medgov.cli serve
