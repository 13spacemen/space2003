# Runs space2003 on OpenDream, and starts it again whenever it stops.
#
# world.Reboot() (the end of a round) starts the world over in the running server, with everyone still connected.
# When that can't be done, as after an icon changed, the server stops. This script starts it again, and players
# who joined through the SS14 launcher rejoin by themselves. Press Ctrl+C to stop it for good.
#
#   .\opendream\run-server.ps1 -OpenDream C:\path\to\OpenDream
#
# -OpenDream is a built OpenDream checkout (dotnet build -c Release). The game is compiled before each start, and
# again whenever its code changes, so changes are picked up at the next round. If one doesn't compile, the rounds
# go on without it and the errors are in the temporary folder's space2003-compile.log.
#
# -Public lists the server on the SS14 hub, which shows its IP address to everyone. The router has to
# forward the port (8888 unless -Port says otherwise) to this PC, for both TCP and UDP. If the address changes
# while the server runs, start it again.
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

# Compiles the game while the server runs, once nothing has been saved for a while. The server loads the result
# at the end of the round. This is a job, as the server has this window's output.
$compileLog = Join-Path $env:TEMP "space2003-compile.log"
$compileOnChange = {
    param([string] $game, [string] $compiler, [string] $log, [DateTime] $compiled)

    Set-Location $game
    while ($true) {
        Start-Sleep -Seconds 5
        $changed = Get-ChildItem *.dm, *.dme, *.dmm, *.dmf, *.html, icons\*.dmi | Sort-Object LastWriteTimeUtc | Select-Object -Last 1
        if ($changed.LastWriteTimeUtc -le $compiled -or $changed.LastWriteTimeUtc -gt [DateTime]::UtcNow.AddSeconds(-10)) { continue }

        $compiled = [DateTime]::UtcNow
        & $compiler cellautomata.dme *> $log
    }
}

$address = ""
$started = $false
while ($true) {
    $compiled = [DateTime]::UtcNow
    Push-Location $game
    try {
        & $compiler cellautomata.dme
        if ($LASTEXITCODE -ne 0) {
            if (-not $started) { throw "The game didn't compile" }
            Write-Host "The game didn't compile, so the server goes on with the last version that did"
        }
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
    $started = $true
    $job = Start-Job $compileOnChange -ArgumentList $game, $compiler, $compileLog, $compiled
    Push-Location (Split-Path $server -Parent)
    try {
        & $server --config-file $config --cvar "opendream.json_path=$json" --cvar "net.port=$Port" @hub
    } finally {
        Pop-Location
        Remove-Job $job -Force
    }

    Write-Host "The server stopped (exit code $LASTEXITCODE). Starting it again in $RestartDelay seconds; press Ctrl+C to stop."
    Start-Sleep -Seconds $RestartDelay
}
