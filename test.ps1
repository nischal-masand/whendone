# Self-check: drives the hooks and a -DryRun watcher against a temp folder. Never sleeps or shuts down.
#   powershell -NoProfile -ExecutionPolicy Bypass -File test.ps1
$ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot 'autoshutdown.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) "autoshutdown-test-$PID"
New-Item -ItemType Directory $tmp | Out-Null
$env:LOCALAPPDATA = $tmp  # inherited by the child processes below
$transcript = Join-Path $tmp 'abc.jsonl'; Set-Content $transcript '{}'
$marker = Join-Path $tmp 'claude-autoshutdown\abc'
$json = @{ session_id = 'abc'; transcript_path = $transcript } | ConvertTo-Json -Compress

function Invoke-Hook($verb) { $json | powershell -NoProfile -ExecutionPolicy Bypass -File $script $verb }
function Assert-True($cond, $what) { if (-not $cond) { throw "FAIL: $what" }; Write-Host "ok: $what" }
function Start-Watcher($name, [int]$countdown = 2, [switch]$dialog) {
    $a = '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$script`"", '-Action', 'Sleep', '-DryRun', '-CountdownSeconds', $countdown, '-StaleMinutes', '1'
    if (-not $dialog) { $a += '-NoDialog' }
    Start-Process powershell -PassThru -NoNewWindow -RedirectStandardOutput "$tmp\$name.txt" -ArgumentList $a
}

$procs = @()
try {
    Invoke-Hook busy
    Assert-True ((Get-Content $marker) -eq $transcript) 'busy hook writes marker'

    $p = Start-Watcher 'normal'; $procs += $p
    Assert-True (-not $p.WaitForExit(5000)) 'watcher waits while a task runs'
    Invoke-Hook idle
    Assert-True (-not (Test-Path $marker)) 'idle hook removes marker'
    Assert-True ($p.WaitForExit(10000)) 'watcher fires after task finishes'
    Assert-True ((Get-Content "$tmp\normal.txt" -Raw) -match 'DRY RUN: would Sleep') 'dry run does not act'

    Invoke-Hook busy
    $p = Start-Watcher 'stale'; $procs += $p
    Assert-True (-not $p.WaitForExit(4000)) 'watcher sees the running task'
    $old = (Get-Date).AddMinutes(-5)
    (Get-Item $marker).LastWriteTime = $old; (Get-Item $transcript).LastWriteTime = $old
    Assert-True ($p.WaitForExit(10000)) 'interrupted task (stale transcript) counts as finished'

    # Countdown box (or, with no desktop, the console fallback): a task starting again stops the countdown
    Invoke-Hook busy
    $p = Start-Watcher 'dialog' 10 -dialog; $procs += $p
    Assert-True (-not $p.WaitForExit(3000)) 'watcher with the countdown box sees the running task'
    Invoke-Hook idle
    Start-Sleep -Seconds 4
    Invoke-Hook busy
    Assert-True (-not $p.WaitForExit(9000)) 'a task starting again closes the countdown box'
    Invoke-Hook idle
    Assert-True ($p.WaitForExit(18000)) 'countdown box ends the wait when its time runs out'
    Assert-True ((Get-Content "$tmp\dialog.txt" -Raw) -match 'DRY RUN: would Sleep') 'countdown box run does not act'

    $p = Start-Watcher 'never'; $procs += $p
    Assert-True (-not $p.WaitForExit(6000)) 'watcher never fires if no task ran since activation'
    Write-Host 'ALL PASSED'
}
finally {
    $procs | Where-Object { -not $_.HasExited } | ForEach-Object { $_.Kill() }
    Start-Sleep -Milliseconds 500
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
