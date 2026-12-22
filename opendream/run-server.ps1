# Runs space2003 on OpenDream, and starts it again whenever it stops.
#
# On OpenDream, world.Reboot() (the end of a round) stops the server instead of restarting the world.
# This script starts it again, and players who joined through the SS14 launcher rejoin by themselves.
# Press Ctrl+C to stop it for good.
#
#   .\opendream\run-server.ps1 -OpenDream C:\path\to\OpenDream
#
# -OpenDream is a built OpenDream checkout (dotnet build -c Release). The game is compiled again before
# each start, so changes to the code are picked up at the next round.
#
# -Public lists the server on the SS14 hub, which shows its IP address to everyone. The router has to
# forward the port (8888 unless -Port says otherwise) to this PC, for both TCP and UDP.
# The name, tags and links shown in the launcher are in server_config.toml.
#
# An icon next to the clock shows that the server runs (tray-icon.ps1), unless -NoTrayIcon is given. Double-clicking
# it opens the file given as -ServerWindow, if any.

param(
    [Parameter(Mandatory)] [string] $OpenDream,
    [int] $Port = 8888,
    [switch] $Public,
    [int] $RestartDelay = 5,
    [switch] $NoTrayIcon,
    [string] $ServerWindow
)

$ErrorActionPreference = "Stop"
$game = Split-Path $PSScriptRoot -Parent
$compiler = Join-Path $OpenDream "bin\DMCompiler\DMCompiler.exe"
$server = Join-Path $OpenDream "bin\Content.Server\OpenDreamServer.exe"
$json = Join-Path $game "cellautomata.json"
$config = Join-Path $PSScriptRoot "server_config.toml"
$advertise = if ($Public) { "true" } else { "false" }

foreach ($exe in $compiler, $server) {
    if (-not (Test-Path $exe)) { throw "$exe is missing. Build OpenDream first with: dotnet build -c Release" }
}

# The hub needs this PC's public address. The server looks it up too, but only once when it starts, and isn't
# listed at all if that fails. This tries a few times, and otherwise uses the address of the previous round.
function Get-PublicAddress([string] $previous) {
    [Net.ServicePointManager]::SecurityProtocol = "Tls12"
    foreach ($attempt in 1..8) {
        try {
            $ip = (Invoke-RestMethod "https://api.ipify.org?format=json" -TimeoutSec 5).ip
            if ($ip) { return "ss14://${ip}:$Port/" }
        } catch {
            Write-Host "Couldn't look up the public address (attempt $attempt): $($_.Exception.Message)"
        }
    }

    $previous
}

# Started through cmd, which ends at once, so that it isn't stopped together with this: it has to remove its icon
if (-not $NoTrayIcon) {
    $tray = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File ""$(Join-Path $PSScriptRoot "tray-icon.ps1")"" -RunnerId $PID -Port $Port"
    if ($ServerWindow) { $tray += " -ServerWindow ""$ServerWindow""" }
    try {
        Start-Process cmd.exe -ArgumentList "/d /s /c ""start """" /b $tray""" -WindowStyle Hidden
    } catch {
        Write-Host "Couldn't show the tray icon: $($_.Exception.Message)"
    }
}

$address = ""
while ($true) {
    Push-Location $game
    try {
        & $compiler cellautomata.dme
        if ($LASTEXITCODE -ne 0) { throw "The game didn't compile" }
    } finally {
        Pop-Location
    }

    $hub = @("--cvar", "hub.advertise=$advertise")
    if ($Public) {
        $address = Get-PublicAddress $address
        if ($address) { $hub += "--cvar", "hub.server_url=$address" }
        else { Write-Host "Without its public address, the server may not be listed on the hub" }
    }

    Write-Host "Starting the server on port $Port $address"
    Push-Location (Split-Path $server -Parent)
    try {
        & $server --config-file $config --cvar "opendream.json_path=$json" --cvar "net.port=$Port" @hub
    } finally {
        Pop-Location
    }

    Write-Host "The server stopped (exit code $LASTEXITCODE). Starting it again in $RestartDelay seconds; press Ctrl+C to stop."
    Start-Sleep -Seconds $RestartDelay
}
