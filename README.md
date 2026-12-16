# YTDLP-VSLZR

An interactive PowerShell CLI wrapper for [`yt-dlp`](https://github.com/yt-dlp/yt-dlp) to download individual songs, videos, and full playlists with embedded thumbnails and metadata.

## Features

- **Automatic Dependency Check:** Verifies `yt-dlp` and `ffmpeg` are available in `PATH` on startup and offers automatic installation via `winget`.
- **Auto-Update:** Updates `yt-dlp` to the latest `nightly` build before starting.
- **Multi-Browser Cookie Support:** Supports `firefox`, `chrome`, `edge`, `brave`, `opera`, `vivaldi`, `chromium`, `none`, or a custom browser/profile path (e.g., `opera:<profile_path>` for Opera GX).
- **Persistent Local Config:** Saves your browser selection in `config.json` (gitignored) and lets you switch anytime from the menu (`[0] Change browser`).
- **Automatic Cookie Fallback:** If `yt-dlp` fails while reading browser cookies (common when Chromium-based browsers are open), it automatically retries without cookies.
- **Download Modes:**
  - `[1]` Individual song - FLAC
  - `[2]` Individual song - MP3
  - `[3]` Individual video - MP4
  - `[4]` Complete playlist - FLAC (creates ordered folder)
  - `[5]` Complete playlist - MP3 (creates ordered folder)
  - `[6]` Complete playlist - MP4 (creates ordered folder)

## Requirements

- Windows PowerShell (5.1+) or PowerShell 7+
- [`yt-dlp`](https://github.com/yt-dlp/yt-dlp)
- [`ffmpeg`](https://ffmpeg.org/)

If `yt-dlp` or `ffmpeg` are missing, the script will show the `winget` commands and offer to install them automatically:

```powershell
winget install -e --id yt-dlp.yt-dlp
winget install -e --id Gyan.FFmpeg
```

## Usage

1. Clone or download this repository.
2. Run the script in PowerShell:

```powershell
.\ytdlp-downloader.ps1
```

3. On first run, select your preferred browser for cookies (or `none` if you don't want to use cookies).
4. Choose a download format (`1-6`) and paste the video or playlist URL.

### Output Folders

- **Audio (FLAC / MP3):** `%USERPROFILE%\Music\YT-DLP D`
- **Video (MP4):** `%USERPROFILE%\Videos\YT-DLP- VD`

## Browser Notes

- **Chromium-based browsers** (`chrome`, `edge`, `brave`, `opera`, `vivaldi`, `chromium`) may lock or encrypt their cookie database while running. If cookie extraction fails, the script automatically retries the download without cookies, or you can close the browser / switch to `firefox` or `none`.
- **Opera GX / Custom Profiles:** Choose option `[9]` in the browser selector and enter `opera:<path_to_profile>`, for example:
  `opera:C:\Users\<YourUser>\AppData\Roaming\Opera Software\Opera GX Stable`
