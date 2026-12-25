[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$ErrorActionPreference = 'Stop'
$issues = @()
$interfaces = @()
$dns = $v4 = $v6 = $null
$firewall = $defender = ''
try {
    $ips = @(Get-NetIPAddress)
    $interfaces = @(Get-NetAdapter | ForEach-Object {
        $adapter = $_
        $addresses = @($ips | Where-Object InterfaceIndex -eq $adapter.ifIndex | ForEach-Object {
            @{local=$_.IPAddress; prefixlen=$_.PrefixLength}
        })
        @{ifname=$adapter.Name; operstate=[string]$adapter.Status; addr_info=$addresses}
    })
} catch { $issues += 'Network adapters unavailable' }
try {
    $dns = @(Get-DnsClientServerAddress | ForEach-Object { $_.ServerAddresses } | Sort-Object -Unique)
} catch { $issues += 'DNS unavailable' }
try {
    $routes = @(Get-NetRoute)
    $v4 = @($routes | Where-Object DestinationPrefix -eq '0.0.0.0/0' | ForEach-Object { @{dev=$_.InterfaceAlias; gateway=$_.NextHop} })
    $v6 = @($routes | Where-Object DestinationPrefix -eq '::/0' | ForEach-Object { @{dev=$_.InterfaceAlias; gateway=$_.NextHop} })
} catch { $issues += 'Routes unavailable' }
try {
    $firewall = (Get-NetFirewallProfile -PolicyStore ActiveStore | ForEach-Object { "$($_.Name) = $($_.Enabled)" }) -join ', '
} catch { $issues += 'Firewall status unavailable' }
try {
    $defender = 'Real-time protection = ' + (Get-MpComputerStatus).RealTimeProtectionEnabled
} catch { $issues += 'Defender status unavailable' }
@{
    network=@{interfaces=$interfaces; routes4=$v4; routes6=$v6; dns=$dns; networkManager='Windows IP Helper'; errors=$issues}
    security=@{firewallLabel='Firewall'; firewallText=$firewall; platformLabel='Defender'; platformText=$defender}
} | ConvertTo-Json -Compress -Depth 7
