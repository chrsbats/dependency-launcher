# dependency-launcher

Small native Windows launcher written in Nim. It reads `launcher.json` beside `launcher.exe`, checks required dependencies, optionally helps the user install missing ones, and only launches the target app after all required checks pass.

Current release target: `0.1.0`

## What A Release Contains

GitHub Releases are intended to provide the reusable launcher binary, not a ready-to-ship app bundle.

- `launcher.exe`
- `launcher.example.json`
- `README.md`

To use the launcher in your own app bundle:

1. Copy `launcher.exe` into your app directory.
2. Copy `launcher.example.json` to `launcher.json` and edit it for your app.
3. Ship `launcher.exe`, `launcher.json`, your target executable, and any local installers referenced by the config in the same directory.

## Runtime Behavior

- GUI subsystem build, no console window in normal use
- Native Windows dialogs via `MessageBox`
- Config loaded from `launcher.json` beside `launcher.exe`
- Target executable resolved relative to `launcher.exe` unless absolute
- Supported dependency checks:
  - `registry_value_exists`
  - `file_exists`
  - `exe_exists_relative`
- Supported install actions:
  - `local_exe`
  - `open_url`

`open_url` is for manual installs. The launcher opens the URL, then exits and asks the user to launch the app again after completing installation.

## Example Config

```json
{
  "app_name": "Example App",
  "target_exe": "app.exe",
  "dependencies": [
    {
      "id": "webview2",
      "name": "Microsoft Edge WebView2 Runtime",
      "required": true,
      "check": {
        "type": "registry_value_exists",
        "paths": [
          "HKLM\\SOFTWARE\\WOW6432Node\\Microsoft\\EdgeUpdate\\Clients\\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}\\pv",
          "HKCU\\Software\\Microsoft\\EdgeUpdate\\Clients\\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}\\pv",
          "HKLM\\SOFTWARE\\Microsoft\\EdgeUpdate\\Clients\\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}\\pv"
        ],
        "invalid_values": ["", "0.0.0.0"]
      },
      "prompt": "This app requires Microsoft Edge WebView2 Runtime to run.\n\nInstall it now?",
      "install": {
        "type": "local_exe",
        "path": "MicrosoftEdgeWebView2Setup.exe",
        "args": ["/silent", "/install"],
        "wait": true
      },
      "fallback_url": "https://developer.microsoft.com/microsoft-edge/webview2/"
    }
  ]
}
```

The repo root `launcher.json` is an example template.

Top-level fields:

- `app_name`: display name used in dialogs
- `target_exe`: executable to launch after dependency checks pass
- `dependencies`: ordered list of dependency checks

Supported check types:

- `registry_value_exists`
  - `paths`: array of registry value paths like `HKLM\Software\...\ValueName`
  - `invalid_values`: optional array of string values treated as missing
  - `expected_values`: optional array of string values treated as valid
- `file_exists`
  - `paths`: array of file paths
  - relative paths are resolved beside `launcher.exe`
- `exe_exists_relative`
  - `path`: relative path under the launcher directory

Supported install types:

- `local_exe`
  - `path`: installer path, resolved beside `launcher.exe` if relative
  - `args`: optional array of arguments
  - `wait`: whether to wait for the installer process to exit
    - recommended: `true`
    - use `false` only for unusual fire-and-forget installers; the launcher re-checks the dependency immediately after starting the installer, so most installers will not have finished yet
- `open_url`
  - `url`: open in the default browser, then ask the user to relaunch after finishing the install

## Build

Build on Windows with Nim 2.2.8 and `winim` installed:

```bash
nimble install -y winim
nim c -d:release --app:gui main.nim
```

## Packaging

Ship these files together in the same directory:

- `launcher.exe`
- `launcher.json`
- your target executable, such as `app.exe`
- any local installers referenced by `launcher.json`, such as `MicrosoftEdgeWebView2Setup.exe`

At runtime, the launcher:

1. loads `launcher.json`
2. validates the config
3. checks each dependency in order
4. prompts to install when a required dependency is missing
5. re-checks after `local_exe` installs, or asks the user to relaunch after `open_url`
6. launches the target executable only after all required dependencies pass

## Tests

`tests/` contains self-contained manual Windows fixtures. Each fixture directory includes its own `launcher.json` because the launcher always reads config from its own directory.

For focused verification, test at least:

- `tests/direct-launch/`
- `tests/install-flow/`
- `tests/cancel-flow/`
- `tests/installer-missing/`

## Releases

- `.github/workflows/windows-release.yml` builds Windows release artifacts on `v*` tags and manual dispatch.
- First public release tag: `v0.1.0`
- Built `.exe` artifacts are intentionally not committed to source control.
