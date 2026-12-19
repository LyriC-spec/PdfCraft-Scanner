Unicode true
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
!include "WordFunc.nsh"

Name "PdfCraft Scanner"
OutFile "@OUTFILE@"
InstallDir "$LOCALAPPDATA\Programs\PdfCraftScanner"
RequestExecutionLevel user
SetCompressor /SOLID zlib
CRCCheck on
VIProductVersion "@VERSION@"
VIAddVersionKey /LANG=1031 "ProductName" "PdfCraft Scanner"
VIAddVersionKey /LANG=1031 "FileDescription" "Lokales Setup mit TWAIN- und WIA-Erweiterung"
VIAddVersionKey /LANG=1031 "FileVersion" "@VERSION@"
VIAddVersionKey /LANG=1031 "LegalCopyright" "PdfCraft contributors; lokale Scanner-Erweiterung"
Icon "@ICON@"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TEXT "Dieses Setup installiert PdfCraft 0.23.2 mit Scanner-Erweiterung für dein Windows-Benutzerkonto.$\r$\n$\r$\nDie Anwendung heißt im Startmenü PdfCraft Scanner. Signierte Scanner-Updates werden unter Hilfe > Nach Updates suchen angeboten.$\r$\n$\r$\nBitte schließe PdfCraft vor der Installation."
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "payload/LICENSE-MIT"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TEXT "PdfCraft Scanner wurde installiert.$\r$\n$\r$\nStarte es über den neuen Startmenüeintrag PdfCraft Scanner.$\r$\n$\r$\nFür PDF-Doppelklick: In Windows unter Standard-Apps PdfCraft Scanner auswählen. Alte Taskleisten-Verknüpfungen bitte lösen und den neuen Eintrag anheften."
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "German"

!define APPKEY "Software\PdfCraftScanner"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\PdfCraftScanner"
!define PROGID "PdfCraftScanner.Document"
!define OWNER "PdfCraft-Scanner-local-v1"

!macro CheckNotRunning FILE
  IfFileExists "$INSTDIR\${FILE}" 0 +7
    ClearErrors
    FileOpen $0 "$INSTDIR\${FILE}" a
    IfErrors 0 +3
      MessageBox MB_OK|MB_ICONSTOP "Bitte PdfCraft Scanner und alle Scanvorgänge schließen und das Setup erneut starten." /SD IDOK
      Abort
    FileClose $0
!macroend

Function .onInit
  SetShellVarContext current
  SetRegView 64
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\PdfCraftScanner"
  ${IfNot} ${RunningX64}
    MessageBox MB_OK|MB_ICONSTOP "Dieses Setup benötigt Windows x64." /SD IDOK
    Abort
  ${EndIf}
  IfFileExists "$INSTDIR\scanner-install.id" existing
  IfFileExists "$INSTDIR\*.*" conflict done
existing:
  FileOpen $0 "$INSTDIR\scanner-install.id" r
  FileRead $0 $1
  FileClose $0
  StrCmp $1 "${OWNER}" done conflict
conflict:
  MessageBox MB_OK|MB_ICONSTOP "Der Zielordner enthält eine andere Installation. Er wird nicht überschrieben: $INSTDIR" /SD IDOK
  Abort
done:
  ReadRegStr $0 HKCU "${UNKEY}" "DisplayVersion"
  ${If} $0 != ""
    ${VersionCompare} $0 "@VERSION@" $1
    ${If} $1 == 1
      MessageBox MB_OK|MB_ICONSTOP "Eine neuere Ausgabe von PdfCraft Scanner ist bereits installiert." /SD IDOK
      Abort
    ${EndIf}
  ${EndIf}
FunctionEnd

