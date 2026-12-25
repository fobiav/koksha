; The Windows installer: one click, for the current user, no administrator rights. It is built in
; .github/workflows/release.yml from the unpacked build:
;   makensis -DVERSION=0.1.1 -DFILES=<folder> -DOUT=<file> windows/installer/koksha.nsi
; Later versions are put in place by the app itself (rust/src/update.rs), not by the installer.

Unicode true
Target amd64-unicode
SetCompressor /SOLID lzma
ManifestDPIAware true
RequestExecutionLevel user

!include LogicLib.nsh
!include FileFunc.nsh
!include WinMessages.nsh

!define UNINSTALL "Software\Microsoft\Windows\CurrentVersion\Uninstall\space.koksha"
; Colours of the dark theme (lib/ui/theme/themes.dart).
!define BACKGROUND 0E1621
!define TEXT FFFFFF
!define ACCENT 5288C1
!define ACCENT_BGR 0xC18852
!define TRACK_BGR 0x3A2B24
!define /ifndef PBM_SETBARCOLOR 0x0409
!define /ifndef PBM_SETBKCOLOR 0x2001

Name "Koksha"
Caption "Koksha"
OutFile "${OUT}"
Icon "..\runner\resources\app_icon.ico"
UninstallIcon "..\runner\resources\app_icon.ico"
; Not "Programs\koksha": the previous Koksha lives there.
InstallDir "$LOCALAPPDATA\Programs\space.koksha"
BrandingText " "
XPStyle on
InstallColors ${ACCENT} ${BACKGROUND}
InstProgressFlags smooth colored
ShowInstDetails nevershow
ShowUninstDetails nevershow
AutoCloseWindow true
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "Koksha"
VIAddVersionKey "FileDescription" "Koksha"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "Koksha contributors, AGPL-3.0"

Page instfiles "" Paint
UninstPage uninstConfirm "" un.PaintPlain
UninstPage instfiles "" un.Paint

!macro Language file code installing removing question failed
  LoadLanguageFile "${NSISDIR}\Contrib\Language files\${file}.nlf"
  LangString INSTALLING ${code} "${installing}"
  LangString REMOVING ${code} "${removing}"
  LangString QUESTION ${code} "${question}"
  LangString BUSY ${code} "${failed}"
!macroend
!insertmacro Language English 1033 "Installing Koksha…" "Removing Koksha…" "Remove Koksha from this computer? Accounts and messages on it are kept." "Could not close Koksha. Quit it from the tray and try again."
!insertmacro Language Russian 1049 "Устанавливаем Koksha…" "Удаляем Koksha…" "Удалить Koksha с этого компьютера? Аккаунты и сообщения на нём останутся." "Не получилось закрыть Koksha. Выйдите из неё через значок у часов и попробуйте ещё раз."
!insertmacro Language Ukrainian 1058 "Встановлюємо Koksha…" "Видаляємо Koksha…" "Видалити Koksha з цього комп'ютера? Акаунти й повідомлення на ньому залишаться." "Не вдалося закрити Koksha. Вийдіть із неї через значок біля годинника й спробуйте ще раз."
!insertmacro Language Spanish 1034 "Instalando Koksha…" "Quitando Koksha…" "¿Quitar Koksha de este equipo? Las cuentas y los mensajes se conservan." "No se pudo cerrar Koksha. Sal desde la bandeja e inténtalo de nuevo."
!insertmacro Language PortugueseBR 1046 "Instalando o Koksha…" "Removendo o Koksha…" "Remover o Koksha deste computador? As contas e mensagens são mantidas." "Não foi possível fechar o Koksha. Saia pela bandeja e tente de novo."
!insertmacro Language German 1031 "Koksha wird installiert…" "Koksha wird entfernt…" "Koksha von diesem Computer entfernen? Konten und Nachrichten bleiben erhalten." "Koksha ließ sich nicht schließen. Beende es über den Infobereich und versuche es erneut."
!insertmacro Language French 1036 "Installation de Koksha…" "Suppression de Koksha…" "Supprimer Koksha de cet ordinateur ? Les comptes et les messages sont conservés." "Impossible de fermer Koksha. Quittez-le depuis la zone de notification et réessayez."
!insertmacro Language SimpChinese 2052 "正在安装 Koksha…" "正在移除 Koksha…" "要从此电脑移除 Koksha 吗？账号和消息会保留。" "无法关闭 Koksha。请从托盘退出后重试。"
!insertmacro Language Japanese 1041 "Koksha をインストールしています…" "Koksha を削除しています…" "このコンピューターから Koksha を削除しますか？アカウントとメッセージは残ります。" "Koksha を終了できませんでした。トレイから終了して、もう一度お試しください。"
!insertmacro Language Turkish 1055 "Koksha yükleniyor…" "Koksha kaldırılıyor…" "Koksha bu bilgisayardan kaldırılsın mı? Hesaplar ve mesajlar kalır." "Koksha kapatılamadı. Tepsiden çıkıp yeniden dene."

