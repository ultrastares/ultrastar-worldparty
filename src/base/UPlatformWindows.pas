{*
    UltraStar WorldParty - Karaoke Game

	UltraStar WorldParty is the legal property of its developers,
	whose names	are too numerous to list here. Please refer to the
	COPYRIGHT file distributed with this source distribution.

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program. Check "LICENSE" file. If not, see
	<http://www.gnu.org/licenses/>.
 *}

unit UPlatformWindows;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

// turn off messages for platform specific symbols
{$WARN SYMBOL_PLATFORM OFF}

uses
  Windows,
  Classes,
  UPlatform,
  UPath,
  ShellAPI;

type
  TPlatformWindows = class(TPlatform)
    private
      UseLocalDirs: boolean;

      function GetSpecialPath(CSIDL: integer): IPath;
      procedure DetectLocalExecution();
      procedure Download(const Url: string; Output: TStream; Progress: TDownloadProgress);
      procedure RestartApplication;
    public
      procedure Init; override;
      function TerminateIfAlreadyRunning(var WndTitle: String): Boolean; override;
      function DownloadText(const Url: string): string; override;
      function DownloadInstaller(const Url: string; Progress: TDownloadProgress): IPath; override;
      function RunInstaller(const Installer: IPath; const LanguageCode: string): boolean; override;
      procedure OpenUrl(const Url: string); override;

      function GetLogPath: IPath; override;
      function GetGameSharedPath: IPath; override;
      function GetGameUserPath: IPath; override;
  end;

  function GetConsoleWindow: THandle; stdcall; external kernel32 name 'GetConsoleWindow';
  function HasConsole: Boolean;

implementation

uses
  SysUtils,
  ShlObj,
  UConfig,
  WinInet;

procedure TPlatformWindows.Init;
begin
  inherited Init();
  DetectLocalExecution();
end;

//------------------------------
//Start more than One Time Prevention
//------------------------------
function TPlatformWindows.TerminateIfAlreadyRunning(var WndTitle: String): Boolean;
var
  hWnd: THandle;
  I: Integer;
begin
    Result := false;
    hWnd:= FindWindow(nil, PChar(WndTitle));
    //Programm already started
    if (hWnd <> 0) then
    begin
      I := Messagebox(0, PChar('Another Instance of Ultrastar is already running. Continue ?'), PChar(WndTitle), MB_ICONWARNING or MB_YESNO);
      if (I = IDYes) then
      begin
        I := 1;
        repeat
          Inc(I);
          hWnd := FindWindow(nil, PChar(WndTitle + ' Instance ' + InttoStr(I)));
        until (hWnd = 0);
        WndTitle := WndTitle + ' Instance ' + InttoStr(I);
      end
      else
        Result := true;
    end;
end;

(**
 * Returns the path of a special folder.
 *
 * Some Folder IDs:
 * CSIDL_APPDATA       (e.g. C:\Documents and Settings\username\Application Data)
 * CSIDL_LOCAL_APPDATA (e.g. C:\Documents and Settings\username\Local Settings\Application Data)
 * CSIDL_PROFILE       (e.g. C:\Documents and Settings\username)
 * CSIDL_PERSONAL      (e.g. C:\Documents and Settings\username\My Documents)
 * CSIDL_MYMUSIC       (e.g. C:\Documents and Settings\username\My Documents\My Music)
 *)
function TPlatformWindows.GetSpecialPath(CSIDL: integer): IPath;
var
  Buffer: array [0..MAX_PATH-1] of WideChar;
begin
  if (SHGetSpecialFolderPathW(0, @Buffer, CSIDL, false)) then
    Result := Path(Buffer)
  else
    Result := PATH_NONE;
end;

{**
 * Detects whether the was executed locally or globally.
 * - Local mode:
 *   - Condition:
 *     - config.ini is writable or creatable in the directory of the executable.
 *   - Examples:
 *     - The USDX zip-archive has been unpacked to a directory with write.
 *       permissions
 *     - XP: USDX was installed to %ProgramFiles% and the user is an admin.
 *     - USDX is started from an external HD- or flash-drive
 *   - Behavior:
 *     Config files like config.ini or score db reside in the directory of the
 *     executable. This is useful to enable windows users to have a portable
 *     installation e.g. on an external hdd.
 *     This is also the default behaviour of usdx prior to version 1.1
 * - Global mode:
 *   - Condition:
 *     - config.ini is not writable.
 *   - Examples:
 *     - Vista/7: USDX was installed to %ProgramFiles%.
 *     - XP: USDX was installed to %ProgramFiles% and the user is not an admin.
 *     - USDX is started from CD
 *   - Behavior:
 *     - The config files are in a separate folder (e.g. %APPDATA%\WorldParty)
 *
 * On windows, resources (themes, language-files)
 * reside in the directory of the executable in any case
 *
 * Sets UseLocalDirs to true if the game is executed locally, false otherwise.
 *}
procedure TPlatformWindows.DetectLocalExecution();
var
  LocalDir, ConfigIni: IPath;
  Handle: TFileHandle;
