# Unified Remote - Video Control

A custom [Unified Remote](https://www.unifiedremote.com/) remote for controlling videos on an Ubuntu PC from an iPhone. It works with VLC, YouTube, Netflix in the browser, and most web video players.

It lives in its own folder and does not change any built-in Unified Remote file.

<img src="docs/screenshot.jpg" width="320" alt="Video Control layout on iPhone">

## Features

- Touchpad: tap to click, hold to drag, separate L and R buttons
- Big Space, arrow keys, Esc, Fullscreen, Double Click and Mute buttons
- VLC controls: subtitle cycle, subtitle delay, audio track
- CC button for YouTube and web players, Prev and Next for playlists
- PC volume up and down
- Now playing at the top: video title, elapsed time, total time and remaining time
- Scroll mode: one button turns the touchpad into a scroll pad (goes back to cursor mode by itself after 15 seconds without touch)

## Layout

```
Title (now playing)
Time: elapsed / total (-remaining)        [Scroll]
L  |        Touchpad        |  R
Fullscreen |  Up    | Double Click
Left       | Space  | Right
Esc        |  Down  | Mute
Sub -      | Sub VLC | Sub +
Prev       | CC      | Next
PC Vol -   | Audio VLC | PC Vol +
```

## Tested on

- Ubuntu with X11
- Unified Remote app on iPhone (Premium)

Not tested on Wayland, Windows, macOS or the Free version of the app.

## Requirements

- Ubuntu running X11 (check with `echo $XDG_SESSION_TYPE`, it should print `x11`)
- Unified Remote Server for Linux installed on the PC
- Unified Remote app on the iPhone
- iPhone and PC on the same Wi-Fi
- `playerctl` (only needed for the now playing title and time)

## Install

### 1. iPhone

Install **Unified Remote** from the App Store.

### 2. Ubuntu: Unified Remote Server

Download the Linux `.deb` package from https://www.unifiedremote.com/download and install it:

```bash
sudo dpkg -i ~/Downloads/urserver-*.deb
```

Start the server:

```bash
/opt/urserver/urserver-start
```

Open the app on the iPhone and connect to your PC (same Wi-Fi). Make sure the built-in remotes work before going further.

### 3. Ubuntu: playerctl

```bash
sudo apt install playerctl
```

### 4. Get this repo and copy the remote

```bash
git clone https://github.com/Shadikul-Islam/unified-remote-video-control.git
cd unified-remote-video-control
sudo mkdir -p /opt/urserver/remotes/custom
sudo cp -r VideoControl /opt/urserver/remotes/custom/
```

The remote must end up here:

```
/opt/urserver/remotes/custom/VideoControl/
    meta.prop
    layout.xml
    remote.lua
```

### 5. Restart the server

```bash
pkill -f "urserver --remotes"
sleep 2
nohup /opt/urserver/urserver-start > /dev/null 2>&1 &
sleep 6
pgrep -af urserver
```

You should see exactly one `urserver` process.

### 6. Show it in the iPhone app

1. Close the app completely and open it again.
2. Tap **+** to add a remote and look for **Video Control** (category: Input).
3. Add it to your remotes. Open it and play something on the PC.

## Settings you may want to change

Edit `/opt/urserver/remotes/custom/VideoControl/remote.lua`, then restart the server (step 5).

| Setting | Default | What it does |
|---|---|---|
| `SPEED` | `10` | Cursor speed. Lower is slower. |
| `DIR` | `1` | Set to `-1` if scroll direction feels reversed. |
| `SCROLL_DIV` | `6` | Bigger number means slower scrolling. |
| `IDLE_LIMIT` | `15` | Seconds before scroll mode switches back to cursor. |

## Update

```bash
cd unified-remote-video-control
git pull
sudo cp -r VideoControl /opt/urserver/remotes/custom/
```

Then restart the server (step 5).

## Remove

```bash
sudo rm -rf /opt/urserver/remotes/custom/VideoControl
```

Then restart the server (step 5).

## Troubleshooting

- **Remote not in the app list:** restart the server with step 5, then fully close and reopen the app. Check the log: `grep -nE "VideoControl|\(E\)" ~/.urserver/urserver.log | tail`
- **Two `urserver` processes:** run `pkill -f urserver` once and start again with step 5.
- **Now playing is empty:** run `playerctl -a status`. If it prints nothing, the player does not expose its info to the system.
- **Keys do nothing:** the session must be X11 (see Requirements).
- **VLC shows a website name as the title:** the remote uses the file name instead when the embedded title looks like a website.

## Known limits

- Only one player is shown. If several are playing, the first one wins.
- The CC button is on or off. YouTube, Netflix and most web players have no keyboard shortcut to switch subtitle language. In VLC, **Sub VLC** cycles through all subtitle tracks and then turns subtitles off.
- On the iPhone, swiping right from the touchpad can still trigger the app's back gesture.

## Disclaimer

This is an unofficial community remote. Unified Remote belongs to its respective owners.