Section "PdfCraft Scanner (erforderlich)" main
  SectionIn RO
  !insertmacro CheckNotRunning "pdfcraft.exe"
  !insertmacro CheckNotRunning "pdfcraft-cli.exe"
  !insertmacro CheckNotRunning "pdfcraft-twain-32.exe"
  !insertmacro CheckNotRunning "pdfcraft-twain-64.exe"
  !insertmacro CheckNotRunning "pdfcraft-scanner-updater.exe"
  SetOverwrite on
  !include "payload-install.nsh"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$SMPROGRAMS\PdfCraft Scanner"
  CreateShortcut "$SMPROGRAMS\PdfCraft Scanner\PdfCraft Scanner.lnk" "$INSTDIR\pdfcraft.exe" "--new-window --language de"
  CreateShortcut "$SMPROGRAMS\PdfCraft Scanner\Deinstallieren.lnk" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "${APPKEY}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "DisplayName" "PdfCraft Scanner"
  WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "@VERSION@"
  WriteRegStr HKCU "${UNKEY}" "Publisher" "Lokaler PdfCraft-Scanner-Build"
  WriteRegStr HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "DisplayIcon" '$\"$INSTDIR\pdfcraft.exe$\",0'
  WriteRegStr HKCU "${UNKEY}" "UninstallString" '$\"$INSTDIR\Uninstall.exe$\"'
  WriteRegStr HKCU "${UNKEY}" "QuietUninstallString" '$\"$INSTDIR\Uninstall.exe$\" /S'
  WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
  WriteRegDWORD HKCU "${UNKEY}" "EstimatedSize" 180000
  WriteRegStr HKCU "Software\Classes\${PROGID}" "" "PDF-Dokument (PdfCraft Scanner)"
  WriteRegStr HKCU "Software\Classes\${PROGID}" "FriendlyTypeName" "PdfCraft Scanner"
  WriteRegStr HKCU "Software\Classes\${PROGID}\DefaultIcon" "" '$\"$INSTDIR\pdfcraft.exe$\",-2'
  WriteRegStr HKCU "Software\Classes\${PROGID}\shell\open\command" "" '$\"$INSTDIR\pdfcraft.exe$\" --new-window $\"%1$\"'
  WriteRegStr HKCU "Software\Classes\.pdf\OpenWithProgids" "${PROGID}" ""
  WriteRegStr HKCU "${APPKEY}\Capabilities" "ApplicationName" "PdfCraft Scanner"
  WriteRegStr HKCU "${APPKEY}\Capabilities" "ApplicationDescription" "PdfCraft mit TWAIN- und WIA-Scanner-Erweiterung"
  WriteRegStr HKCU "${APPKEY}\Capabilities" "ApplicationIcon" '$\"$INSTDIR\pdfcraft.exe$\",0'
  WriteRegStr HKCU "${APPKEY}\Capabilities\FileAssociations" ".pdf" "${PROGID}"
  WriteRegStr HKCU "Software\RegisteredApplications" "PdfCraft Scanner" "${APPKEY}\Capabilities"
SectionEnd

Section "Desktop-Verknüpfung" desktop
  CreateShortcut "$DESKTOP\PdfCraft Scanner.lnk" "$INSTDIR\pdfcraft.exe" "--new-window --language de"
SectionEnd

Function un.onInit
  SetShellVarContext current
  SetRegView 64
  ; Refuse copied uninstallers: never infer a cleanup target from the registry.
  StrCmp $INSTDIR "$LOCALAPPDATA\Programs\PdfCraftScanner" 0 refuse
  ClearErrors
  FileOpen $0 "$INSTDIR\scanner-install.id" r
  IfErrors refuse
  FileRead $0 $1
  FileClose $0
  StrCmp $1 "${OWNER}" done refuse
refuse:
  MessageBox MB_OK|MB_ICONSTOP "Die Installation konnte nicht eindeutig zugeordnet werden. Es wird nichts entfernt." /SD IDOK
  Abort
done:
FunctionEnd

Section "Uninstall"
  !insertmacro CheckNotRunning "pdfcraft.exe"
  !insertmacro CheckNotRunning "pdfcraft-cli.exe"
  !insertmacro CheckNotRunning "pdfcraft-twain-32.exe"
  !insertmacro CheckNotRunning "pdfcraft-twain-64.exe"
  ClearErrors
  !include "payload-remove.nsh"
  IfErrors 0 +3
    MessageBox MB_OK|MB_ICONSTOP "Einige Programmdateien konnten nicht entfernt werden. Bitte PdfCraft schließen und die Deinstallation erneut starten." /SD IDOK
    Abort
  ; Nonempty resource directories may contain user additions. Leave those alone.
  RMDir "$INSTDIR\models"
  RMDir "$INSTDIR\licenses\craft-fonts"
  RMDir "$INSTDIR\licenses"
  DeleteRegKey HKCU "Software\Classes\${PROGID}"
  DeleteRegValue HKCU "Software\Classes\.pdf\OpenWithProgids" "${PROGID}"
  DeleteRegValue HKCU "Software\RegisteredApplications" "PdfCraft Scanner"
  DeleteRegKey HKCU "${APPKEY}"
  DeleteRegKey HKCU "${UNKEY}"
  Delete "$DESKTOP\PdfCraft Scanner.lnk"
  Delete "$SMPROGRAMS\PdfCraft Scanner\PdfCraft Scanner.lnk"
  Delete "$SMPROGRAMS\PdfCraft Scanner\Deinstallieren.lnk"
  RMDir "$SMPROGRAMS\PdfCraft Scanner"
  Delete "$INSTDIR\scanner-install.id"
  Delete "$INSTDIR\Uninstall.exe"
  ClearErrors
  RMDir "$INSTDIR"
  ; If data remains, retain the ownership marker so reinstall can reuse it.
  IfErrors 0 +4
    FileOpen $0 "$INSTDIR\scanner-install.id" w
    FileWrite $0 "${OWNER}"
    FileClose $0
  ; PdfCraftData, scans, unknown files and old installations are deliberately retained.
SectionEnd

