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

unit UPlatform;

// Comment by Eddie:
// This unit defines an interface for platform specific utility functions.
// The Interface is implemented in separate files for each platform:
// UPlatformWindows, UPlatformLinux and UPlatformMacOSX.

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  Classes,
  UPath,
  {$IFDEF WINDOWS}
  Windows, ShellAPI,
  {$ENDIF}
  {$IFDEF LINUX}
  BaseUnix,
  {$ENDIF}
  SysUtils;

type
  TDownloadProgress = function(BytesRead: int64): boolean of object; //it returns false to cancel the download

  TPlatform = class
    function GetExecutionDir(): IPath;
    procedure Init; virtual;

    function TerminateIfAlreadyRunning(var WndTitle: string): boolean; virtual;
    procedure Halt; virtual;
    procedure RestartApplication; virtual;
    function DownloadText(const Url: string): string; virtual;
    function DownloadInstaller(const Url: string; Progress: TDownloadProgress): IPath; virtual;
    function RunInstaller(const Installer: IPath; const LanguageCode: string): boolean; virtual;
    procedure OpenUrl(const Url: string); virtual;

    function GetLogPath:        IPath; virtual; abstract;
    function GetGameSharedPath: IPath; virtual; abstract;
    function GetGameUserPath:   IPath; virtual; abstract;
  end;

  function Platform(): TPlatform;

implementation

uses
  Process,
  {$IF Defined(MSWINDOWS)}
  UPlatformWindows,
  {$ELSEIF Defined(DARWIN)}
  UPlatformMacOSX,
  {$ELSEIF Defined(UNIX)}
  UPlatformLinux,
  {$IFEND}
  ULog,
  UUnicodeUtils,
  UFilesystem;


// I modified it to use the Platform_singleton in this location (in the implementation)
// so that this variable can NOT be overwritten from anywhere else in the application.
// the accessor function platform, emulates all previous calls to work the same way.
var
  Platform_singleton: TPlatform;

function Platform: TPlatform;
begin
  Result := Platform_singleton;
end;

(**
 * Default Init() implementation
 *)
procedure TPlatform.Init;
begin
end;

(**
 * Default Halt() implementation
 *)
procedure TPlatform.Halt;
begin
  // Note: Application.terminate is NOT the same
  System.Halt;
end;

procedure TPlatform.RestartApplication;
begin
  {$IFDEF WINDOWS}
    ShellExecute(0, nil, PChar(ParamStr(0)), nil, nil, SW_SHOWNORMAL);
    System.Halt(0);
  {$ENDIF}
  {$IFDEF LINUX}
    fpSystem(ParamStr(0) + ' &');
    System.Halt(0);
  {$ENDIF}
end;

{**
 * Returns the content of an URL or raises an exception if it is not possible
 *}
function TPlatform.DownloadText(const Url: string): string;
begin
  if not Process.RunCommand('curl', ['-fsSL', '-m', '15', Url], Result) then
    raise Exception.Create('curl failed with '+Url);
end;

{**
 * Downloads a game installer to the temporary directory or raises an exception if it is not possible. Only for Windows
 *}
function TPlatform.DownloadInstaller(const Url: string; Progress: TDownloadProgress): IPath;
begin
  Result := nil;
  raise Exception.Create('there is no installer for this platform');
end;

{**
 * Runs a game installer in the language of the ISO code, the game must be closed after it. Returns false if the user rejects the permissions
 *}
function TPlatform.RunInstaller(const Installer: IPath; const LanguageCode: string): boolean;
begin
  Result := false;
end;

{**
 * Opens an URL in the default web browser
 *}
procedure TPlatform.OpenUrl(const Url: string);
var
  Browser: TProcess;
begin
  Browser := TProcess.Create(nil);
  try
    try
      Browser.Executable := {$IFDEF DARWIN}'open'{$ELSE}'xdg-open'{$ENDIF};
      Browser.Parameters.Add(Url);
      Browser.Execute();
    except
      on E: Exception do
        ULog.Log.LogError(E.Message, 'TPlatform.OpenUrl');
    end;
  finally
    Browser.Free();
  end;
end;

{**
 * Returns the directory of the executable
 *}
function TPlatform.GetExecutionDir(): IPath;
var
  ExecName, ExecDir: IPath;
begin
  ExecName := Path(ParamStr(0));
  ExecDir := ExecName.GetPath;
  Result := ExecDir.GetAbsolutePath();
end;

(**
 * Default TerminateIfAlreadyRunning() implementation
 *)
function TPlatform.TerminateIfAlreadyRunning(var WndTitle: string): boolean;
begin
  Result := false;
end;

initialization
{$IF Defined(MSWINDOWS)}
  Platform_singleton := TPlatformWindows.Create;
{$ELSEIF Defined(DARWIN)}
  Platform_singleton := TPlatformMacOSX.Create;
{$ELSEIF Defined(UNIX)}
  Platform_singleton := TPlatformLinux.Create;
{$IFEND}

finalization
  Platform_singleton.Free;

end.
