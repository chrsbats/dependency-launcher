import std/os
import config, paths, processutil

type
  InstallResult* = enum
    irSuccess
    irMissingInstaller
    irFailed
    irNoAction

proc runInstall*(action: InstallAction): InstallResult =
  case action.kind
  of itNone:
    irNoAction
  of itLocalExe:
    let installerPath = resolveFromLauncherDir(action.path)
    if not fileExists(installerPath):
      return irMissingInstaller
    if runExecutable(installerPath, action.args, action.wait):
      irSuccess
    else:
      irFailed
  of itOpenUrl:
    if openUrl(action.url):
      irSuccess
    else:
      irFailed
