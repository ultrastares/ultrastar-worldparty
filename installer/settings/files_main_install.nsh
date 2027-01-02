; ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~
; UltraStar WorldParty Installer: Main components
; ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~ ~+~

; Remove old files from previous versions


RMDir /r "$INSTDIR\Themes"
RMDir /r "$INSTDIR\Skins"
RMDir /r "$INSTDIR\Plugins"
RMDir /r "$INSTDIR\Languages"
Delete "$INSTDIR\webs\*.dll"
RMDir /r "$INSTDIR\Avatars"

; Create Directories:

CreateDirectory $INSTDIR\plugins
CreateDirectory $INSTDIR\covers
CreateDirectory $INSTDIR\songs
CreateDirectory $INSTDIR\avatars

; Create folders in appdata for current user
SetShellVarContext current
CreateDirectory $UserDataPath
CreateDirectory $UserDataPath\screenshots
CreateDirectory $UserDataPath\playlists

SetOutPath "$INSTDIR"

CreateShortCut "$INSTDIR\screenshots.lnk" "$UserDataPath\screenshots"
CreateShortCut "$INSTDIR\playlists.lnk" "$UserDataPath\playlists"
CreateShortCut "$INSTDIR\config.ini.lnk" "$ConfigIniPath"
CreateShortCut "$INSTDIR\Error.log.lnk" "$UserDataPath\Error.log"

SetShellVarContext all

; themes, languages, sounds, fonts, visuals dir

!insertmacro INSTALL_THEMES

SetOutPath "$INSTDIR"

File /r /x .svn /x .gitignore ..\game\covers
File /r /x .svn /x .gitignore ..\game\languages
File /r /x .svn /x .gitignore ..\game\sounds
File /r /x .svn /x .gitignore ..\game\fonts
File /r /x .svn /x .gitignore ..\game\resources
File /r /x .svn /x .gitignore ..\game\visuals
File /r /x .svn /x .gitignore ..\game\soundfonts
File /r /x .svn /x .gitignore ..\game\avatars
File /r /x .svn /x .gitignore ..\game\licenses

; Root dir:

File ..\game\*.dll
File ..\game\Readme.txt
File ..\game\WorldParty.exe
File ..\game\WorldPartyDebug.exe

; Webs dir, only the DLLs because the game also saves there the scores of the user:

SetOutPath "$INSTDIR\webs"
File ..\game\webs\*.dll

; Covers dir:

SetOutPath "$INSTDIR\covers"

IfFileExists $INSTDIR\covers\covers.ini +2 0
File ..\game\covers\covers.ini
File "..\game\covers\*.*"

; Plugins dir:

SetOutPath "$INSTDIR\plugins\"
File "..\game\plugins\*.*"

;SetOutPath "$INSTDIR"