UninstallText "$(QUESTION)"

Var SHORTCUT

!macro Functions un
; A dark window without a wizard look.
Function ${un}PaintPlain
  System::Call 'dwmapi::DwmSetWindowAttribute(p $HWNDPARENT, i 20, *i 1, i 4)'
  SetCtlColors $HWNDPARENT ${TEXT} ${BACKGROUND}
  FindWindow $0 "#32770" "" $HWNDPARENT
  SetCtlColors $0 ${TEXT} ${BACKGROUND}
  ; Texts of the page; other controls keep their own look.
  ${ForEach} $1 1000 1040 + 1
    GetDlgItem $2 $0 $1
    ${If} $2 <> 0
      System::Call 'user32::GetClassNameW(p $2, w .r3, i 64)'
      ${If} $3 == "Static"
        SetCtlColors $2 ${TEXT} ${BACKGROUND}
      ${EndIf}
    ${EndIf}
  ${Next}
  ; The wizard line and the branding text above the buttons.
  ${ForEach} $1 1028 1039 + 1
    GetDlgItem $2 $HWNDPARENT $1
    ShowWindow $2 ${SW_HIDE}
  ${Next}
  GetDlgItem $2 $HWNDPARENT 1256
  ShowWindow $2 ${SW_HIDE}
FunctionEnd

Function ${un}Paint
  Call ${un}PaintPlain
  ; The bar without the system look takes our colours.
  FindWindow $0 "#32770" "" $HWNDPARENT
  GetDlgItem $2 $0 1004
  System::Call 'uxtheme::SetWindowTheme(p $2, w " ", w " ")'
  SendMessage $2 ${PBM_SETBARCOLOR} 0 ${ACCENT_BGR}
  SendMessage $2 ${PBM_SETBKCOLOR} 0 ${TRACK_BGR}
  ; There is only the bar, so the window is low.
  System::Call '*(i, i, i, i) p .r3'
  System::Call 'user32::GetWindowRect(p $HWNDPARENT, p r3)'
  System::Call '*$3(i .r4, i .r5, i .r6, i .r7)'
  System::Free $3
  IntOp $6 $6 - $4
  IntOp $7 $7 - $5
  IntOp $8 $6 * 3
  IntOp $8 $8 / 10
  IntOp $9 $7 - $8
  IntOp $9 $9 / 2
  IntOp $5 $5 + $9
  System::Call 'user32::SetWindowPos(p $HWNDPARENT, p 0, i r4, i r5, i r6, i r8, i 4)'
  ; Nothing to press while files are being copied.
  ${ForEach} $1 1 3 + 1
    GetDlgItem $2 $HWNDPARENT $1
    ShowWindow $2 ${SW_HIDE}
  ${Next}
FunctionEnd

