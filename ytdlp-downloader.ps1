# --- HELPER FUNCTIONS ---
function Test-Dependencies {
    $required = @(
        @{ Name = "yt-dlp"; WingetId = "yt-dlp.yt-dlp" },
        @{ Name = "ffmpeg"; WingetId = "Gyan.FFmpeg" }
    )

    $missing = @()
    foreach ($dep in $required) {
        if (-not (Get-Command $dep.Name -ErrorAction SilentlyContinue)) {
            $missing += $dep
        }
    }

    if ($missing.Count -eq 0) {
        return
    }

    $missingNames = ($missing | ForEach-Object { $_.Name }) -join ", "
    Write-Host "[!] Missing required dependencies: $missingNames" -ForegroundColor Red
    Write-Host ""
    Write-Host "You can install them with winget:" -ForegroundColor Yellow
    foreach ($dep in $missing) {
        Write-Host "  winget install -e --id $($dep.WingetId)" -ForegroundColor Gray
    }
    Write-Host ""

    if (Get-Command winget -ErrorAction SilentlyContinue) {
        $install = Read-Host "Do you want to install the missing dependencies automatically with winget? (Y/N)"
        if ($install -eq "Y" -or $install -eq "y") {
            foreach ($dep in $missing) {
                Write-Host "Installing $($dep.Name)..." -ForegroundColor Cyan
                winget install -e --id $dep.WingetId
            }

            # Refresh PATH in the current session so newly installed binaries are found
            $machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
            $userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
            $env:Path = "$machinePath;$userPath"

            $stillMissing = @()
            foreach ($dep in $missing) {
                if (-not (Get-Command $dep.Name -ErrorAction SilentlyContinue)) {
                    $stillMissing += $dep.Name
                }
            }

            if ($stillMissing.Count -eq 0) {
                Write-Host "All dependencies installed successfully!" -ForegroundColor Green
                Start-Sleep -Seconds 1
                return
            }

            Write-Host "[!] Still missing in PATH: $($stillMissing -join ', '). Restart your terminal and try again." -ForegroundColor Red
            exit 1
        }
    }

    Write-Host "[!] Please install the missing dependencies and run this script again." -ForegroundColor Red
    exit 1
}

function Select-Browser {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ConfigPath
    )

    $browsers = @{
        "1" = "firefox"
        "2" = "chrome"
        "3" = "edge"
        "4" = "brave"
        "5" = "opera"
        "6" = "vivaldi"
        "7" = "chromium"
        "8" = "none"
    }

    while ($true) {
        Write-Host ""
        Write-Host "Select your browser for cookies (helps with age-restricted/member videos):" -ForegroundColor Yellow
        Write-Host " [1] firefox"
        Write-Host " [2] chrome"
        Write-Host " [3] edge"
        Write-Host " [4] brave"
        Write-Host " [5] opera"
        Write-Host " [6] vivaldi"
        Write-Host " [7] chromium"
        Write-Host " [8] none (no cookies)"
        Write-Host " [9] Custom browser/profile (e.g., opera:C:\Path\To\Profile)"
        Write-Host ""

        $choice = Read-Host "Enter an option (1-9)"
        $selected = $null

        if ($browsers.ContainsKey($choice)) {
            $selected = $browsers[$choice]
        }
        elseif ($choice -eq "9") {
            $custom = Read-Host "Enter browser/profile specification (e.g., opera:C:\Users\You\AppData\Roaming\Opera Software\Opera GX Stable)"
            if (-not [string]::IsNullOrWhiteSpace($custom)) {
                $selected = $custom.Trim()
            }
            else {
                Write-Host "[!] Custom value cannot be empty." -ForegroundColor Red
                continue
            }
        }
        else {
            Write-Host "[!] Invalid option." -ForegroundColor Red
            continue
        }

        @{ browser = $selected } | ConvertTo-Json | Set-Content -Path $ConfigPath -Encoding UTF8
        Write-Host "Browser saved: $selected" -ForegroundColor Green
        Start-Sleep -Seconds 1
        return $selected
    }
}

function Get-BrowserConfig {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ConfigPath
    )

    if (Test-Path $ConfigPath) {
        try {
            $config = Get-Content -Path $ConfigPath -Raw | ConvertFrom-Json
            if ($null -ne $config -and -not [string]::IsNullOrWhiteSpace($config.browser)) {
                return $config.browser.Trim()
            }
        }
        catch {
            Write-Host "[!] Could not read config.json. Please select your browser again." -ForegroundColor Yellow
        }
    }

    return Select-Browser -ConfigPath $ConfigPath
}

# --- STARTUP CHECKS ---
Test-Dependencies

Write-Host "Checking for yt-dlp updates..." -ForegroundColor Cyan
yt-dlp --update-to nightly
Start-Sleep -Seconds 1

# --- CONFIGURATION & DESTINATION PATHS ---
$configPath = Join-Path $PSScriptRoot "config.json"
$browser = Get-BrowserConfig -ConfigPath $configPath

$audioPath = "$env:USERPROFILE\Music\YT-DLP D"
$videoPath = "$env:USERPROFILE\Videos\YT-DLP- VD"

