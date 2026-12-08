
$ErrorActionPreference = "Stop"

# Leer configuracion
$config = Get-Content "$PSScriptRoot\..\config\mikrotik.json" -Raw | ConvertFrom-Json

$router = "192.168.20.1"
$user = "tp-devops"
$key = "C:\actions-runner\tp-devops_ed25519"

$sshOptions = @(
    "-o", "BatchMode=yes",
    "-o", "ConnectTimeout=10",
    "-o", "StrictHostKeyChecking=accept-new",
    "-o", "UserKnownHostsFile=C:\actions-runner\known_hosts",
    "-i", $key
)

$errores = 0

foreach ($item in $config.interfaces) {

    Write-Host "`nVerificando $($item.name)..." -ForegroundColor Cyan

    $interfaz = ssh @sshOptions "$user@$router" "/interface print terse where name=$($item.name)"

    if ($LASTEXITCODE -ne 0 -or $interfaz -notmatch "name=$($item.name)") {
        Write-Host "ERROR: No se pudo consultar la interfaz" -ForegroundColor Red
        $errores++
        continue
    }

    $direccion = ssh @sshOptions "$user@$router" "/ip address print terse where interface=$($item.name)"

    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: No se pudo consultar la IP" -ForegroundColor Red
        $errores++
        continue
    }

    if ($interfaz -match "type=$($item.type)" -and
        $interfaz -match "mtu=$($item.mtu)" -and
        $interfaz -match "comment=$($item.role)" -and
        $direccion -match "address=$($item.address)" -and
        $direccion -match "network=$($item.network)") {

        Write-Host "OK: $($item.name) coincide con el JSON" -ForegroundColor Green

    } else {
        Write-Host "ERROR: Diferencias en $($item.name)" -ForegroundColor Red
        Write-Host $interfaz
        Write-Host $direccion
        $errores++
    }
}

if ($errores -gt 0) {
    Write-Host "`nVERIFICACION FALLIDA: $errores error(es)" -ForegroundColor Red
    exit 1
}

Write-Host "`nVERIFICACION EXITOSA: Todas las interfaces coinciden" -ForegroundColor Green
exit 0
