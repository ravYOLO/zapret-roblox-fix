param(
    [switch]$DryRun,
    [switch]$Revert
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
    throw "curl.exe not found. Windows 10 (1803+) or Windows 11 is required."
}

$HostsPath = Join-Path $env:SystemRoot "System32\drivers\etc\hosts"
$BackupPath = Join-Path $env:SystemRoot "System32\drivers\etc\hosts.bak-roblox"
$MarkerStart = "# >>> ROBLOX-CDN-FIX START"
$MarkerEnd = "# <<< ROBLOX-CDN-FIX END"

function Test-IsAdmin {
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Remove-ManagedBlock {
    param([string]$Text)
    $pattern = "(?ms)\r?\n?$([regex]::Escape($MarkerStart)).*?$([regex]::Escape($MarkerEnd))\r?\n?"
    $cleaned = [regex]::Replace($Text, $pattern, "`r`n")
    return $cleaned.TrimEnd("`r", "`n")
}

function Write-HostsSafe {
    param([string]$NewContent)
    if (-not (Test-IsAdmin)) {
        throw "Administrator privileges are required to modify $HostsPath"
    }
    if (-not (Test-Path $BackupPath)) {
        Copy-Item -LiteralPath $HostsPath -Destination $BackupPath -Force
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($HostsPath, $NewContent + "`r`n", $utf8NoBom)
    & ipconfig /flushdns | Out-Null
}

if ($Revert) {
    $raw = [System.IO.File]::ReadAllText($HostsPath)
    $cleaned = Remove-ManagedBlock -Text $raw
    if ($DryRun) {
        Write-Host "[DryRun] Would remove ROBLOX-CDN-FIX block from $HostsPath" -ForegroundColor Yellow
        exit 0
    }
    Write-HostsSafe -NewContent $cleaned
    Write-Host "[OK] Roblox CDN entries removed from hosts and DNS cache flushed." -ForegroundColor Green
    exit 0
}

# Target Roblox domains and their AWS CloudFront aliases.
$Targets = @(
    @{ Domain = "tr.rbxcdn.com";  Alias = "traws.rbxcdn.com";  Path = "/180DAY-313b4c1c2732485248b2f3808d8ad889/150/150/Image/Png/noFilter"; MinBytes = 30000; Expect200 = $true }
    @{ Domain = "fts.rbxcdn.com"; Alias = "ftsaws.rbxcdn.com"; Path = "/"; MinBytes = 0; Expect200 = $false }
    @{ Domain = "setup.rbxcdn.com"; Alias = "setup-aws.rbxcdn.com"; Path = "/version"; MinBytes = 5; Expect200 = $true }
    @{ Domain = "clientsettingscdn.roblox.com"; Alias = "clientsettingsaws.rbxcdn.com"; Path = "/v2/client-version/WindowsPlayer"; MinBytes = 20; Expect200 = $true }
    @{ Domain = "js.rbxcdn.com";     Alias = "jsaws.rbxcdn.com";     Path = "/"; MinBytes = 0; Expect200 = $false }
    @{ Domain = "css.rbxcdn.com";    Alias = "cssaws.rbxcdn.com";    Path = "/"; MinBytes = 0; Expect200 = $false }
    @{ Domain = "images.rbxcdn.com"; Alias = "imagesaws.rbxcdn.com"; Path = "/"; MinBytes = 0; Expect200 = $false }
    @{ Domain = "static.rbxcdn.com"; Alias = "staticaws.rbxcdn.com"; Path = "/"; MinBytes = 0; Expect200 = $false }
)

foreach ($i in 0..7) {
    $Targets += @{ Domain = "sc$i.rbxcdn.com"; Alias = "sc${i}aws.rbxcdn.com"; Path = "/test-50kb.png"; MinBytes = 50000; Expect200 = $true }
}
foreach ($i in 0..7) {
    $Targets += @{ Domain = "c$i.rbxcdn.com"; Alias = "c${i}aws.rbxcdn.com"; Path = "/"; MinBytes = 0; Expect200 = $false }
}
foreach ($i in 0..7) {
    $Targets += @{ Domain = "t$i.rbxcdn.com"; Alias = "t${i}aws.rbxcdn.com"; Path = "/"; MinBytes = 0; Expect200 = $false }
}

Write-Host "[INFO] Resolving and benchmarking AWS CloudFront endpoints for $($Targets.Count) Roblox CDN domains..." -ForegroundColor Cyan

function Get-IpPriority {
    param([string]$Ip)
    if ($Ip -match '^(52\.85\.|108\.156\.|18\.165\.|13\.33\.|3\.164\.|3\.174\.113\.|3\.160\.)') { return 1 }
    if ($Ip -match '^(13\.249\.|65\.9\.|3\.174\.2\.)') { return 3 }
    return 2
}

$dnsPool = [runspacefactory]::CreateRunspacePool(1, 8)
$dnsPool.Open()
$dnsWorker = {
    param($t)
    $ips = @()
    foreach ($srv in @("", "1.1.1.1", "8.8.8.8", "9.9.9.9", "77.88.8.8")) {
        try {
            $res = if ($srv) {
                Resolve-DnsName -Name $t.Alias -Type A -Server $srv -DnsOnly -ErrorAction Stop
            } else {
                Resolve-DnsName -Name $t.Alias -Type A -DnsOnly -ErrorAction Stop
            }
            $ips += ($res | Where-Object { $_.QueryType -eq 'A' } | Select-Object -ExpandProperty IPAddress)
        } catch {}
    }
    return [PSCustomObject]@{
        Domain = $t.Domain
        Ips = @($ips | Sort-Object -Unique)
    }
}

$dnsJobs = foreach ($t in $Targets) {
    $ps = [powershell]::Create().AddScript($dnsWorker)
    [void]$ps.AddArgument($t)
    $ps.RunspacePool = $dnsPool
    [PSCustomObject]@{ Domain = $t.Domain; Ps = $ps; Handle = $ps.BeginInvoke() }
}

$domainIpsMap = @{}
$allResolvedIps = New-Object System.Collections.Generic.HashSet[string]
foreach ($j in $dnsJobs) {
    $res = $j.Ps.EndInvoke($j.Handle)
    $j.Ps.Dispose()
    $list = @()
    if ($res -and $res.Ips) {
        $list = @($res.Ips)
        foreach ($ip in $list) { [void]$allResolvedIps.Add($ip) }
    }
    $domainIpsMap[$j.Domain] = $list
}
$dnsPool.Close()
$dnsPool.Dispose()

$sharedTier1 = @($allResolvedIps | Where-Object { (Get-IpPriority $_) -eq 1 } | Sort-Object)
$sharedTier2 = @($allResolvedIps | Where-Object { (Get-IpPriority $_) -eq 2 } | Sort-Object)

$pool = [runspacefactory]::CreateRunspacePool(1, 8)
$pool.Open()

$worker = {
    param($t, $ownIps, $poolTier1, $poolTier2, $idx)

    function Get-IpPriority {
        param([string]$Ip)
        if ($Ip -match '^(52\.85\.|108\.156\.|18\.165\.|13\.33\.|3\.164\.|3\.174\.113\.|3\.160\.)') { return 1 }
        if ($Ip -match '^(13\.249\.|65\.9\.|3\.174\.2\.)') { return 3 }
        return 2
    }

    $candidatesList = New-Object System.Collections.Generic.List[string]
    $seen = New-Object System.Collections.Generic.HashSet[string]

    foreach ($ip in @($ownIps | Sort-Object { Get-IpPriority $_ }, { $_ })) {
        if ($ip -and $seen.Add($ip)) { [void]$candidatesList.Add($ip) }
    }

    # Supplement with shared healthy CloudFront Anycast IPs (rotated per domain so load spreads across PoPs).
    foreach ($shared in @($poolTier1, $poolTier2)) {
        $sharedArr = @($shared | Where-Object { $_ })
        if ($sharedArr.Count -gt 0) {
            $take = [Math]::Min(6, $sharedArr.Count)
            for ($k = 0; $k -lt $take; $k++) {
                $pick = $sharedArr[($idx + $k * 3) % $sharedArr.Count]
                if ($pick -and $seen.Add($pick)) { [void]$candidatesList.Add($pick) }
            }
        }
    }

    $ips = @($candidatesList | Sort-Object { Get-IpPriority $_ })
    if (-not $ips -or $ips.Count -eq 0) {
        return [PSCustomObject]@{ Domain = $t.Domain; Alias = $t.Alias; Ip = $null; Ms = -1; Ok = $false; Note = "DNS empty" }
    }

    $bestIp = $null
    $bestPrio = 99
    $bestMs = [double]::MaxValue
    $bestMaxMs = [double]::MaxValue
    $url = "https://$($t.Domain)$($t.Path)"

    # Probe candidates across tiers (preferring low-jitter Tier 1 CloudFront prefixes) and pick fastest consistently healthy node.
    $candidates = $ips | Select-Object -First 8
    foreach ($ip in $candidates) {
        $prio = Get-IpPriority $ip
        if ($prio -ge 2 -and $bestPrio -eq 1) {
            break
        }
        if ($prio -ge 3 -and $bestPrio -le 2) {
            continue
        }

        $okRuns = 0
        $sumMs = 0.0
        $maxMs = 0.0
        $runs = 3

        for ($r = 1; $r -le $runs; $r++) {
            $out = & curl.exe -4 -sS -o NUL -m 3 --resolve "$($t.Domain):443:$ip" -w "%{http_code} %{size_download} %{time_total}" $url 2>&1
            if ($LASTEXITCODE -eq 0 -and ($out -match '^(\d{3})\s+(\d+)\s+([\d.,]+)$')) {
                $code = [int]$matches[1]
                $bytes = [int64]$matches[2]
                $sec = [double]($matches[3] -replace ',', '.')
                $ms = $sec * 1000.0
                $codeOk = if ($t.Expect200) { $code -eq 200 } else { $code -ge 200 -and $code -lt 500 }
                if ($codeOk -and $bytes -ge $t.MinBytes) {
                    $okRuns++
                    $sumMs += $ms
                    if ($ms -gt $maxMs) { $maxMs = $ms }
                }
            }
        }

        if ($okRuns -eq $runs) {
            $avgMs = [math]::Round($sumMs / $runs, 0)
            $maxRounded = [math]::Round($maxMs, 0)
            if ($prio -lt $bestPrio -or ($prio -eq $bestPrio -and ($avgMs -lt $bestMs -or ($avgMs -eq $bestMs -and $maxRounded -lt $bestMaxMs)))) {
                $bestPrio = $prio
                $bestMs = $avgMs
                $bestMaxMs = $maxRounded
                $bestIp = $ip
            }
        }
    }

    if ($bestIp) {
        return [PSCustomObject]@{ Domain = $t.Domain; Alias = $t.Alias; Ip = $bestIp; Ms = $bestMs; Ok = $true; Note = "OK" }
    }
    return [PSCustomObject]@{ Domain = $t.Domain; Alias = $t.Alias; Ip = $null; Ms = -1; Ok = $false; Note = "Probe failed" }
}

$jobs = for ($i = 0; $i -lt $Targets.Count; $i++) {
    $t = $Targets[$i]
    $ps = [powershell]::Create().AddScript($worker)
    [void]$ps.AddArgument($t)
    [void]$ps.AddArgument($domainIpsMap[$t.Domain])
    [void]$ps.AddArgument($sharedTier1)
    [void]$ps.AddArgument($sharedTier2)
    [void]$ps.AddArgument($i)
    $ps.RunspacePool = $pool
    [PSCustomObject]@{ Ps = $ps; Handle = $ps.BeginInvoke() }
}

$results = foreach ($j in $jobs) {
    $j.Ps.EndInvoke($j.Handle)
    $j.Ps.Dispose()
}
$pool.Close()
$pool.Dispose()

$okResults = @($results | Where-Object { $_.Ok })
$failResults = @($results | Where-Object { -not $_.Ok })

foreach ($r in $okResults) {
    Write-Host ("  [OK]   {0,-30} -> {1,-16} ({2} ms)" -f $r.Domain, $r.Ip, $r.Ms) -ForegroundColor Green
}
foreach ($r in $failResults) {
    Write-Host ("  [WARN] {0,-30} -> {1}" -f $r.Domain, $r.Note) -ForegroundColor Yellow
}

if ($okResults.Count -eq 0) {
    $winwsRunning = Get-Process -Name "winws" -ErrorAction SilentlyContinue
    if (-not $winwsRunning) {
        Write-Host "[HINT] winws.exe is not running. Start 'general (ALT).bat' first if your ISP blocks CloudFront, then re-run fix-roblox-cdn.bat." -ForegroundColor Yellow
    }
    throw "No healthy CloudFront endpoints resolved. Hosts file was not modified."
}

$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$blockLines = @(
    $MarkerStart,
    "# Updated: $timestamp (AWS CloudFront CDN routing for Roblox)"
)
foreach ($r in $okResults) {
    $blockLines += ("{0,-16} {1}" -f $r.Ip, $r.Domain)
}
$blockLines += $MarkerEnd
$blockText = $blockLines -join "`r`n"

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun] Generated hosts block ($($okResults.Count)/$($Targets.Count) domains):" -ForegroundColor Cyan
    Write-Host $blockText
    exit 0
}

$raw = [System.IO.File]::ReadAllText($HostsPath)
$cleaned = Remove-ManagedBlock -Text $raw
$finalContent = if ([string]::IsNullOrWhiteSpace($cleaned)) { $blockText } else { $cleaned + "`r`n`r`n" + $blockText }

Write-HostsSafe -NewContent $finalContent

Write-Host ""
Write-Host "[DONE] Updated $HostsPath with $($okResults.Count)/$($Targets.Count) Roblox CDN entries and flushed DNS cache." -ForegroundColor Green
Write-Host "       Backup saved at: $BackupPath" -ForegroundColor DarkGray
Write-Host "       Please restart Roblox (and keep general (ALT).bat running)." -ForegroundColor Cyan
