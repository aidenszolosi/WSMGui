#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('Start', 'Stop', 'Restart')]
    [string] $Action = 'Start',

    [string] $Root = $env:WSM_ROOT,
    [ValidateRange(2, 16)]
    [int] $Vcpus = 8,
    [ValidateRange(4, 64)]
    [int] $MemoryGiB = 8,
    [ValidateSet('1920x1080', '2560x1440', '3200x1800', '3840x2160')]
    [string] $Resolution = '2560x1440'
)
$ErrorActionPreference = 'Stop'

if (!$Root) { throw 'Set WSM_ROOT or pass -Root with the path to your WSMGui test installation.' }
$rootPath = (Resolve-Path -LiteralPath $Root).ProviderPath
$expectedDaemon = Join-Path $rootPath 'bin\wsmd.exe'
$listener = Get-NetTCPConnection -LocalAddress '127.0.0.1' -LocalPort 17421 -State Listen -ErrorAction SilentlyContinue
if (!$listener) { throw 'Open WSMGui Manager from the selected test installation first.' }
$owner = Get-Process -Id $listener.OwningProcess -ErrorAction SilentlyContinue
if ($owner.Path -ne $expectedDaemon) { throw 'Port 17421 belongs to a different process or WSM installation.' }

$api = 'http://127.0.0.1:17421/api'
function Invoke-WsmPost([string] $Path, [string] $Body = '', [int] $Timeout = 30) {
    $reply = Invoke-RestMethod "$api/$Path" -Method Post -ContentType 'text/plain' -Body $Body -TimeoutSec $Timeout -SkipHttpErrorCheck
    if (!$reply.ok) { throw "WSMGui $Path failed: $($reply.error)" }
    return $reply
}

$health = Invoke-RestMethod "$api/health" -TimeoutSec 15
if ($health.service -ne 'wsm-desktop') { throw 'The loopback daemon is not WSMGui Desktop.' }
$state = Invoke-RestMethod "$api/vm/status" -TimeoutSec 15
if ($Action -eq 'Stop') {
    if ($state.pid) { Invoke-WsmPost 'vm/stop' -Timeout 150 }
    return
}

if ($state.display_mode -ne 'desktop') { throw 'Select Desktop mode in WSMGui Manager first.' }
if ($Action -eq 'Restart' -or !$state.pid) {
    $limits = Invoke-RestMethod "$api/settings/resources" -TimeoutSec 15
    $cpu = if ($PSBoundParameters.ContainsKey('Vcpus')) { $Vcpus } else { [Math]::Min($Vcpus, [int]$limits.max_cpus) }
    $mib = if ($PSBoundParameters.ContainsKey('MemoryGiB')) { $MemoryGiB * 1024 } else { [Math]::Min($MemoryGiB * 1024, [int]$limits.max_mib) }
    if ($cpu -lt 2 -or $cpu -gt $limits.max_cpus -or $mib -lt 4096 -or $mib -gt $limits.max_mib) {
        throw "This host supports up to $($limits.max_cpus) vCPUs and $($limits.max_mib) MiB with WSMGui."
    }
    if ($state.pid) { Invoke-WsmPost 'vm/stop' -Timeout 150 | Out-Null }
    Invoke-WsmPost 'settings/resources' "$cpu $mib" | Out-Null
    Invoke-WsmPost 'settings/display' $Resolution | Out-Null
    Write-Host "Starting WSMGui with $cpu vCPUs, $mib MiB and $Resolution."
}
Invoke-WsmPost 'desktop/open' -Timeout 120
