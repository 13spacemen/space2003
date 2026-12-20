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

param(
    [Parameter(Mandatory)] [string] $OpenDream,
    [int] $Port = 1212,
    [int] $RestartDelay = 5
)

$ErrorActionPreference = "Stop"
$game = Split-Path $PSScriptRoot -Parent
$compiler = Join-Path $OpenDream "bin\DMCompiler\DMCompiler.exe"
$server = Join-Path $OpenDream "bin\Content.Server\OpenDreamServer.exe"
$json = Join-Path $game "cellautomata.json"

foreach ($exe in $compiler, $server) {
    if (-not (Test-Path $exe)) { throw "$exe is missing. Build OpenDream first with: dotnet build -c Release" }
}

while ($true) {
    Push-Location $game
    try {
        & $compiler cellautomata.dme | Select-String -NotMatch "src = view\(\) is unimplemented"
        if ($LASTEXITCODE -ne 0) { throw "The game didn't compile" }
    } finally {
        Pop-Location
    }

    Write-Host "Starting the server on port $Port"
    Push-Location (Split-Path $server -Parent)
    try {
        & $server --cvar "opendream.json_path=$json" --cvar "net.port=$Port"
    } finally {
        Pop-Location
    }

    Write-Host "The server stopped (exit code $LASTEXITCODE). Starting it again in $RestartDelay seconds; press Ctrl+C to stop."
    Start-Sleep -Seconds $RestartDelay
}
