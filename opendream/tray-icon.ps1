# Shows an icon next to the clock for as long as the server runs, as Dream Daemon does. run-server.ps1 starts this.
#
# The icon is gray while the server starts, such as between rounds, and in color once players can join.
# Right-click it to stop the server. Windows may put it behind the ^ button; drag it out to always see it.

param(
    [Parameter(Mandatory)] [int] $RunnerId, # The process of run-server.ps1
    [int] $Port = 8888,
    [string] $ServerWindow # What to open when the icon is double-clicked, if anything
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.Net.Http

$runner = Get-Process -Id $RunnerId
[void]$runner.Handle # Keeps its ID from being given to another process

# One icon for each port. The previous one takes a moment to go away.
$mutex = New-Object System.Threading.Mutex($false, "space2003-tray-$Port")
try {
    if (-not $mutex.WaitOne(10000)) { exit }
} catch [System.Threading.AbandonedMutexException] {
}

$size = [System.Windows.Forms.SystemInformation]::SmallIconSize
$ready = New-Object System.Drawing.Icon((Join-Path $PSScriptRoot "server.ico"), $size)
$gray = [System.Windows.Forms.ToolStripRenderer]::CreateDisabledImage($ready.ToBitmap())
$starting = [System.Drawing.Icon]::FromHandle($gray.GetHicon())

$http = New-Object System.Net.Http.HttpClient
$http.Timeout = [TimeSpan]::FromSeconds(5)
$state = @{ Request = $null; Answer = $null; NextRequest = [DateTime]::MinValue }

function Open-Window {
    if ($ServerWindow -and (Test-Path $ServerWindow)) { Start-Process $ServerWindow -WindowStyle Hidden }
}

function Stop-Server {
    $players = if ($state.Answer) { $state.Answer.players } else { 0 }
    if ($players) {
        $question = "$players player(s) are on the server. Stop it anyway?"
        $answer = [System.Windows.Forms.MessageBox]::Show($question, "Space Station 13 (2003) server", "YesNo", "Warning")
        if ($answer -ne "Yes") { return }
    }

    if (-not $runner.HasExited) { & taskkill.exe /PID $RunnerId /T /F | Out-Null } # And the server it runs
}

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$status = $menu.Items.Add("Starting...")
$status.Enabled = $false
if ($ServerWindow) {
    $open = $menu.Items.Add("Open server window")
    $open.Font = New-Object System.Drawing.Font($open.Font, "Bold")
    $open.Add_Click({ Open-Window })
}
$menu.Items.Add("Stop server").Add_Click({ Stop-Server })

$icon = New-Object System.Windows.Forms.NotifyIcon
$icon.ContextMenuStrip = $menu
$icon.Add_MouseDoubleClick({ if ($_.Button -eq "Left") { Open-Window } })

function Update-Icon {
    if ($runner.HasExited) {
        $timer.Stop()
        $icon.Visible = $false
        [System.Windows.Forms.Application]::ExitThread()
        return
    }

    if ($state.Request -and $state.Request.IsCompleted) {
        $state.Answer = if ($state.Request.Status -eq "RanToCompletion") { $state.Request.Result | ConvertFrom-Json } else { $null }
        $state.Request = $null
        # The server logs every request, so it's only asked often while it starts
        $state.NextRequest = [DateTime]::UtcNow.AddSeconds($(if ($state.Answer) { 15 } else { 2 }))
    }
    if (-not $state.Request -and [DateTime]::UtcNow -ge $state.NextRequest) {
        $state.Request = $http.GetStringAsync("http://127.0.0.1:$Port/status")
    }

    if ($state.Answer) {
        $status.Text = "Running on port $Port, $($state.Answer.players) player(s)"
        $icon.Icon = $ready
    } else {
        $status.Text = "Starting on port $Port..."
        $icon.Icon = $starting
    }
    $icon.Text = "SS13 (2003): $($status.Text)"
}

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({ Update-Icon })

try {
    Update-Icon
    $icon.Visible = $true
    $timer.Start()
    [System.Windows.Forms.Application]::Run()
} finally {
    $icon.Visible = $false
    $icon.Dispose()
    $mutex.ReleaseMutex()
}
