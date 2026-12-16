param(
    [Parameter(Mandatory = $true)][string]$ConfigPath,
    [Parameter(Mandatory = $true)][string]$Label,
    [int]$Runs = 5,
    [string]$Notes = "",
    [string]$Quant = "",
    [string]$Revision = "",
    [string]$CustomPack = "",
    [string]$OutRoot = "C:\Projects\qwen4-7900xtx-benchmarks\bench-results",
    [string]$WorkDir = "C:\Projects\qwen4-7900xtx-benchmarks",
    [int]$WindowStart = 1,
    [int]$WindowEnd = 0
)

$ErrorActionPreference = "Stop"
# the runner writes to <cwd>/bench-results, so the working directory decides where results land
Set-Location $WorkDir
$log = Join-Path $OutRoot "_logs\$Label-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
New-Item -ItemType Directory -Force -Path (Split-Path $log) | Out-Null

function Log([string]$m) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m
    $line | Tee-Object -FilePath $log -Append | Write-Host
}

# --- GPU ordinal: the device lister of the engine the run configs resolve to ---
# Portable: resolved from LOCALAPPDATA, so no user path is baked into this file.
$deviceExe = Join-Path $env:LOCALAPPDATA "Strata\components\shapes\q4_lite\engine\0.1.49.1-windows-x86_64-hip-local\strata-device.exe"
if (-not (Test-Path $deviceExe)) {
    $deviceExe = Join-Path $env:LOCALAPPDATA "Strata\components\engine\0.1.73-windows-x86_64-hip-rdna3\strata-device.exe"
}
$ord = "1"
if (Test-Path $deviceExe) {
    try {
        $lines = (& $deviceExe --list-devices 2>&1) -join "`n"
        $m = [regex]::Match($lines, 'device\s+(\d+):[^\r\n]*7900 XTX')
        if ($m.Success) { $ord = $m.Groups[1].Value }
        Log "device list: $($lines -replace "`n", ' | ')"
    } catch { Log "device detection failed, defaulting ordinal 1" }
}

# --- Proven environment settings (mirrors the strataai / test profile functions) ---
$env:HIP_VISIBLE_DEVICES           = $ord
$env:STRATA_ARENA_PIN_GIB          = "11"
$env:STRATA_RAM_KEEP_GIB           = "0"
$env:STRATA_HIPBLASLT_TABLE        = "off"
$env:STRATA_GR_RDNA_Q8             = "1"
$env:STRATA_GR_RDNA_A8             = "1"
$env:STRATA_QSA_PREFILTER          = "0"
$env:STRATA_RESIDENT_HEADROOM_GIB  = "4"

# The --background string below records "power plan High performance" as a run
# condition. Warn (never change) if the machine is on another plan, so published
# provenance cannot silently disagree with reality.
$planGuid = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'   # Windows "High performance"
if ((powercfg /getactivescheme) -notmatch $planGuid) {
    Log "WARN active power plan is not High performance ($planGuid); set it before benchmarking or the recorded --background condition will be false"
}

function Stop-ServeStack {
    Get-CimInstance Win32_Process -Filter "Name='strata.exe'" | Where-Object { $_.CommandLine -match '--serve' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'strata\.py|serve\.server' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -match 'strata\.cmd.*serve' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    $deadline = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $deadline -and (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue)) {
        Start-Sleep -Milliseconds 300
    }
}

$end = if ($WindowEnd -gt 0) { $WindowEnd } else { $Runs }
Log "==== $Label | runs $WindowStart..$end of $Runs | config: $ConfigPath ===="
Log "ordinal=$ord"

for ($i = $WindowStart; $i -le $end; $i++) {
    Log "--- run $i/$Runs starting ---"
    Stop-ServeStack

    $gpuBefore = (Get-Counter '\GPU Engine(*)\Utilization Percentage' -ErrorAction SilentlyContinue).CounterSamples |
        Where-Object { $_.CookedValue -gt 1 }
    if ($gpuBefore) { Log "WARN other GPU activity before run: $(($gpuBefore | ForEach-Object { $_.InstanceName }) -join ',')" }

    $benchArgs = @(
        "bench", "run",
        "--profile", $ConfigPath,
        "--suite", "standard-v1",
        "--track", "custom",
        "--track-notes", $Notes,
        "--quantization", $Quant,
        "--model-revision", $Revision,
        "--custom-pack", $CustomPack,
        "--background", "single display 1x 2560x1440 on iGPU (XTX not display driver); RadeonSoftware UI closed; power plan High performance; no other GPU clients",
        "--load-timeout", "420",
        "--optional-concurrency"
    )

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $exit = 1
    $prevEap = $ErrorActionPreference
    # native stderr becomes an ErrorRecord; with EAP=Stop that aborts the loop before the log is written
    $ErrorActionPreference = "Continue"
    try {
        & strata @benchArgs 2>&1 | Tee-Object -FilePath (Join-Path $OutRoot "_logs\$Label-run$i-console.txt") | Write-Host
        $exit = $LASTEXITCODE
    } catch {
        Log "run $i threw: $($_.Exception.Message)"
    }
    $ErrorActionPreference = $prevEap
    $sw.Stop()
    Log "--- run $i/$Runs finished rc=$exit in $([math]::Round($sw.Elapsed.TotalMinutes,1)) min ---"

    if ($exit -ne 0) { Log "WARN run $i failed with rc=$exit" }
    Start-Sleep -Seconds 15
}

# --- End-of-window cleanup, verified ---
# The runner shuts its own engine down; this is the belt-and-braces pass. A serve
# process leaking past this point would refill VRAM and poison the next batch, so
# re-check after killing and log what the cards are left holding.
Stop-ServeStack
$leftover = @(Get-CimInstance Win32_Process -Filter "Name='strata.exe'" | Where-Object { $_.CommandLine -match '--serve' })
if ($leftover.Count) {
    Log "WARN serve process(es) survived cleanup: pid $(($leftover | ForEach-Object { $_.ProcessId }) -join ',')"
} else {
    Log "cleanup verified: no strata --serve process remains"
}
try {
    foreach ($s in (Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage').CounterSamples) {
        Log "adapter $($s.InstanceName): $([math]::Round($s.RawValue / 1MB)) MiB dedicated after cleanup"
    }
} catch { Log "could not read GPU adapter memory counters" }
Log "==== $Label window complete ===="
