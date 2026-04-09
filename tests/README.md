# Test Fixtures

Each fixture directory is self-contained because `launcher.exe` always reads `launcher.json` from its own directory.

## Fixtures

- `direct-launch/`
  - no dependencies
  - should launch `test.exe` immediately
- `install-flow/`
  - missing dependency is `dep-ok.txt`
  - `fake_installer.exe` creates `dep-ok.txt`
  - after install, launcher should re-check and launch `test.exe`
- `cancel-flow/`
  - same missing dependency as `install-flow`
  - click `No` in the prompt
  - launcher should exit and not launch `test.exe`
- `installer-missing/`
  - installer path points to a missing file
  - launcher should open the fallback URL and show an error
- `invalid-json/`
  - malformed `launcher.json`
  - launcher should show a native error dialog
- `missing-target/`
  - target exe path does not exist
  - launcher should show a native error dialog

## Helper Sources

- `test_app.nim`
  - builds `test.exe`
  - shows `Hello from test.exe`
- `fake_installer.nim`
  - builds `fake_installer.exe`
  - creates `dep-ok.txt` beside itself

## Rebuild Helpers From WSL2

Build the main launcher:

```bash
WINPWD=$(wslpath -w "$PWD")
"/mnt/c/Windows/System32/cmd.exe" /C "cd /D $WINPWD && C:\nim\nim-2.2.8\bin\nim.exe c -d:release --app:gui -o:launcher.exe main.nim"
```

Build the helper executables:

```bash
WINPWD=$(wslpath -w "$PWD")
"/mnt/c/Windows/System32/cmd.exe" /C "cd /D $WINPWD && C:\nim\nim-2.2.8\bin\nim.exe c -d:release --app:gui -o:tests\test.exe tests\test_app.nim"
"/mnt/c/Windows/System32/cmd.exe" /C "cd /D $WINPWD && C:\nim\nim-2.2.8\bin\nim.exe c -d:release --app:gui -o:tests\fake_installer.exe tests\fake_installer.nim"
```

Copy the built exes into each fixture directory:

```bash
cp launcher.exe tests/direct-launch/
cp launcher.exe tests/install-flow/
cp launcher.exe tests/cancel-flow/
cp launcher.exe tests/installer-missing/
cp launcher.exe tests/invalid-json/
cp launcher.exe tests/missing-target/

cp tests/test.exe tests/direct-launch/
cp tests/test.exe tests/install-flow/
cp tests/test.exe tests/cancel-flow/
cp tests/test.exe tests/installer-missing/

cp tests/fake_installer.exe tests/install-flow/
cp tests/fake_installer.exe tests/cancel-flow/
```

## Manual Checks

Run `launcher.exe` from one fixture directory at a time in Windows.

- `direct-launch`: expect only the `Hello from test.exe` dialog
- `install-flow`: expect install prompt, then fake installer dialog, then test app dialog
- `cancel-flow`: expect install prompt, click `No`, and confirm the test app does not open
- `installer-missing`: expect browser open attempt and an error dialog
- `invalid-json`: expect an invalid JSON error dialog
- `missing-target`: expect a missing target error dialog
