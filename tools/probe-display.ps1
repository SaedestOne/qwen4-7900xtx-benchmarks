param([string]$OutRoot = "C:\Projects\qwen4-7900xtx-benchmarks\bench-results")

# Reports which AMD adapter is attached to an active display, and how much dedicated
# VRAM each adapter is holding. Run before and after moving the monitor cable so a
# run is only started once the XTX is confirmed off display duty.

$adapters = Get-CimInstance Win32_VideoController | Select-Object Name, PNPDeviceID, Status
"=== adapters ==="
$adapters | Format-Table -AutoSize | Out-String -Width 150

"=== active display configuration ==="
$cfgRoot = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Configuration"
$active = Get-ChildItem $cfgRoot -ErrorAction SilentlyContinue | ForEach-Object {
    $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
    $sets = Get-ChildItem $_.PSPath -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^\d+$' }
    foreach ($s in $sets) {
        $sp = Get-ItemProperty $s.PSPath -ErrorAction SilentlyContinue
        if ($sp.ActiveSize.cx -gt 0) {
            [pscustomobject]@{
                ConfigKey = $_.PSChildName.Substring(0, [Math]::Min(24, $_.PSChildName.Length))
                ActiveW   = $sp.ActiveSize.cx
                ActiveH   = $sp.ActiveSize.cy
            }
        }
    }
}
$active | Format-Table -AutoSize | Out-String -Width 120

"=== dedicated VRAM in use, by adapter LUID ==="
$mem = (Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage' -ErrorAction SilentlyContinue).CounterSamples |
    Where-Object { $_.CookedValue -gt 0 } |
    Select-Object @{n='Adapter'; e={ ($_.InstanceName -split '_luid_')[1] }}, @{n='MiB'; e={ [math]::Round($_.CookedValue / 1MB) }} |
    Sort-Object MiB -Descending
$mem | Format-Table -AutoSize | Out-String -Width 80

"=== engine-side headroom (last run) ==="
$last = Get-ChildItem $OutRoot -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match 'standard' } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($last) {
    $res = Join-Path $last.FullName "results.json"
    if (Test-Path $res) {
        $j = Get-Content $res -Raw | ConvertFrom-Json
        "run dir : $($last.Name)"
        "gpu     : $($j.configuration.gpu.name) / $($j.configuration.gpu.memory_bytes)"
    }
}
