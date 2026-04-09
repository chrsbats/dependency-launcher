import std/[os, osproc]
import winim/lean
import winim/inc/shellapi

proc runExecutable*(exePath: string; args: seq[string] = @[]; waitForExit = false): bool =
  try:
    let process = startProcess(exePath, workingDir = parentDir(exePath), args = args)
    if waitForExit:
      discard waitForExit(process)
    close(process)
    true
  except OSError:
    false

proc openUrl*(url: string): bool =
  cast[int](ShellExecuteW(0, "open".newWideCString(), url.newWideCString(), nil, nil, SW_SHOWNORMAL)) > 32
