; Instalator gry na Windows. Budowanie: makensis instalator.nsi
; Instaluje tylko dla bieżącego użytkownika, więc nie prosi o hasło administratora.
Unicode true
SetCompressor /SOLID lzma
!include "MUI2.nsh"
!include "x64.nsh"
!include "WinVer.nsh"
!include "FileFunc.nsh"

!define NAZWA "Kosmiczne UFO"
!define PLIK "KosmiczneUFO.exe"
!define WERSJA "0.4.0"
!define REJESTR "Software\Microsoft\Windows\CurrentVersion\Uninstall\KosmiczneUFO"

Name "${NAZWA}"
OutFile "..\build\KosmiczneUFO_Instalator.exe"
InstallDir "$LOCALAPPDATA\Programs\Kosmiczne UFO"
InstallDirRegKey HKCU "${REJESTR}" "InstallLocation"
RequestExecutionLevel user
ManifestDPIAware true
BrandingText "${NAZWA} ${WERSJA}"

VIProductVersion "${WERSJA}.0"
VIAddVersionKey "ProductName" "${NAZWA}"
VIAddVersionKey "FileDescription" "Instalator gry ${NAZWA}"
VIAddVersionKey "FileVersion" "${WERSJA}"
VIAddVersionKey "ProductVersion" "${WERSJA}"
VIAddVersionKey "LegalCopyright" ""

!define MUI_ICON "ikona.ico"
!define MUI_UNICON "ikona.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "bok.bmp"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\${PLIK}"
!define MUI_FINISHPAGE_RUN_TEXT "Uruchom grę"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Polish"

Function .onInit
	${IfNot} ${RunningX64}
	${OrIfNot} ${AtLeastWin10}
		MessageBox MB_ICONSTOP "Gra wymaga 64-bitowego Windows 10 lub nowszego." /SD IDOK
		Abort
	${EndIf}
FunctionEnd

Section "Gra"
	SetOutPath "$INSTDIR"
	File "..\build\windows\${PLIK}"
	WriteUninstaller "$INSTDIR\Odinstaluj.exe"
	CreateShortcut "$DESKTOP\${NAZWA}.lnk" "$INSTDIR\${PLIK}"
	CreateShortcut "$SMPROGRAMS\${NAZWA}.lnk" "$INSTDIR\${PLIK}"

	WriteRegStr HKCU "${REJESTR}" "DisplayName" "${NAZWA}"
	WriteRegStr HKCU "${REJESTR}" "DisplayVersion" "${WERSJA}"
	WriteRegStr HKCU "${REJESTR}" "DisplayIcon" "$INSTDIR\${PLIK}"
	WriteRegStr HKCU "${REJESTR}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKCU "${REJESTR}" "UninstallString" '"$INSTDIR\Odinstaluj.exe"'
	WriteRegStr HKCU "${REJESTR}" "QuietUninstallString" '"$INSTDIR\Odinstaluj.exe" /S'
	WriteRegDWORD HKCU "${REJESTR}" "NoModify" 1
	WriteRegDWORD HKCU "${REJESTR}" "NoRepair" 1
	${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
	WriteRegDWORD HKCU "${REJESTR}" "EstimatedSize" $0
SectionEnd

; Usuwa tylko to, co instalator sam dodał. Folder znika, jeśli jest pusty.
Section "Uninstall"
	Delete "$INSTDIR\${PLIK}"
	Delete "$INSTDIR\Odinstaluj.exe"
	RMDir "$INSTDIR"
	Delete "$DESKTOP\${NAZWA}.lnk"
	Delete "$SMPROGRAMS\${NAZWA}.lnk"
	DeleteRegKey HKCU "${REJESTR}"
SectionEnd
