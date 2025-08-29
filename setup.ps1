###
### setup.ps1
###
### This script starts the compose file
### and sets portforwarding from the podman
### network to the host network.
### All configured ports are allowed to pass the firewall.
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

podman compose up -d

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
    netsh interface portproxy add v4tov4 `
        listenport=$hostPort `
        listenaddress=$listenAddress `
        connectport=$containerPort `
        connectaddress=$connectAddress
    Write-Host "  ${service} # ${connectAddress}:${containerPort} -> ${listenAddress}:${hostPort}"

    # Firewall
    New-NetFirewallRule -DisplayName "Podman Port ${hostPort}" `
        -Direction Inbound `
        -Action Allow `
        -Protocol TCP `
        -LocalPort $hostPort `
        -EdgeTraversalPolicy Allow
    Write-Host "  -> Firewall rule added"
}

Write-Host "`n`rSetup done."
