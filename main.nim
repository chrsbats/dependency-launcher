import std/[json, os]
import config, checks, install, paths, processutil, ui

const
  ExitConfigError = 1
  ExitDependencyCancelled = 2
  ExitDependencyFailed = 3
  ExitLaunchFailed = 4

proc fail(title, message: string; code: int): int =
  showError(title, message)
  code

proc loadConfig(): LauncherConfig =
  let configPath = launcherConfigPath()
  if not fileExists(configPath):
    raise newException(IOError, "Missing launcher.json next to launcher.exe")
  try:
    parseLauncherConfig(readFile(configPath))
  except JsonParsingError as exc:
    raise newException(ValueError, "Invalid launcher.json: " & exc.msg)

proc dependencyPromptText(dep: Dependency): string =
  if dep.prompt.len > 0:
    dep.prompt
  else:
    dep.name & " is required.\n\nInstall it now?"

proc resolveTarget(targetExe: string): string =
  resolveFromLauncherDir(targetExe)

proc handleDependency(appTitle: string; dep: Dependency): int =
  if dependencySatisfied(dep.check):
    return 0

  if not dep.required:
    return 0

  if not askInstall(appTitle, dependencyPromptText(dep)):
    return fail(appTitle, dep.name & " is required. Launch cancelled.", ExitDependencyCancelled)

  let installResult = runInstall(dep.install)
  if installResult == irMissingInstaller:
    if dep.fallbackUrl.len > 0:
      discard openUrl(dep.fallbackUrl)
    return fail(appTitle, "Installer not found for " & dep.name & ".", ExitDependencyFailed)

  if installResult == irFailed:
    if dep.install.kind == itNone and dep.fallbackUrl.len > 0:
      discard openUrl(dep.fallbackUrl)
    return fail(appTitle, "Could not start installation for " & dep.name & ".", ExitDependencyFailed)

  if installResult == irNoAction:
    if dep.fallbackUrl.len > 0:
      discard openUrl(dep.fallbackUrl)
    return fail(appTitle, dep.name & " is still missing.", ExitDependencyFailed)

  if dep.install.kind == itOpenUrl:
    return fail(appTitle, "Finish installing " & dep.name & " and then launch the app again.", ExitDependencyCancelled)

  if not dependencySatisfied(dep.check):
    return fail(appTitle, dep.name & " is still missing after installation.", ExitDependencyFailed)

  0

proc main(): int =
  let cfg =
    try:
      loadConfig()
    except CatchableError as exc:
      return fail("Launcher", exc.msg, ExitConfigError)

  let appTitle = launcherTitle(cfg.appName)
  let targetPath = resolveTarget(cfg.targetExe)
  if not fileExists(targetPath):
    return fail(appTitle, "Target executable not found: " & cfg.targetExe, ExitConfigError)

  for dep in cfg.dependencies:
    let dependencyResult = handleDependency(appTitle, dep)
    if dependencyResult != 0:
      return dependencyResult

  if not runExecutable(targetPath):
    return fail(appTitle, "Could not launch " & cfg.targetExe & ".", ExitLaunchFailed)

  0

quit(main())
