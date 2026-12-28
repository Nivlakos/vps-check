[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string] $Iperf3Path,
    [string] $Destination = 'E:\UserData\Downloads'
)
$ErrorActionPreference = 'Stop'
$exe = (Resolve-Path -LiteralPath $Iperf3Path).Path
& $exe --version | Select-Object -First 1 | Out-Host
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Open PowerShell as Administrator for the temporary IPv4 MTU setting.'
}
$runDir = Join-Path $Destination ('WireGuard-test-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force -Path $runDir | Out-Null
$rows = New-Object 'System.Collections.Generic.List[object]'
$servers = @(
    @{ Name = 'RuVDS'; Profile = 'client02'; Local = '10.30.0.4'; Target = '10.30.0.1' }
    @{ Name = 'FirstByte'; Profile = 'WG-client19'; Local = '10.214.10.20'; Target = '10.214.10.1' }
)
$pingSamples = {
    param([string] $Target, [int] $Seconds)
    $ping = New-Object System.Net.NetworkInformation.Ping
    try {
        $end = [DateTime]::UtcNow.AddSeconds($Seconds)
        while ([DateTime]::UtcNow -lt $end) {
            $utc = [DateTime]::UtcNow
            $ms = $null
            try {
                $reply = $ping.Send($Target, 1000)
                if ($reply.Status -eq 'Success') { $ms = [double]$reply.RoundtripTime }
            } catch {}
            [pscustomobject]@{ Utc = $utc.ToString('o'); RttMs = $ms }
            $sleep = 500 - ([DateTime]::UtcNow - $utc).TotalMilliseconds
            if ($sleep -gt 0) { Start-Sleep -Milliseconds ([int]$sleep) }
        }
    } finally { $ping.Dispose() }
}
function Get-PingStats($Samples) {
    $all = @($Samples)
    $ok = @($all | Where-Object { $null -ne $_.RttMs })
    if ($all.Count -eq 0) { return @{ Mean = $null; Loss = $null; Jitter = $null; Count = 0 } }
    $mean = if ($ok.Count) { [Math]::Round(($ok.RttMs | Measure-Object -Average).Average, 2) }
    $jitter = $null
    if ($ok.Count -gt 1) {
        $diff = for ($i = 1; $i -lt $ok.Count; $i++) { [Math]::Abs($ok[$i].RttMs - $ok[$i-1].RttMs) }
        $jitter = [Math]::Round(($diff | Measure-Object -Average).Average,2)
    }
    return @{ Mean = $mean; Loss = [Math]::Round(100 * ($all.Count - $ok.Count) / $all.Count, 2); Jitter = $jitter; Count = $all.Count }
}
function Invoke-Iperf($Server, [int]$Round, [string]$Direction, [bool]$Udp, $Baseline) {
    $type = if ($Udp) { 'UDP' } else { 'TCP' }
    $prefix = Join-Path $runDir "$Round-$($Server.Name)-$Direction-$type"
    $options = @('-c',$Server.Target,'-B',$Server.Local,'-p','5201','-J')
    if ($Udp) {
        $options += @('-u','-b','1M','-l','1000','-t','10')
    } else {
        $options += @('-P','4','-O','3','-t','30')
    }
    if ($Direction -eq 'down') { $options += '-R' }
    $job = $null
    $proc = $null
    $started = [DateTime]::UtcNow
    try {
        if (-not $Udp) {
            $job = Start-Job -ScriptBlock $pingSamples -ArgumentList $Server.Target, 38
            Start-Sleep -Seconds 2
        }
        $started = [DateTime]::UtcNow
        $proc = Start-Process -FilePath $exe -ArgumentList $options -PassThru -NoNewWindow -RedirectStandardOutput "$prefix.json" -RedirectStandardError "$prefix.err.txt"
        if (-not $proc.WaitForExit(48000)) {
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            throw "iperf3 timeout. See $prefix.err.txt"
        }
        $ended = [DateTime]::UtcNow
        $loaded = Get-PingStats @()
        if ($job) {
            $null = Wait-Job $job -Timeout 45
            $samples = @(Receive-Job $job)
            $samples | Export-Csv "$prefix-ping.csv" -NoTypeInformation -Encoding UTF8
            $loaded = Get-PingStats ($samples | Where-Object {
                $t = [DateTimeOffset]::Parse($_.Utc).UtcDateTime
                $t -ge $started.AddSeconds(4) -and $t -le $ended.AddSeconds(-1)
            })
        }
        $result = Get-Content -LiteralPath "$prefix.json" -Raw | ConvertFrom-Json
        if ($proc.ExitCode -ne 0 -or $result.error) { throw "iperf3 failed: $($result.error). See $prefix.json" }
        $received = $result.end.sum_received
        $udpStats = $null
        if ($Udp) {
            foreach ($candidate in @($result.end.sum_received,$result.end.sum)) {
                if ($candidate -and $null -ne $candidate.jitter_ms) { $udpStats = $candidate; break }
            }
            if (-not $udpStats) { throw "No receiver jitter/loss fields in $prefix.json." }
            $received = $udpStats
        }
        $rows.Add([pscustomobject][ordered]@{
            Host = $Server.Name; Profile = $Server.Profile; Round = $Round; Direction = $Direction; Protocol = $type
            StartUtc = $started.ToString('o'); EndUtc = $ended.ToString('o')
            ReceivedMbps = [Math]::Round([double]$received.bits_per_second / 1000000, 3)
            TcpRetransmits = $result.end.sum_sent.retransmits
            IdleMeanRttMs = $Baseline.Mean; IdleLossPct = $Baseline.Loss; IdleRttVariationMs = $Baseline.Jitter
            LoadedMeanRttMs = $loaded.Mean; LoadedLossPct = $loaded.Loss; LoadedRttVariationMs = $loaded.Jitter; LoadedIcmpSamples = $loaded.Count
            UdpJitterMs = $udpStats.jitter_ms; UdpLossPct = $udpStats.lost_percent
            RemoteIperfCpuPct = $result.end.cpu_utilization_percent.remote_total
        })
        $rows | Export-Csv (Join-Path $runDir 'summary.csv') -NoTypeInformation -Encoding UTF8
        Write-Host "$($Server.Name) $type $Direction saved."
    } finally {
        if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
        if ($job) { Remove-Job $job -Force -ErrorAction SilentlyContinue }
    }
}
foreach ($round in 1..3) {
    foreach ($server in $servers) {
        Write-Host "Round $round of 3"
        $null = Read-Host "Turn off the previous tunnel, enable $($server.Profile), then press Enter"
        $selected = Get-NetIPAddress -IPAddress $server.Local -AddressFamily IPv4 -ErrorAction SilentlyContinue |
                    Select-Object -First 1
        if (-not $selected) { throw "Tunnel address $($server.Local) is absent." }
        $alternate = $servers | Where-Object { $_.Name -ne $server.Name }
        if (Get-NetIPAddress -IPAddress $alternate.Local -AddressFamily IPv4 -ErrorAction SilentlyContinue) {
            throw 'Both test tunnels are active. Enable only the requested tunnel.'
        }
        $index = $selected.InterfaceIndex
        $oldMtu = (Get-NetIPInterface -InterfaceIndex $index -AddressFamily IPv4).NlMtu
        if (-not $oldMtu) { throw 'Cannot determine IPv4 interface MTU.' }
        try {
            Set-NetIPInterface -InterfaceIndex $index -AddressFamily IPv4 -NlMtuBytes 1280 -PolicyStore ActiveStore
            $samples = @(& $pingSamples $server.Target 10)
            $samples | Export-Csv (Join-Path $runDir "$round-$($server.Name)-idle-ping.csv") -NoTypeInformation -Encoding UTF8
            $idle = Get-PingStats $samples
            if ($idle.Loss -eq 100) { throw "Internal address $($server.Target) did not answer any idle pings." }
            $directions = if ($round -eq 2) { @('down','up') } else { @('up','down') }
            foreach ($direction in $directions) { Invoke-Iperf $server $round $direction $false $idle; Start-Sleep -Seconds 6 }
            if ($round -eq 3) {
                foreach ($direction in @('up','down')) { Invoke-Iperf $server $round $direction $true $idle; Start-Sleep -Seconds 3 }
            }
        } finally {
            Set-NetIPInterface -InterfaceIndex $index -AddressFamily IPv4 -NlMtuBytes $oldMtu -PolicyStore ActiveStore
        }
    }
}
Write-Host "Results: $runDir"
Write-Host 'Turn off the test tunnel and send summary.csv plus the test JSON files.'
