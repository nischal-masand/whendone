# Sleeps or shuts down the PC once every running Claude Code task has finished.
#   Claude Code hooks call:  autoshutdown.ps1 busy|idle   (hook JSON on stdin)
#   You run:                 autoshutdown.ps1 -Action Sleep|Shutdown [-DryRun] [-NoDialog]
# The final countdown shows in a box with Cancel; -NoDialog keeps it in this console instead.
param(
    [ValidateSet('Sleep', 'Shutdown', 'busy', 'idle')] [string]$Action = 'Sleep',
    [int]$CountdownSeconds = 30,
    [int]$StaleMinutes = 30,
    [switch]$DryRun,
    [switch]$NoDialog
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

# Countdown box, topmost: returns go (time ran out, or "Sleep now"), cancel, or busy (a task started again).
# Throws where there is no desktop to show it on; the caller then counts down in the console.
# shortcut: PowerShell 5.1 is not DPI-aware, so Windows scales the box (slightly soft on high-DPI screens).
function Show-Countdown {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    [Windows.Forms.Application]::EnableVisualStyles()
    $verb = if ($Action -eq 'Shutdown') { 'shut down' } else { 'sleep' }
    $note = if ($DryRun) { "`n`nTest run: nothing will happen." } else { '' }
    $text = { param($s) "Your PC will $verb in $s second$(if ($s -ne 1) { 's' }).$note" }
    $end = (Get-Date).AddSeconds($CountdownSeconds)
    $st = @{ nextCheck = (Get-Date).AddSeconds(2) }

    $form = New-Object Windows.Forms.Form -Property @{
        Text = 'whendone'; FormBorderStyle = 'FixedDialog'; MaximizeBox = $false; MinimizeBox = $false
        StartPosition = 'CenterScreen'; TopMost = $true; ClientSize = '400,150'; Font = New-Object Drawing.Font 'Segoe UI', 9
    }
    $icon = New-Object Windows.Forms.PictureBox -Property @{ Image = [Drawing.SystemIcons]::Warning.ToBitmap(); Location = '20,20'; Size = '32,32' }
    $title = New-Object Windows.Forms.Label -Property @{ Text = 'Claude is done'; Location = '68,18'; AutoSize = $true; Font = New-Object Drawing.Font 'Segoe UI', 11, ([Drawing.FontStyle]::Bold) }
    $body = New-Object Windows.Forms.Label -Property @{ Text = (& $text $CountdownSeconds); Location = '68,46'; Size = '312,56' }
    $go = New-Object Windows.Forms.Button -Property @{ Text = $(if ($Action -eq 'Shutdown') { 'Shut down now' } else { 'Sleep now' }); Location = '186,108'; Size = '110,28'; DialogResult = 'OK' }
    $cancel = New-Object Windows.Forms.Button -Property @{ Text = 'Cancel'; Location = '304,108'; Size = '80,28'; DialogResult = 'Cancel' }
    $form.Controls.AddRange(@($icon, $title, $body, $go, $cancel))
    $form.CancelButton = $cancel  # Esc cancels. Cancel also has focus, so a stray Enter keeps the PC on.
    $form.Add_Shown({ $form.Activate(); $cancel.Focus() })

    $timer = New-Object Windows.Forms.Timer -Property @{ Interval = 200 }
    $timer.Add_Tick({
        $left = [math]::Ceiling(($end - (Get-Date)).TotalSeconds)
        if ($left -le 0) { $form.DialogResult = 'OK'; return }
        $body.Text = & $text $left
        if ((Get-Date) -ge $st.nextCheck) {
            $st.nextCheck = (Get-Date).AddSeconds(2)
            if (@(Get-Running).Count) { $form.DialogResult = 'Retry' }
        }
    })
    $timer.Start()
    try { $r = $form.ShowDialog() } finally { $timer.Dispose(); $form.Dispose() }
    switch ($r) { 'OK' { 'go' } 'Retry' { 'busy' } default { 'cancel' } }
}

Write-Host "Activated: $Action once all Claude Code tasks finish. Press Ctrl+C or close this window to cancel."
$seen = $false; $idleSince = $null
while ($true) {
    $n = @(Get-Running).Count
    if ($n) { $seen = $true; $idleSince = $null; $msg = "$n task(s) running..." }
    elseif (-not $seen) { $msg = 'Waiting for a Claude task to start...' }
    else {
        if (-not $NoDialog) {
            Write-Host ("`r[{0:HH:mm:ss}] All tasks done. Countdown box is open." -f (Get-Date)).PadRight(60) -NoNewline
            try { $r = Show-Countdown }
            catch { $r = $null; $NoDialog = $true; Write-Host "`nNo countdown box ($($_.Exception.Message)). Counting down here." }
            if ($r -eq 'go') { break }
            if ($r -eq 'cancel') { Write-Host "`nCancelled. The PC stays on."; exit 0 }
            if ($r -eq 'busy') { continue }
        }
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
