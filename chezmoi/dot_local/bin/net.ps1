# Switch a configured network profile on Windows. Requires a saved Windows WLAN profile
# when SSID_PRIVATE or SSID_PUBLIC is set (netsh wlan connect cannot take a password).
param(
  [Parameter(Mandatory = $true, Position = 0)][string]$ProfileName,
  [Parameter(Position = 1)][ValidateSet('private', 'public')][string]$Mode = 'private'
)

$ErrorActionPreference = 'Stop'

function Section([string]$Message) { Write-Host "=============== $Message ===============" }
function Invoke-Native([string]$Description, [scriptblock]$Command) {
  & $Command | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "$Description failed (exit $LASTEXITCODE)." }
}
function ConvertTo-Mask([int]$Prefix) {
  if ($Prefix -lt 0 -or $Prefix -gt 32) { throw "Invalid route prefix: $Prefix" }
  $mask = [uint32]([math]::Pow(2, 32) - [math]::Pow(2, 32 - $Prefix))
  $bytes = [BitConverter]::GetBytes($mask)
  [Array]::Reverse($bytes)
  ($bytes | ForEach-Object { $_ }) -join '.'
}
function Invoke-Routes([string]$Action) {
  foreach ($line in (Get-Content -LiteralPath (Join-Path $ProfileDir 'routes.conf'))) {
    if ($line -notmatch '^\s*(\d+(?:\.\d+){3}/\d{1,2})(?:\s|$)') { continue }
    $cidr = $matches[1]
    $net, $prefix = $cidr -split '/'
    $mask = ConvertTo-Mask ([int]$prefix)
    if ($Action -eq 'add') {
      if (-not $Config.GATEWAY) { throw 'A gateway is required to add routes.' }
      Invoke-Native 'Adding a route' { route -p add $net mask $mask $Config.GATEWAY }
    } else {
      # A missing route is normal, especially when already in public mode.
      route delete $net 2>$null | Out-Null
    }
  }
}
function Remove-HostsBlock {
  $inside = $false
  foreach ($line in (Get-Content -LiteralPath $HostsFile)) {
    if ($line -eq $HostsBegin) { $inside = $true; continue }
    if ($line -eq $HostsEnd) { $inside = $false; continue }
    if (-not $inside) { $line }
  }
}
function Switch-Wifi([string]$SSID) {
  Section 'Wi-Fi 전환 요청'
  # Windows stores Wi-Fi credentials in its own WLAN profile; do not pass a key
  # to `netsh wlan connect` (it has no key= argument).
  Invoke-Native 'Requesting Wi-Fi connection (save the WLAN profile in Windows first)' {
    netsh wlan connect "name=$SSID" "ssid=$SSID"
  }
  for ($i = 1; $i -le 10; $i++) {
    $interfaces = netsh wlan show interfaces
    if ($LASTEXITCODE -ne 0) { throw 'Unable to inspect the current Wi-Fi connection.' }
    foreach ($line in $interfaces) {
      if ($line -match '^\s*SSID\s*:\s*(.*?)\s*$' -and $matches[1] -eq $SSID) {
        Write-Host 'Wi-Fi 연결 확인'
        return
      }
    }
    if ($i -lt 10) { Start-Sleep -Seconds 2 }
  }
  throw 'The requested Wi-Fi did not connect. Check the saved Windows WLAN profile and try again.'
}
function Setup-Private {
  if ($Config.SSID_PRIVATE) { Switch-Wifi $Config.SSID_PRIVATE }
  if ($Config.IP_ADDR) {
    Section '고정 IP 및 DNS 설정'
    Invoke-Native 'Setting the static IP address' {
      netsh interface ipv4 set address "name=$($Config.WIFI_IF)" static $Config.IP_ADDR $Config.SUBNET $Config.GATEWAY
    }
    Invoke-Native 'Setting the primary DNS server' {
      netsh interface ipv4 set dns "name=$($Config.WIFI_IF)" static $Config.DNS1
    }
    if ($Config.DNS2) {
      Invoke-Native 'Setting the secondary DNS server' {
        netsh interface ipv4 add dns "name=$($Config.WIFI_IF)" $Config.DNS2 index=2
      }
    }
  }
  Section '라우팅 설정'
  Invoke-Routes 'delete'
  Start-Sleep -Seconds 1
  Invoke-Routes 'add'
  $hostsConf = Join-Path $ProfileDir 'hosts.conf'
  if (Test-Path -LiteralPath $hostsConf -PathType Leaf) {
    Section 'hosts 갱신'
    $remaining = @(Remove-HostsBlock)
    $entries = @(Get-Content -LiteralPath $hostsConf | Where-Object { $_ -notmatch '^\s*(#|$)' })
    $remaining + @($HostsBegin) + $entries + @($HostsEnd) | Set-Content -LiteralPath $HostsFile
  }
  Section "$ProfileName private 설정 적용 완료 (연결은 확인되지 않음)"
}
function Setup-Public {
  if ($Config.SSID_PUBLIC) { Switch-Wifi $Config.SSID_PUBLIC }
  if ($Config.WIFI_IF) {
    Section 'DHCP로 전환'
    Invoke-Native 'Enabling DHCP' { netsh interface ipv4 set address "name=$($Config.WIFI_IF)" dhcp }
    if ($Config.PUBLIC_DNS) {
      Section '프로필 DNS 설정'
      Invoke-Native 'Setting public DNS' {
        netsh interface ipv4 set dns "name=$($Config.WIFI_IF)" static $Config.PUBLIC_DNS
      }
    } else {
      Section 'DNS 자동으로 전환'
      Invoke-Native 'Enabling automatic DNS' { netsh interface ipv4 set dns "name=$($Config.WIFI_IF)" dhcp }
    }
  }
  Section '라우팅 삭제'
  Invoke-Routes 'delete'
  if ((Get-Content -LiteralPath $HostsFile) -contains $HostsBegin) {
    Section 'hosts 블록 제거'
    Remove-HostsBlock | Set-Content -LiteralPath $HostsFile
  }
  Section "$ProfileName public 설정 적용 완료 (인터넷 연결은 확인되지 않음)"
}

