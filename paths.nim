import std/os

proc launcherDir*(): string =
  result = getAppDir()
  result.normalizePath()

proc launcherConfigPath*(): string =
  launcherDir().joinPath("launcher.json")

proc resolveFromLauncherDir*(path: string): string =
  if path.len == 0:
    return path
  if path.isAbsolute:
    result = path
    result.normalizePath()
    return result
  result = launcherDir().joinPath(path)
  result.normalizePath()

proc launcherTitle*(appName: string): string =
  if appName.len > 0:
    appName & " Launcher"
  else:
    "Launcher"