# --- MAIN LOOP ---
do {
    Clear-Host

    $banner = @"
===================================================================
  __   _______     ____  _     ____
  \ \ / /_   _|   |  _ \| |   |  _ \
   \ V /  | |_____| | | | |   | |_) |
    | |   | |_____| |_| | |___|  __/
    |_|   |_|     |____/|_____|_|
===================================================================
"@

    Write-Host $banner -ForegroundColor Green
    Write-Host " Welcome! Ready to download?" -ForegroundColor White
    Write-Host " Author: @GreatGalu" -ForegroundColor White
    Write-Host " Active browser: $browser" -ForegroundColor Cyan
    Write-Host ""

    Write-Host "Select the download type:" -ForegroundColor Yellow
    Write-Host " [1] Individual song - FLAC"
    Write-Host " [2] Individual song - MP3"
    Write-Host " [3] Individual video - MP4"
    Write-Host " [4] Complete playlist - FLAC (Creates ordered folder)"
    Write-Host " [5] Complete playlist - MP3 (Creates ordered folder)"
    Write-Host " [6] Complete playlist - MP4 (Creates ordered folder)"
    Write-Host " [0] Change browser"
    Write-Host ""

    $option = Read-Host "Enter an option (0-6)"

    $modeArgs = @()
    $saveLocation = ""

    switch ($option) {
        "0" {
            $browser = Select-Browser -ConfigPath $configPath
            continue
        }
        "1" {
            $saveLocation = $audioPath
            $modeArgs = @("--no-playlist", "-o", "$audioPath\%(title)s.%(ext)s", "-x", "--audio-format", "flac")
        }
        "2" {
            $saveLocation = $audioPath
            $modeArgs = @("--no-playlist", "-o", "$audioPath\%(title)s.%(ext)s", "-x", "--audio-format", "mp3", "--audio-quality", "0")
        }
        "3" {
            $saveLocation = $videoPath
            $modeArgs = @("--no-playlist", "-o", "$videoPath\%(title)s.%(ext)s", "-f", "bv*+ba/b", "--merge-output-format", "mp4")
        }
        "4" {
            $saveLocation = $audioPath
            $modeArgs = @("-o", "$audioPath\%(playlist)s/%(playlist_index)s - %(title)s.%(ext)s", "-x", "--audio-format", "flac")
        }
        "5" {
            $saveLocation = $audioPath
            $modeArgs = @("-o", "$audioPath\%(playlist)s/%(playlist_index)s - %(title)s.%(ext)s", "-x", "--audio-format", "mp3", "--audio-quality", "0")
        }
        "6" {
            $saveLocation = $videoPath
            $modeArgs = @("-o", "$videoPath\%(playlist)s/%(playlist_index)s - %(title)s.%(ext)s", "-f", "bv*+ba/b", "--merge-output-format", "mp4")
        }
        default {
            Write-Host "[!] Invalid option." -ForegroundColor Red
            Start-Sleep -Seconds 2
            continue
        }
    }

    Write-Host ""
    $url = Read-Host "-> Paste the video or playlist URL"

    if ([string]::IsNullOrWhiteSpace($url)) {
        Write-Host "[!] You didn't enter any URLs. Returning to menu..." -ForegroundColor Red
        Start-Sleep -Seconds 2
        continue
    }

    $baseArgs = @("--embed-thumbnail", "--add-metadata")
    $useCookies = ($browser -ne "none")
    $cookieArgs = if ($useCookies) { @("--cookies-from-browser", $browser) } else { @() }

    Write-Host ""
    Write-Host "Starting download..." -ForegroundColor Cyan
    Write-Host ""

    $ytArgs = $cookieArgs + $modeArgs + $baseArgs + @($url)
    & yt-dlp @ytArgs
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0 -and $useCookies) {
        Write-Host ""
        Write-Host "[!] Download failed while reading cookies from '$browser'." -ForegroundColor Yellow
        Write-Host "    Note: Chromium-based browsers (Chrome, Edge, Brave, Opera) often lock or encrypt" -ForegroundColor Yellow
        Write-Host "    their cookies while open. Retrying automatically without browser cookies..." -ForegroundColor Yellow
        Write-Host ""

        $fallbackArgs = $modeArgs + $baseArgs + @($url)
        & yt-dlp @fallbackArgs
        $exitCode = $LASTEXITCODE
    }

    Write-Host ""
    if ($exitCode -eq 0) {
        Write-Host "===================================================" -ForegroundColor Green
        Write-Host "        Download completed successfully!           " -ForegroundColor Green
        Write-Host "===================================================" -ForegroundColor Green
        Write-Host "Saved in: $saveLocation" -ForegroundColor White
    }
    else {
        Write-Host "===================================================" -ForegroundColor Red
        Write-Host "   [!] Download failed (exit code: $exitCode)      " -ForegroundColor Red
        Write-Host "===================================================" -ForegroundColor Red
    }
    Write-Host ""

    $again = Read-Host "Do you want to perform another download? (Y/N)"

} while ($again -eq "Y" -or $again -eq "y")

Write-Host ""
Write-Host "Goodbye! Exiting..." -ForegroundColor Yellow
