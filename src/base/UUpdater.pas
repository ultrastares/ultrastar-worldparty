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

unit UUpdater;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  Classes,
  UPath;

type
  { Gets from GitHub the last version published, in a thread to not delay the game start }
  TUpdater = class(TThread)
    private
      Error: string;
      Version: string;
    protected
      procedure Execute(); override;
    public
      class var InstallerUrl: string; //installer of the last version, empty if there isn't one for this platform
      class var InstallerSize: int64;
      constructor Create();
      function GetNewVersion(): string;
      class procedure OpenWebsite();
  end;

  { Downloads in a thread the installer found by TUpdater }
  TInstallerDownload = class(TThread)
    private
      BytesRead: int64;
      Error: string;
      Installer: IPath;
      function SetProgress(Bytes: int64): boolean;
    protected
      procedure Execute(); override;
    public
      constructor Create();
      function GetBytesRead(): int64;
      function GetError(): string;
      function GetInstaller(): IPath;
  end;

var
  Updater: TUpdater = nil; //only assigned from the start until the main screen reads the result, if the check is enabled in the options

implementation

uses
  fpjson,
  jsonparser,
  StrUtils,
  SysUtils,
  UConfig,
  ULog,
  UPlatform;

const
  LAST_RELEASE_API = 'https://api.github.com/repos/ultrastares/ultrastar-worldparty/releases/latest'; //without pre-releases
  LAST_RELEASE_WEBSITE = 'https://github.com/ultrastares/ultrastar-worldparty/releases/latest';
  INSTALLER_URL = 'https://github.com/ultrastares/ultrastar-worldparty/releases/download/';
  INSTALLER_SUFFIX = 'installer.exe';

constructor TUpdater.Create();
begin
  inherited Create(false);
  Self.FreeOnTerminate := false;
end;

{ The errors are saved to be logged later by the main thread }
procedure TUpdater.Execute();
var
  Release: TJSONData;
  {$IFDEF MSWINDOWS}
  Asset: TJSONObject;
  Assets: TJSONArray;
  I: integer;
  {$ENDIF}
begin
  try
    Release := fpjson.GetJSON(UPlatform.Platform().DownloadText(LAST_RELEASE_API));
    try
      Self.Version := (Release as TJSONObject).Get('tag_name', '');
      {$IFDEF MSWINDOWS}
      Assets := (Release as TJSONObject).Get('assets', TJSONArray(nil));
      if Assigned(Assets) then
        for I := 0 to Assets.Count - 1 do
        begin
          Asset := Assets.Objects[I];
          if
            StrUtils.EndsText(INSTALLER_SUFFIX, Asset.Get('name', ''))
            and StrUtils.StartsText(INSTALLER_URL, Asset.Get('browser_download_url', ''))
          then
          begin
            Self.InstallerUrl := Asset.Get('browser_download_url', '');
            Self.InstallerSize := Asset.Get('size', int64(0));
            Break;
          end;
        end;
      {$ENDIF}
    finally
      Release.Free();
    end;
  except
    on E: Exception do
      Self.Error := E.Message;
  end;
end;

{ Returns the last version only if it is newer than the current one, otherwise an empty string. It must be called after finish the thread }
function TUpdater.GetNewVersion(): string;
begin
  Result := '';
  if Self.Error <> '' then
    ULog.Log.LogWarn('Could not check for updates: '+Self.Error, 'TUpdater.GetNewVersion')
  else if UConfig.USWPIsOlderThan(Self.Version) then
    Result := Self.Version;
end;

class procedure TUpdater.OpenWebsite();
begin
  UPlatform.Platform().OpenUrl(LAST_RELEASE_WEBSITE);
end;

constructor TInstallerDownload.Create();
begin
  inherited Create(false);
  Self.FreeOnTerminate := false;
end;

procedure TInstallerDownload.Execute();
begin
  try
    Self.Installer := UPlatform.Platform().DownloadInstaller(TUpdater.InstallerUrl, @Self.SetProgress);
    if Self.BytesRead <> TUpdater.InstallerSize then
      Self.Error := Format('%d bytes downloaded of %d', [Self.BytesRead, TUpdater.InstallerSize]);
  except
    on E: Exception do
      Self.Error := E.Message;
  end;
end;

function TInstallerDownload.SetProgress(Bytes: int64): boolean;
begin
  Self.BytesRead := Bytes;
  Result := not Self.Terminated;
end;

function TInstallerDownload.GetBytesRead(): int64;
begin
  Result := Self.BytesRead;
end;

{ Returns an empty string if the download was right. It must be called after finish the thread, like GetInstaller }
function TInstallerDownload.GetError(): string;
begin
  Result := Self.Error;
end;

function TInstallerDownload.GetInstaller(): IPath;
begin
  Result := Self.Installer;
end;

end.
