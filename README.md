<p align="center"><img src="Docs/icon.png" width="128" alt="Knobby's icon: a ghost in headphones inside a volume knob"></p>

# Knobby

A little tomato-red player in your menu bar that gives every app its own volume. Turn Discord down and YouTube up, or keep a video loud during a FaceTime call.

| Music | Video | Call | Tone |
|---|---|---|---|
| ![The ghost dancing under a disco ball](Docs/music.png) | ![The ghost watching a laptop at its desk](Docs/video.png) | ![Two ghosts talking on the phone](Docs/call.png) | ![The tape shelf open on Bass for Spotify](Docs/tone.png) |

- **Every app that plays sound shows up by itself.** Set each one from 0% to 150%. 100% leaves the app's volume untouched.
- **The Mac row** is your Mac's own volume.
- **Mute** silences one app and remembers its level.
- **Tone** opens a shelf of tapes that change how an app sounds: Normal, Bass, Voice, Bright and Night. My Mix has bass, middle and treble faders to make your own. Each app remembers its tape.
- **Call** turns up the app you're talking in and turns the rest down. Press it again to go back.
- **The ghost** flies over and pulls each bar for you. It dances to music, watches videos, gets on the phone during calls and naps when it's quiet. If things get too loud, it knocks on the glass and asks you to turn it down.

Click a row to select it, then drag its bar, turn the knob, scroll, or use the arrow keys (hold Shift for steps of 1%).

These shortcuts change the selected row from any app, even while Knobby is closed:

| Shortcut | What it does |
|---|---|
| ⌃⌥⌘↑ | Volume up 5% |
| ⌃⌥⌘↓ | Volume down 5% |
| ⌃⌥⌘M | Mute or unmute |

Right-click Knobby's menu bar icon and choose **Open at Login** to start it with your Mac.

## Privacy

Knobby passes sound through to change its volume and tone. It never records it, saves it or sends it anywhere. It goes online only to check GitHub for a new version once a day.

## Requirements

An Apple silicon Mac on macOS 15 or later. Tested only on macOS 27.2.1.

## Install

1. Download the latest `Knobby-<version>.dmg` from [Releases](https://github.com/utkarsh2703-real/knobby/releases/latest), open it and drag Knobby to Applications.
2. Open Knobby. macOS blocks it the first time because the app isn't notarized.
3. Go to System Settings > Privacy & Security, scroll down and click **Open Anyway**.
4. Click Knobby's icon in the menu bar. The first time you change an app's volume or tone, macOS asks to let Knobby capture system audio. It needs this to change the volume.

## Update

When there's a new version, an **Update** button appears under the screen. Click it and Knobby installs the update and reopens. It only accepts updates signed with the developer's key.

## Uninstall

Right-click Knobby's menu bar icon, choose **Quit Knobby**, then drag the app to the Trash. Every app goes back to its normal volume as soon as Knobby quits.

## Good to know

- macOS doesn't say which website is playing, so a browser has one volume for all its tabs.
- Boosting far above 100% can make loud sounds a little flatter, because Knobby holds back peaks that would crackle.

## Build

Needs only the Command Line Tools (`xcode-select --install`).

```
make test
make run
```

Knobby is released under the MIT License.
