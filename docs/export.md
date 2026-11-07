# Export, templates, Android, iOS, Fly

Editor on this Mac: `/Applications/Godot.app` **4.7.2.stable.official.ed1daf0bf**. Compatibility renderer only.

## Export templates

Official archive:

`https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz`

Install to:

`~/Library/Application Support/Godot/export_templates/4.7.2.stable/`

The `.tpz` is a zip. After download:

```bash
mkdir -p "$HOME/Library/Application Support/Godot/export_templates"
unzip -o Godot_v4.7.2-stable_export_templates.tpz -d /tmp/godot-tpz
# contents usually include a templates/ folder
mkdir -p "$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
cp -R /tmp/godot-tpz/templates/* "$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable/"
```

`version.txt` inside that folder must read `4.7.2.stable`.

Or run `tools/export/install_templates.sh`.

Until templates exist, the Godot project still runs in the editor:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game
```

## Web

1. `python3 tools/sync_config.py`
2. Godot → Project → Export → **Web**
3. Path: `export_output/web/index.html`
4. Custom HTML shell: `game/export/web_shell.html` (title, description, JSON-LD)
5. Renderer is already GL Compatibility / WebGL 2
6. Single-thread is on in `config/render.json` (`web_single_thread`)

Serve the folder over HTTPS if you want `wss://`.

```bash
python3 -m http.server 8088 --directory export_output/web
```

## Android

Not installed on this machine: **JDK 17**, **Android SDK**, full Android export chain.

Install when you want a store APK (Homebrew):

```bash
brew install --cask temurin@17
# then Android command-line tools:
# https://developer.android.com/studio#command-tools
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
sdkmanager --sdk_root="$HOME/Android/Sdk" \
  "platform-tools" "platforms;android-35" "build-tools;35.0.0" "ndk;27.0.12077973"
```

In Godot Editor Settings → Export → Android:

- JDK 17 path
- Android SDK path (`$HOME/Android/Sdk`)

Export preset **Android** in `game/export_presets.cfg` already sets `INTERNET`.

Debug keystore is enough for a device sideload. Play store needs your own upload key.

## iOS (you have / will have Apple Developer)

This Mac has **Xcode Command Line Tools only**, not full Xcode. iOS export needs:

1. Install **full Xcode** from the App Store (not only CLT).
2. Open Xcode once, accept license: `sudo xcodebuild -license accept`
3. Install iOS platform support in Xcode Settings → Platforms.
4. Apple Developer team: create an App ID, provisioning profile, distribution cert.
5. Godot → Export → **iOS** → set:
   - Bundle identifier (e.g. `dev.kardashev.civilisation`)
   - Team / provisioning
   - Export to an `.xcodeproj` then Archive in Xcode
6. Godot 4.7.2 iOS templates must be in the same `4.7.2.stable` folder (`ios.zip` / `ios_xcode`).

You cannot finish signing from this agent. Remaining human steps: Xcode, Team ID, certificates, TestFlight.

## Fly.io authority

App name: `kardashev-civilisation`  
Primary region: `bom` (Mumbai). If `fly regions` does not list `bom`, set `primary_region = "sin"` in `fly.toml`.  
Public URL: `https://kardashev-civilisation.fly.dev`  
WebSocket: `wss://kardashev-civilisation.fly.dev/ws`

```bash
# install (already on this Mac: /usr/local/bin/flyctl)
brew install flyctl
# MUST be a real Terminal.app / iTerm tab, not a headless agent:
fly auth login
# or: fly tokens create and export FLY_API_TOKEN=...
cd /Users/vaibhav/projects/games/kardashev
fly apps create kardashev-civilisation --org personal
fly regions list        # confirm bom or switch to sin in fly.toml
fly deploy              # uses ./fly.toml + server/Dockerfile
fly status
curl https://kardashev-civilisation.fly.dev/healthz
```

If login or deploy is blocked: `fly.toml` and `server/Dockerfile` are already in-repo. Run `fly auth login` in Terminal.app, then `fly apps create` and `fly deploy`. Headless agents cannot complete Fly login.

Local authority:

```bash
cd server
KARDASHEV_CONFIG=../config cargo run -p kardashev-server
# ws://127.0.0.1:8080/ws
```

TLS on Fly is at the proxy. The process speaks HTTP + WebSocket on port 8080. The `rustls` crate is linked so a later native-TLS mode can wrap the same app.
