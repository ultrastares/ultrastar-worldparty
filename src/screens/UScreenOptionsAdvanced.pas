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

unit UScreenOptionsAdvanced;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UCommon,
  sdl2,
  UMenu,
  UDisplay,
  UMusic,
  UFiles,
  UIni,
  ULanguage,
  Upath,
  UDatabase;

type
  TScreenOptionsAdvanced = class(TMenu)
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
    private
      procedure RestoreDefaultConfig;
      procedure RestoreScores;
      class procedure HandleRestoreConfirmation(Value: boolean; Data: Pointer); static;
      class procedure HandleRestoreScoresConfirmation(Value: boolean; Data: Pointer); static;
  end;

implementation

uses
  UGraphic,
  UUnicodeUtils,
  SysUtils,
  UPathUtils,
  ULog,
  UPlatform,
  Classes;

function TScreenOptionsAdvanced.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE :
        begin
          UIni.Ini.Save;
          AudioPlayback.PlaySound(SoundLib.Back);
          FadeTo(@ScreenOptions);
        end;
      SDLK_RETURN:
        case Self.InteractionName of
          'ButtonRestoreConfig': Self.RestoreDefaultConfig();
          'ButtonRestoreScores': Self.RestoreScores();
          'ButtonExit': Self.ParseInput(SDLK_ESCAPE, 0, true);
        end;
      SDLK_DOWN:
        InteractNext;
      SDLK_UP :
        InteractPrev;
      SDLK_LEFT, SDLK_RIGHT:
        Self.ChangeSelect(PressedKey = SDLK_RIGHT);
    end;
  end;
end;

constructor TScreenOptionsAdvanced.Create;
begin
  inherited Create;

  Self.LoadScreen('OptionsAdvanced');
  Self.BindSelect('SelectDebug', UIni.Ini.Debug, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectOscilloscope', UIni.Ini.Oscilloscope, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectSlideOnSongClick', UIni.Ini.OnSongClick, UIni.IOnSongClick, 'OPTION_VALUE_');
  Self.BindSelect('SelectAskBeforeExit', UIni.Ini.AskBeforeExit, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectPartyPopup', UIni.Ini.PartyPopup, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectTopScores', UIni.Ini.TopScores, UIni.ITopScores, 'OPTION_VALUE_');
  Self.BindSelect('SelectSingTimebarMode', UIni.Ini.SingTimebarMode, UIni.ISingTimebarMode, 'OPTION_VALUE_');
  Self.BindSelect('SelectCheckUpdates', UIni.Ini.CheckUpdates, UIni.Switch, 'OPTION_VALUE_');
end;

procedure TScreenOptionsAdvanced.OnShow;
begin
  inherited;

  Interaction := 0;
end;

class procedure TScreenOptionsAdvanced.HandleRestoreConfirmation(Value: boolean; Data: Pointer);
var
  ConfigPath: IPath;
begin
  if Value then // User confirmed
  begin
    ConfigPath := GetConfigFileName();
    
    try
      // Delete the configuration file
      if ConfigPath.IsFile() then
      begin
        if not DeleteFile(ConfigPath.ToNative()) then
        begin
          ScreenPopupError.ShowPopup(Language.Translate('SING_OPTIONS_ADVANCED_ERROR_DELETING_CONFIG'));
          Log.LogError('Could not delete config file: ' + ConfigPath.ToNative());
          Exit;
        end;
      end;
      
      // Reset configuration
      Ini.Free;
      Ini := TIni.Create();

      // Restart the application
      try
        Platform.RestartApplication;
      except
        on E: Exception do
        begin
          Log.LogError('Failed to restart application: ' + E.Message);
          Halt; // Fallback if RestartApplication fails
        end;
      end;
    except
      on E: Exception do
      begin
        ScreenPopupError.ShowPopup(Language.Translate('SING_OPTIONS_ADVANCED_ERROR_RESTORING_CONFIG'));
        Log.LogError('Error restoring config: ' + E.Message);
      end;
    end;
  end;
end;

class procedure TScreenOptionsAdvanced.HandleRestoreScoresConfirmation(Value: boolean; Data: Pointer);
var
  ScoresPath: IPath;
  RetryCount: Integer;
  Deleted: Boolean;
begin
  if Value then // User confirmed
  begin
    ScoresPath := GetDatabaseFileName();
    
    try
      if ScoresPath.IsFile() then
      begin
        // Close the database if it is open
        if Assigned(UDatabase.DataBase) then
         begin
          UDatabase.DataBase.Free;
          UDatabase.DataBase := nil;
         end;
          
        // Attempt to delete with multiple retries
        RetryCount := 0;
        Deleted := False;
        while (RetryCount < 5) and not Deleted do
        begin
          if DeleteFile(ScoresPath.ToNative()) then
            Deleted := True
          else
          begin
            Inc(RetryCount);
            Sleep(200); // Short pause between attempts
          end;
        end;
        
        if not Deleted then
        begin
          ScreenPopupError.ShowPopup(Language.Translate('SING_OPTIONS_ADVANCED_ERROR_DELETING_SCORES'));
          Log.LogError('Could not delete scores file after multiple attempts: ' + ScoresPath.ToNative());
          Exit;
        end;
      end;

      // Restart the application
      try
        Platform.RestartApplication;
      except
        on E: Exception do
        begin
          Log.LogError('Failed to restart application: ' + E.Message);
          Halt;
        end;
      end;
    except
      on E: Exception do
      begin
        ScreenPopupError.ShowPopup(Language.Translate('SING_OPTIONS_ADVANCED_ERROR_RESTORING_SCORES'));
        Log.LogError('Error restoring scores: ' + E.Message);
      end;
    end;
  end;
end;

procedure TScreenOptionsAdvanced.RestoreDefaultConfig;
begin
  // Show confirmation popup first
  ScreenPopupCheck.ShowPopup(
    Language.Translate('SING_OPTIONS_ADVANCED_RESTORE_CONFIG_CONFIRMATION'),
    @HandleRestoreConfirmation,
    nil,
    false
  );
end;

procedure TScreenOptionsAdvanced.RestoreScores;
begin
  // Show confirmation popup first
  ScreenPopupCheck.ShowPopup(
    Language.Translate('SING_OPTIONS_ADVANCED_RESTORE_SCORES_CONFIRMATION'),
    @HandleRestoreScoresConfirmation,
    nil,
    false
  );
end;

end.