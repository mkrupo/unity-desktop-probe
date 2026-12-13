[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $GameExe,

    [switch] $Launch,
    [switch] $Play,
    [switch] $KeepOpen,
    [switch] $DisableLegacyVr,
    [string] $ConfigurationTitle,
    [string] $PlayButtonText = 'Play!',
    [int] $Width = 1280,
    [int] $Height = 720,
    [int] $StartupTimeoutSeconds = 25
)

$ErrorActionPreference = 'Stop'
$game = Get-Item -LiteralPath $GameExe
if ($game.PSIsContainer -or $game.Extension -ne '.exe') {
    throw "Expected a Windows executable. Received $GameExe"
}
if ($Width -lt 1 -or $Height -lt 1 -or $StartupTimeoutSeconds -lt 1) {
    throw 'Window dimensions and startup timeout must be positive.'
}
if (-not $ConfigurationTitle) {
    $ConfigurationTitle = "$($game.BaseName) Configuration"
}

$playerOptions = "-screen-fullscreen 0 -screen-width $Width -screen-height $Height"
if ($DisableLegacyVr) {
    $playerOptions += ' -vrmode none'
}
Write-Host "Player  $($game.FullName)"
Write-Host "Options $playerOptions"
if (-not $Launch) {
    Write-Host 'Preflight complete. Use -Launch to start the player.'
    return
}

if (Get-Process -Name $game.BaseName -ErrorAction SilentlyContinue | Where-Object Path -eq $game.FullName) {
    throw 'This executable is already running. Close that session before collecting a new probe.'
}

$projectRoot = Split-Path -Parent $PSScriptRoot
$runName = '{0:yyyyMMdd-HHmmss}-{1}' -f (Get-Date), [guid]::NewGuid().ToString('N').Substring(0, 8)
$runDirectory = Join-Path $projectRoot "artifacts\$runName"
New-Item -ItemType Directory -Path $runDirectory -Force | Out-Null
$playerLog = Join-Path $runDirectory 'player.log'
$player = Start-Process -FilePath $game.FullName -WorkingDirectory $game.DirectoryName `
    -ArgumentList "$playerOptions -logFile `"$playerLog`"" -PassThru

try {
    $deadline = (Get-Date).AddSeconds($StartupTimeoutSeconds)
    $launcherClicked = $false
    $windowTitle = ''
    do {
        $player.Refresh()
        $engineStarted = (Test-Path -LiteralPath $playerLog) -and
            (Select-String -LiteralPath $playerLog -Pattern 'Initialize engine version' -SimpleMatch -Quiet)
        if ($player.HasExited) {
            break
        }
        $window = $player.MainWindowHandle
        $windowTitle = $player.MainWindowTitle
        if ($window -ne [IntPtr]::Zero -and $windowTitle) {
            if ($Play -and $windowTitle -eq $ConfigurationTitle) {
                if (-not $launcherClicked) {
                    if (-not ('UnityDesktopProbe.Launcher' -as [type])) {
                        Add-Type -Path (Join-Path $PSScriptRoot 'UnityLauncher.cs')
                    }
                    if (-not [UnityDesktopProbe.Launcher]::ClickButton($window, $PlayButtonText)) {
                        throw "Could not activate '$PlayButtonText' in '$ConfigurationTitle'."
                    }
                    $launcherClicked = $true
                }
            }
            elseif ($engineStarted) {
                break
            }
        }
        Start-Sleep -Milliseconds 250
    } while ((Get-Date) -lt $deadline)

    [pscustomobject]@{
        ProcessId = $player.Id
        UnityInitialized = $engineStarted
        WindowTitle = $windowTitle
        PlayerLog = $playerLog
    }

    if (-not $engineStarted -or $player.HasExited -or -not $windowTitle -or
        ($Play -and $windowTitle -eq $ConfigurationTitle)) {
        throw "The probe did not observe a running Unity player with the expected window. Check $runDirectory"
    }
}
finally {
    if (-not $KeepOpen -and -not $player.HasExited) {
        if (-not $player.CloseMainWindow() -or -not $player.WaitForExit(5000)) {
            Write-Warning "Close the probe player manually. Process ID $($player.Id)"
        }
    }
}
