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
function Start-Watcher($name) {
    Start-Process powershell -PassThru -NoNewWindow -RedirectStandardOutput "$tmp\$name.txt" -ArgumentList `
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$script`"", '-Action', 'Sleep', '-DryRun', '-CountdownSeconds', '2', '-StaleMinutes', '1'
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

    $p = Start-Watcher 'never'; $procs += $p
    Assert-True (-not $p.WaitForExit(6000)) 'watcher never fires if no task ran since activation'
    Write-Host 'ALL PASSED'
}
finally {
    $procs | Where-Object { -not $_.HasExited } | ForEach-Object { $_.Kill() }
    Start-Sleep -Milliseconds 500
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
