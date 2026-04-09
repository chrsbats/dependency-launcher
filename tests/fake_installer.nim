import std/[os, strformat]
import winim/lean

let markerPath = getAppDir().joinPath("dep-ok.txt")
writeFile(markerPath, "ok\n")

discard MessageBoxW(
  0,
  fmt"Fake dependency installed.\n\nCreated: {markerPath}".newWideCString(),
  "Fake Installer".newWideCString(),
  MB_OK or MB_ICONINFORMATION or MB_SETFOREGROUND
)
