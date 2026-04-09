import winim/lean

discard MessageBoxW(
  0,
  "Hello from test.exe".newWideCString(),
  "Launcher Test App".newWideCString(),
  MB_OK or MB_ICONINFORMATION or MB_SETFOREGROUND
)
