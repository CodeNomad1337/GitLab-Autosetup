###
### teadown.ps1
###
### This script shuts down the container
### and unsets portforwarding from the podman
### network to the host network.
### All firewall rules are removed.
###

# === CONFIGURATION ===

# Map services to ports
#   service = (container port, host port)
$portMappings = @{
    http = (80,80)
    https = (443,443)
    ssh = (22,22)
}
$listenAddress = "0.0.0.0"

# === CONTAINER ===

podman compose down

# === PORTS ===

$connectAddress = wsl hostname -I `
    | ForEach-Object { $_.Trim().split(" ") } `
    | Select-Object -First 1
if (-not $connectAddress) {
    Write-Error "WSL2 IP not found."
    exit 1
}
Write-Host "WSL2 IP: ${connectAddress}"

foreach ($portMapping in $portMappings.GetEnumerator()) {
    $containerPort = $($portMapping.Value[0])
    $hostPort = $($portMapping.Value[1])
    $service = $($portMapping.Name)

    # Portforwarding
    netsh interface portproxy delete v4tov4 `
        listenport=$listenPort `
        listenaddress=$listenAddress
    Write-Host "  ${service} # ${connectAddress}:${containerPort} -/> ${listenAddress}:${hostPort}"

    # Firewall
    Get-NetFirewallRule -DisplayName "Podman Port ${hostPort}" | Remove-NetFirewallRule
    Write-Host "  -> Firewall rule removed"
}

Write-Host "`r`nTeardown done."