; Closes the app started from this folder. Another Koksha is not touched.
Function ${un}CloseApp
  ${For} $1 1 20
    ${IfNot} ${FileExists} "$INSTDIR\koksha.exe"
      Return
    ${EndIf}
    ClearErrors
    FileOpen $0 "$INSTDIR\koksha.exe" a
    ${IfNot} ${Errors}
      FileClose $0
      Return
    ${EndIf}
    ${If} $1 = 1
      nsExec::Exec `powershell -NoProfile -NonInteractive -Command "Get-Process koksha -ErrorAction SilentlyContinue | Where-Object { $$_.Path -eq '$INSTDIR\koksha.exe' } | Stop-Process -Force"`
      Pop $0
    ${EndIf}
    Sleep 500
  ${Next}
  MessageBox MB_OK|MB_ICONEXCLAMATION "$(BUSY)" /SD IDOK
  Abort
FunctionEnd
!macroend
!insertmacro Functions ""
!insertmacro Functions "un."

; The previous Koksha has shortcuts with the same name: they stay as they are.
Function ShortcutName
  StrCpy $SHORTCUT "Koksha"
  ${If} ${FileExists} "$LOCALAPPDATA\Programs\koksha\Koksha.exe"
    StrCpy $SHORTCUT "Koksha (new)"
  ${EndIf}
FunctionEnd

Function .onInit
  ; The folder is not a choice, so removing it later is safe.
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\space.koksha"
FunctionEnd

Function un.onInit
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\space.koksha"
FunctionEnd

Section
  DetailPrint "$(INSTALLING)"
  SetDetailsPrint none
  Call CloseApp
  SetOutPath "$INSTDIR"
  File /r "${FILES}\*.*"
  WriteUninstaller "$INSTDIR\uninstall.exe"

  Call ShortcutName
  CreateShortCut "$SMPROGRAMS\$SHORTCUT.lnk" "$INSTDIR\koksha.exe"
  ReadRegStr $0 HKCU "${UNINSTALL}" "DisplayName"
  ${If} $0 == ""
    ; Only the first time: a person may have deleted it from the desktop.
    CreateShortCut "$DESKTOP\$SHORTCUT.lnk" "$INSTDIR\koksha.exe"
  ${EndIf}

  ; Windows remembers the pictures of shortcuts: they are to be read anew.
  System::Call 'shell32::SHChangeNotify(i 0x08000000, i 0x3000, p 0, p 0)'

  ${GetSize} "$INSTDIR" "/S=0K" $1 $2 $3
  WriteRegStr HKCU "${UNINSTALL}" "DisplayName" "$SHORTCUT"
  WriteRegStr HKCU "${UNINSTALL}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNINSTALL}" "DisplayIcon" "$INSTDIR\koksha.exe"
  WriteRegStr HKCU "${UNINSTALL}" "Publisher" "Koksha"
  WriteRegStr HKCU "${UNINSTALL}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${UNINSTALL}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNINSTALL}" "EstimatedSize" $1
  WriteRegDWORD HKCU "${UNINSTALL}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTALL}" "NoRepair" 1
SectionEnd

Function .onInstSuccess
  ${IfNot} ${Silent}
    Exec '"$INSTDIR\koksha.exe"'
  ${EndIf}
FunctionEnd

Section un.Koksha
  DetailPrint "$(REMOVING)"
  SetDetailsPrint none
  Call un.CloseApp
  ReadRegStr $SHORTCUT HKCU "${UNINSTALL}" "DisplayName"
  ${If} $SHORTCUT != ""
    Delete "$SMPROGRAMS\$SHORTCUT.lnk"
    Delete "$DESKTOP\$SHORTCUT.lnk"
  ${EndIf}
  ; Autostart and links, if they lead here.
  ReadRegStr $0 HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "koksha"
  StrLen $2 "$INSTDIR"
  StrCpy $3 $0 $2 1
  ${If} $3 == "$INSTDIR"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "koksha"
  ${EndIf}
  ReadRegStr $0 HKCU "Software\Classes\koksha\shell\open\command" ""
  StrCpy $3 $0 $2 1
  ${If} $3 == "$INSTDIR"
    DeleteRegKey HKCU "Software\Classes\koksha"
  ${EndIf}
  DeleteRegKey HKCU "${UNINSTALL}"
  SetOutPath "$TEMP"
  RMDir /r "$INSTDIR"
SectionEnd
