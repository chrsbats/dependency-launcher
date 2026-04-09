import winim/lean

proc showMessageBox(text, title: string, flags: UINT): int32 =
  MessageBoxW(0, text.newWideCString(), title.newWideCString(), flags)

proc showError*(title, message: string) =
  discard showMessageBox(message, title, MB_OK or MB_ICONERROR or MB_SETFOREGROUND)

proc showInfo*(title, message: string) =
  discard showMessageBox(message, title, MB_OK or MB_ICONINFORMATION or MB_SETFOREGROUND)

proc askInstall*(title, prompt: string): bool =
  showMessageBox(prompt, title, MB_YESNO or MB_ICONQUESTION or MB_DEFBUTTON1 or MB_SETFOREGROUND) == IDYES
