import std/json

type
  CheckType* = enum
    ctRegistryValueExists
    ctFileExists
    ctExeExistsRelative

  InstallType* = enum
    itNone
    itLocalExe
    itOpenUrl

  DependencyCheck* = object
    kind*: CheckType
    paths*: seq[string]
    path*: string
    invalidValues*: seq[string]
    expectedValues*: seq[string]

  InstallAction* = object
    kind*: InstallType
    path*: string
    args*: seq[string]
    wait*: bool
    url*: string

  Dependency* = object
    id*: string
    name*: string
    required*: bool
    check*: DependencyCheck
    prompt*: string
    install*: InstallAction
    fallbackUrl*: string

  LauncherConfig* = object
    appName*: string
    targetExe*: string
    dependencies*: seq[Dependency]

proc requireObject(node: JsonNode; context: string): JsonNode =
  if node.kind != JObject:
    raise newException(ValueError, context & " must be an object")
  node

proc requireArray(node: JsonNode; context: string): JsonNode =
  if node.kind != JArray:
    raise newException(ValueError, context & " must be an array")
  node

proc requireString(node: JsonNode; context: string): string =
  if node.kind != JString:
    raise newException(ValueError, context & " must be a string")
  if node.getStr().len == 0:
    raise newException(ValueError, context & " must not be empty")
  node.getStr()

proc optionalString(node: JsonNode; key: string): string =
  if not node.hasKey(key):
    return ""
  requireString(node[key], key)

proc optionalBool(node: JsonNode; key: string; defaultValue: bool): bool =
  if not node.hasKey(key):
    return defaultValue
  if node[key].kind != JBool:
    raise newException(ValueError, key & " must be a boolean")
  node[key].getBool()

proc optionalStrings(node: JsonNode; key: string): seq[string] =
  if not node.hasKey(key):
    return @[]
  let arr = requireArray(node[key], key)
  result = @[]
  for item in arr:
    result.add(requireString(item, key & " entry"))

proc parseCheckType(value: string): CheckType =
  case value
  of "registry_value_exists": ctRegistryValueExists
  of "file_exists": ctFileExists
  of "exe_exists_relative": ctExeExistsRelative
  else:
    raise newException(ValueError, "unsupported check.type: " & value)

proc parseInstallType(value: string): InstallType =
  case value
  of "local_exe": itLocalExe
  of "open_url": itOpenUrl
  else:
    raise newException(ValueError, "unsupported install.type: " & value)

proc parseCheck(node: JsonNode): DependencyCheck =
  let obj = requireObject(node, "dependency.check")
  result.kind = parseCheckType(requireString(obj["type"], "dependency.check.type"))
  result.invalidValues = optionalStrings(obj, "invalid_values")
  result.expectedValues = optionalStrings(obj, "expected_values")

  case result.kind
  of ctRegistryValueExists, ctFileExists:
    result.paths = optionalStrings(obj, "paths")
    if result.paths.len == 0:
      raise newException(ValueError, "dependency.check.paths must not be empty")
  of ctExeExistsRelative:
    result.path = optionalString(obj, "path")
    if result.path.len == 0:
      raise newException(ValueError, "dependency.check.path must not be empty")

proc parseInstall(node: JsonNode): InstallAction =
  let obj = requireObject(node, "dependency.install")
  result.kind = parseInstallType(requireString(obj["type"], "dependency.install.type"))
  case result.kind
  of itNone:
    discard
  of itLocalExe:
    result.path = optionalString(obj, "path")
    if result.path.len == 0:
      raise newException(ValueError, "dependency.install.path must not be empty")
    result.args = optionalStrings(obj, "args")
    result.wait = optionalBool(obj, "wait", false)
  of itOpenUrl:
    result.url = optionalString(obj, "url")
    if result.url.len == 0:
      raise newException(ValueError, "dependency.install.url must not be empty")

proc parseDependency(node: JsonNode): Dependency =
  let obj = requireObject(node, "dependency")
  result.id = optionalString(obj, "id")
  if result.id.len == 0:
    raise newException(ValueError, "dependency.id must not be empty")
  result.name = optionalString(obj, "name")
  if result.name.len == 0:
    raise newException(ValueError, "dependency.name must not be empty")
  result.required = optionalBool(obj, "required", true)
  if not obj.hasKey("check"):
    raise newException(ValueError, "dependency.check is required")
  result.check = parseCheck(obj["check"])
  result.prompt = optionalString(obj, "prompt")
  result.fallbackUrl = optionalString(obj, "fallback_url")
  if obj.hasKey("install"):
    result.install = parseInstall(obj["install"])
  else:
    result.install.kind = itNone

proc parseLauncherConfig*(content: string): LauncherConfig =
  let root = requireObject(parseJson(content), "root")
  result.appName = optionalString(root, "app_name")
  if result.appName.len == 0:
    raise newException(ValueError, "app_name must not be empty")
  result.targetExe = optionalString(root, "target_exe")
  if result.targetExe.len == 0:
    raise newException(ValueError, "target_exe must not be empty")

  result.dependencies = @[]
  if root.hasKey("dependencies"):
    let deps = requireArray(root["dependencies"], "dependencies")
    for depNode in deps:
      result.dependencies.add(parseDependency(depNode))