try {
  if ($ProfileName -notmatch '^[a-zA-Z0-9_][a-zA-Z0-9_-]*$') {
    throw 'Invalid profile name: use letters, digits, _ or -.'
  }
  $configHome = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
  $ProfileDir = Join-Path (Join-Path $configHome 'network\profiles') $ProfileName
  if (-not (Test-Path -LiteralPath (Join-Path $ProfileDir 'config.env') -PathType Leaf) -or
      -not (Test-Path -LiteralPath (Join-Path $ProfileDir 'routes.conf') -PathType Leaf)) {
    throw "Incomplete network profile at $ProfileDir (config.env and routes.conf required)."
  }
  $Config = @{}
  foreach ($line in (Get-Content -LiteralPath (Join-Path $ProfileDir 'config.env'))) {
    # Shell-style quoted assignments and trailing comments; never evaluate config as PowerShell.
    if ($line -match '^\s*([A-Z][A-Z0-9_]*)\s*=\s*(?:"([^"]*)"|''([^'']*)''|([^#]*?))\s*(?:#.*)?$') {
      $value = if ($null -ne $matches[2]) { $matches[2] } elseif ($null -ne $matches[3]) {
        $matches[3]
      } else { $matches[4].Trim() }
      $Config[$matches[1]] = $value
    }
  }
  if ($Config.IP_ADDR -and (-not $Config.WIFI_IF -or -not $Config.SUBNET -or
      -not $Config.GATEWAY -or -not $Config.DNS1)) {
    throw "Incomplete static IP configuration in $ProfileDir/config.env."
  }
  $Label = $ProfileName.ToUpperInvariant()
  $HostsFile = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
  $HostsBegin = "# >>> $Label-NETWORK >>>"
  $HostsEnd = "# <<< $Label-NETWORK <<<"

  $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
  if (-not $isAdmin) {
    Write-Host '관리자 권한이 필요합니다. UAC 창에서 승인을 요청합니다.'
    $shell = if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh.exe' } else { 'powershell.exe' }
    $process = Start-Process $shell -Verb RunAs -Wait -PassThru -ArgumentList @(
      '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", $ProfileName, $Mode
    )
    exit $process.ExitCode
  }
  if ($Mode -eq 'private') { Setup-Private } else { Setup-Public }
} catch {
  [Console]::Error.WriteLine("네트워크 전환 실패: $($_.Exception.Message)")
  exit 1
}
