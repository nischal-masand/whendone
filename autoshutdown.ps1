# Sleeps or shuts down the PC once every running Claude Code task has finished.
#   Claude Code hooks call:  autoshutdown.ps1 busy|idle   (hook JSON on stdin)
#   You run:                 autoshutdown.ps1 -Action Sleep|Shutdown [-DryRun]
param(
    [ValidateSet('Sleep', 'Shutdown', 'busy', 'idle')] [string]$Action = 'Sleep',
    [int]$CountdownSeconds = 30,
    [int]$StaleMinutes = 30,
    [switch]$DryRun
)
$dir = Join-Path $env:LOCALAPPDATA 'claude-autoshutdown'

if ($Action -in 'busy', 'idle') {
    $h = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $id = $h.session_id -replace '[^\w-]', ''
    if (-not $id) { exit 0 }
    $marker = Join-Path $dir $id
    if ($Action -eq 'busy') { New-Item -ItemType Directory -Force $dir | Out-Null; Set-Content $marker $h.transcript_path }
    else { Remove-Item $marker -ErrorAction SilentlyContinue }
    exit 0
}

# A session counts as running while its marker exists and its transcript (or subagent logs) changed recently.
# The recency check drops interrupted or crashed sessions, since Stop never fires for those.
function Get-Running {
    $cutoff = (Get-Date).AddMinutes(-$StaleMinutes)
    Get-ChildItem $dir -File -ErrorAction SilentlyContinue | Where-Object {
        $files = @($_)
        $t = Get-Content $_.FullName -ErrorAction SilentlyContinue
        if ($t) { $files += @(Get-Item $t -ErrorAction SilentlyContinue) + @(Get-ChildItem ($t -replace '\.jsonl$', '') -Recurse -File -ErrorAction SilentlyContinue) }
        @($files | Where-Object LastWriteTime -gt $cutoff).Count -gt 0
    }
}

Write-Host "Activated: $Action once all Claude Code tasks finish. Press Ctrl+C or close this window to cancel."
$seen = $false; $idleSince = $null
while ($true) {
    $n = @(Get-Running).Count
    if ($n) { $seen = $true; $idleSince = $null; $msg = "$n task(s) running..." }
    elseif (-not $seen) { $msg = 'Waiting for a Claude task to start...' }
    else {
        if (-not $idleSince) { $idleSince = Get-Date }
        $left = [int]($CountdownSeconds - ((Get-Date) - $idleSince).TotalSeconds)
        if ($left -le 0) { break }
        $msg = "All tasks done. $Action in ${left}s"
    }
    Write-Host ("`r[{0:HH:mm:ss}] {1}" -f (Get-Date), $msg).PadRight(60) -NoNewline
    Start-Sleep -Seconds 2
}

Write-Host ''
if ($DryRun) { Write-Host "DRY RUN: would $Action now."; exit 0 }
if ($Action -eq 'Shutdown') { shutdown.exe /s /t 0 }  # no /f: apps with unsaved work can still stop it
else { Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.Application]::SetSuspendState('Suspend', $false, $false) | Out-Null }
