import std/[os, strutils]
import winim/lean
import config, paths

type
  RegistryValueResult* = object
    exists*: bool
    value*: string

proc splitRegistryValuePath(path: string): tuple[root: HKEY, subKey: string, valueName: string] =
  let normalized = path.replace("/", "\\")
  let firstSep = normalized.find('\\')
  if firstSep < 0:
    raise newException(ValueError, "invalid registry path: " & path)
  let rootName = normalized[0 ..< firstSep].toUpperAscii()
  let lastSep = normalized.rfind('\\')
  if lastSep <= firstSep:
    raise newException(ValueError, "registry path must include a value name: " & path)
  let subKey = normalized[firstSep + 1 ..< lastSep]
  let valueName = normalized[lastSep + 1 .. ^1]
  let root =
    case rootName
    of "HKLM": HKEY_LOCAL_MACHINE
    of "HKCU": HKEY_CURRENT_USER
    else: raise newException(ValueError, "unsupported registry root: " & rootName)
  (root, subKey, valueName)

proc queryRegistryValue(path: string): RegistryValueResult =
  let parsed = splitRegistryValuePath(path)
  var keyHandle: HKEY
  if RegOpenKeyExW(parsed.root, parsed.subKey.newWideCString(), 0, KEY_QUERY_VALUE, addr keyHandle) != ERROR_SUCCESS:
    return RegistryValueResult(exists: false, value: "")
  defer:
    discard RegCloseKey(keyHandle)

  var valueType: DWORD = 0
  var valueSize: DWORD = 0
  let queryStatus = RegQueryValueExW(keyHandle, parsed.valueName.newWideCString(), nil, addr valueType, nil, addr valueSize)
  if queryStatus != ERROR_SUCCESS:
    return RegistryValueResult(exists: false, value: "")

  if valueType == REG_SZ or valueType == REG_EXPAND_SZ:
    var buffer = newSeq[WCHAR](int(valueSize div 2) + 1)
    var querySize = valueSize
    if RegQueryValueExW(keyHandle, parsed.valueName.newWideCString(), nil, addr valueType, cast[LPBYTE](addr buffer[0]), addr querySize) != ERROR_SUCCESS:
      return RegistryValueResult(exists: false, value: "")
    return RegistryValueResult(exists: true, value: $cast[WideCString](addr buffer[0]))

  if valueType == REG_DWORD:
    var value: DWORD = 0
    var querySize = DWORD(sizeof(value))
    if RegQueryValueExW(keyHandle, parsed.valueName.newWideCString(), nil, addr valueType, cast[LPBYTE](addr value), addr querySize) != ERROR_SUCCESS:
      return RegistryValueResult(exists: false, value: "")
    return RegistryValueResult(exists: true, value: $value)

  RegistryValueResult(exists: true, value: "")

proc isAllowedValue(value: string; expectedValues, invalidValues: seq[string]): bool =
  if expectedValues.len > 0 and value notin expectedValues:
    return false
  if invalidValues.len > 0 and value in invalidValues:
    return false
  true

proc runRegistryValueExists(check: DependencyCheck): bool =
  for path in check.paths:
    let valueResult = queryRegistryValue(path)
    if valueResult.exists and isAllowedValue(valueResult.value, check.expectedValues, check.invalidValues):
      return true
  false

proc runFileExists(check: DependencyCheck): bool =
  for path in check.paths:
    if fileExists(resolveFromLauncherDir(path)):
      return true
  false

proc runExeExistsRelative(check: DependencyCheck): bool =
  fileExists(resolveFromLauncherDir(check.path))

proc dependencySatisfied*(check: DependencyCheck): bool =
  case check.kind
  of ctRegistryValueExists:
    runRegistryValueExists(check)
  of ctFileExists:
    runFileExists(check)
  of ctExeExistsRelative:
    runExeExistsRelative(check)
