# Vidget

Video and audio downloader for Ubuntu Touch, built on [yt-dlp](https://github.com/yt-dlp/yt-dlp).

محمّل فيديو وصوت لنظام Ubuntu Touch، يعتمد على yt-dlp.

<img src="assets/icon.png" width="96" alt="Vidget">

## What it does

- Downloads from YouTube, Instagram, TikTok, Facebook, X and the other sites yt-dlp supports
- Video, or audio only (M4A, MP3, OPUS)
- Quick download, or pick the quality first
- Downloads yt-dlp, Deno and FFmpeg on first run from their official GitHub releases (SHA-256 checked) and can update them without a new app version
- Retries after updating yt-dlp when a site stops working
- English and Arabic UI

## Build

```
pip install clickable-ut
clickable build
clickable install
```

Runs confined (policy groups: networking, content_exchange). Saved files live in the app folder; export them from the app with "Save / share" (Content Hub).
Preview on desktop: `clickable desktop`.

## Cookies

For sites that need a login, put a Netscape-format `cookies.txt` in the app data folder:

```
adb push cookies.txt /home/phablet/.local/share/vidget.houssem12/cookies.txt
```

## Layout

```
qml/      interface
src/      backend.py (downloads, updates)
assets/   icon
```

Only download what you are allowed to. DRM-protected content is not supported.

MIT license. yt-dlp, Deno and FFmpeg have their own licenses.