begin
  LocalDir := GetExecutionDir();
  ConfigIni := LocalDir.Append('config.ini');

  // check if config.ini is writable or creatable, if so use local dirs
  UseLocalDirs := false;
  if (ConfigIni.Exists()) then
  begin
    // do not use a read-only config file
    if (not ConfigIni.IsReadOnly()) then
    begin
      // Just open the file in read-write mode to be sure that we have access
      // rights for it.
      // Note: Do not use IsReadOnly() as it does not check file privileges, so
      // a non-read-only file might not be writable for us.
      Handle := ConfigIni.Open(fmOpenReadWrite);
      if Handle <> INVALID_HANDLE_VALUE then
      begin
        FileClose(Handle);
        UseLocalDirs := true;
      end;
    end;
  end
  else // config.ini does not exist
  begin
    // try to create config.ini
    Handle := ConfigIni.CreateFile();
    if Handle <> INVALID_HANDLE_VALUE then
    begin
      FileClose(Handle);
      UseLocalDirs := true;
    end;
  end;
end;

procedure TPlatformWindows.RestartApplication;
begin
  ShellExecute(0, nil, PChar(ParamStr(0)), nil, nil, SW_SHOWNORMAL);
  Halt;
end;

{ Raises an exception if the download can't be completed or the progress function cancels it }
procedure TPlatformWindows.Download(const Url: string; Output: TStream; Progress: TDownloadProgress);
const
  TIMEOUT: DWORD = 15000; //milliseconds
var
  Session, Request: HINTERNET;
  Buffer: array [0..65535] of byte;
  BytesRead, Index, Size, Status: DWORD;
begin
  Request := nil;
  Session := WinInet.InternetOpenA(PAnsiChar(USWP_STRING), INTERNET_OPEN_TYPE_PRECONFIG, nil, nil, 0);
  try
    WinInet.InternetSetOptionA(Session, INTERNET_OPTION_CONNECT_TIMEOUT, @TIMEOUT, SizeOf(TIMEOUT));
    WinInet.InternetSetOptionA(Session, INTERNET_OPTION_RECEIVE_TIMEOUT, @TIMEOUT, SizeOf(TIMEOUT));
    Request := WinInet.InternetOpenUrlA(
      Session,
      PAnsiChar(Url),
      nil,
      0,
      INTERNET_FLAG_SECURE or INTERNET_FLAG_RELOAD or INTERNET_FLAG_NO_CACHE_WRITE or INTERNET_FLAG_NO_COOKIES or INTERNET_FLAG_NO_UI,
      0
    );
    if Request = nil then
      raise Exception.CreateFmt('connection error %d with %s', [Windows.GetLastError(), Url]);

    Index := 0;
    Size := SizeOf(Status);
    Status := 0;
    WinInet.HttpQueryInfoA(Request, HTTP_QUERY_STATUS_CODE or HTTP_QUERY_FLAG_NUMBER, @Status, Size, Index);
    if Status <> HTTP_STATUS_OK then
      raise Exception.CreateFmt('HTTP status %d with %s', [Status, Url]);

    repeat
      BytesRead := 0;
      if not WinInet.InternetReadFile(Request, @Buffer, SizeOf(Buffer), BytesRead) then
        raise Exception.CreateFmt('read error %d with %s', [Windows.GetLastError(), Url]);

      Output.WriteBuffer(Buffer, BytesRead);
      if Assigned(Progress) and (not Progress(Output.Position)) then
        raise Exception.Create('download cancelled');
    until BytesRead = 0;
  finally
    if Request <> nil then
      WinInet.InternetCloseHandle(Request);

    WinInet.InternetCloseHandle(Session);
  end;
end;

function TPlatformWindows.DownloadText(const Url: string): string;
var
  Output: TStringStream;
begin
  Output := TStringStream.Create('');
  try
    Self.Download(Url, Output, nil);
    Result := Output.DataString;
  finally
    Output.Free();
  end;
end;

function TPlatformWindows.DownloadInstaller(const Url: string; Progress: TDownloadProgress): IPath;
var
  Directory: array [0..MAX_PATH] of WideChar;
  Output: TStream;
begin
  if Windows.GetTempPathW(Length(Directory), @Directory) = 0 then
    raise Exception.Create('temporary directory not found');

  Result := UPath.Path(WideString(Directory)).Append(SysUtils.ExtractFileName(Url));
  Output := UPath.TBinaryFileStream.Create(Result, fmCreate);
  try
    try
      Self.Download(Url, Output, Progress);
    finally
      Output.Free();
    end;
  except
    Result.DeleteFile();
    raise;
  end;
end;

function TPlatformWindows.RunInstaller(const Installer: IPath; const LanguageCode: string): boolean;
begin
  Result := ShellAPI.ShellExecuteW(
    0,
    'open',
    PWideChar(Installer.ToWide()),
    PWideChar(UnicodeString('/UPDATE /LANGUAGE='+LanguageCode)),
    nil,
    SW_SHOWNORMAL
  ) > 32;
end;

procedure TPlatformWindows.OpenUrl(const Url: string);
begin
  ShellAPI.ShellExecute(0, 'open', PChar(Url), nil, nil, SW_SHOWNORMAL);
end;

function TPlatformWindows.GetLogPath: IPath;
begin
  Result := GetGameUserPath;
end;

function TPlatformWindows.GetGameSharedPath: IPath;
begin
  Result := GetExecutionDir();
end;

function TPlatformWindows.GetGameUserPath: IPath;
begin
  if UseLocalDirs then
    Result := GetExecutionDir()
  else
    Result := GetSpecialPath(CSIDL_APPDATA).Append('WorldParty', pdAppend);
end;

function HasConsole: Boolean;
begin
  Result := GetConsoleWindow <> 0;
end;

end.
