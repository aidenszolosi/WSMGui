param([ValidateRange(2,60)][int] $Seconds = 10)

$ErrorActionPreference = 'Stop'
$api = 'http://127.0.0.1:17421'
$service = Invoke-RestMethod "$api/api/health" -TimeoutSec 10
$vm = Invoke-RestMethod "$api/api/vm/status" -TimeoutSec 15
if (!$vm.pid) { throw 'Start the WSM runtime before taking a performance sample.' }
$qemu = Get-Process -Id $vm.pid
$ownerId = (Get-NetTCPConnection -LocalAddress 127.0.0.1 -LocalPort 17421 -State Listen |
    Select-Object -First 1 -ExpandProperty OwningProcess)
$daemon = Get-Process -Id $ownerId
$processes = @($qemu,$daemon)
$ids = @($processes.Id)
$engineId = '^pid_(' + ($ids -join '|') + ')_'
$metrics = @()
$gpuJob = $null
try {
    try {
        # A stalled performance provider must not extend the frame and CPU sample.
        $startCounterJob = if (Get-Command Start-ThreadJob -ErrorAction SilentlyContinue) { 'Start-ThreadJob' } else { 'Start-Job' }
        $gpuJob = & $startCounterJob -ArgumentList ($Seconds + 4), $engineId -ScriptBlock {
            param($sampleCount, $sampleEngine)
            $paths = '\GPU Engine(*)\Utilization Percentage', '\Memory\Available MBytes',
                '\Memory\% Committed Bytes In Use', '\Memory\Pages Input/sec'
            Get-Counter $paths -SampleInterval 1 -MaxSamples $sampleCount -ErrorAction SilentlyContinue |
                ForEach-Object {
                    $samples = $_.CounterSamples
                    [pscustomobject]@{
                        Timestamp = $_.Timestamp
                        GpuAvailable = [bool]($samples | Where-Object Path -like '*\gpu engine(*' | Select-Object -First 1)
                        Engines = @($samples | Where-Object { $_.InstanceName -match $sampleEngine } |
                            Select-Object InstanceName,CookedValue)
                        Memory = @($samples | Where-Object Path -like '*\memory\*' | Select-Object Path,CookedValue)
                    }
                }
        }
    } catch {
        Write-Verbose "The Windows graphics counter could not be started."
    }
    $first = Invoke-RestMethod "$api/api/stream/status" -TimeoutSec 10
    $before = @{}
    $processes | ForEach-Object { $before[$_.Id] = $_.TotalProcessorTime.TotalSeconds }
    $started = Get-Date
    $timer = [Diagnostics.Stopwatch]::StartNew()
    Start-Sleep -Seconds $Seconds
    $after = Invoke-RestMethod "$api/api/stream/status" -TimeoutSec 10
    $interval = $timer.Elapsed.TotalSeconds
    $ended = Get-Date
    $cpu = @(Get-Process -Id $ids | ForEach-Object {
        [pscustomobject]@{
            Process = $_.ProcessName
            Pid = $_.Id
            TotalCpuPercent = [Math]::Round(100 * ($_.TotalProcessorTime.TotalSeconds - $before[$_.Id]) /
                $interval / [Environment]::ProcessorCount, 2)
            WorkingSetMiB = [Math]::Round($_.WorkingSet64 / 1MB)
        }
    })
    if ($gpuJob) {
        $null = Wait-Job -Job $gpuJob -Timeout 3
        $metrics = @(Receive-Job -Job $gpuJob -ErrorAction SilentlyContinue |
            Where-Object { $_.Timestamp -ge $started -and $_.Timestamp -le $ended })
    }
} finally {
    if ($gpuJob) { Remove-Job -Job $gpuJob -Force }
}
$gpu = @($metrics.Engines | Group-Object InstanceName | ForEach-Object {
    $stats = $_.Group.CookedValue | Measure-Object -Average -Maximum
    if ($stats.Maximum -gt 0) {
        [pscustomobject]@{
            Engine = $_.Name
            AveragePercent = [Math]::Round($stats.Average, 2)
            PeakPercent = [Math]::Round($stats.Maximum, 2)
        }
    }
} | Sort-Object PeakPercent -Descending)
$memory = $null
if ($metrics.Memory) {
    $memory = [pscustomobject]@{
        MinimumAvailableMiB = ($metrics.Memory | Where-Object Path -like '*\memory\available mbytes' |
            Measure-Object CookedValue -Minimum).Minimum
        PeakCommitPercent = ($metrics.Memory | Where-Object Path -like '*\memory\% committed bytes in use' |
            Measure-Object CookedValue -Maximum).Maximum
        PeakPagesInputPerSecond = ($metrics.Memory | Where-Object Path -like '*\memory\pages input/sec' |
            Measure-Object CookedValue -Maximum).Maximum
    }
}
$desktop = $null
if ($first.desktop -and $after.desktop) {
    $desktop = [pscustomobject]@{
        Width = $after.desktop.width
        Height = $after.desktop.height
        RawRfbMiBPerSecond = [Math]::Round(($after.desktop.rfb_raw_bytes - $first.desktop.rfb_raw_bytes) / $interval / 1MB, 2)
        FullFrameHandoffs = if ($null -ne $after.desktop.full_frame_handoffs) {
            $after.desktop.full_frame_handoffs - $first.desktop.full_frame_handoffs
        }
        PresentRetries = $after.desktop.present_retries - $first.desktop.present_retries
        LastRfbToPresentMs = $after.desktop.rfb_to_present_ms
        LastInputAckToNextPresentMs = $after.desktop.input_ack_to_next_present_ms
        LastPresentAgeMs = $after.desktop.last_present_age_ms
        InputSampleAgeMs = $after.desktop.input_sample_age_ms
    }
}
[pscustomobject]@{
    Service = $service.service
    Version = $service.version
    Mode = $vm.display_mode
    State = $vm.state
    Transport = $after.transport
    Seconds = [Math]::Round($interval, 2)
    HostCompositorAdapter = $vm.compositor_gpu
    QemuVcpus = $vm.vcpus
    GuestAllocationMiB = $vm.ram_mb
    SubmittedFramesPerSecond = [Math]::Round(($after.frames - $first.frames) / $interval, 2)
    Processes = $cpu
    GpuCountersAvailable = $true -in $metrics.GpuAvailable
    PerformanceCounterSamples = $metrics.Count
    GpuEngines = $gpu
    HostMemory = $memory
    Desktop = $desktop
} | ConvertTo-Json -Depth 5
