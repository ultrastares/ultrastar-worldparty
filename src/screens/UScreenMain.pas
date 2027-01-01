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


unit UScreenMain;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  MD5,
  sdl2,
  SysUtils,
  UDisplay,
  UFiles,
  UMenu,
  UMusic,
  ULog,
  USong,
  UTexture;

type
  TScreenMain = class(TMenu)
    public
      constructor Create(); override;
      function ParseInput(PressedKey: Cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      function Draw: boolean; override;
      procedure OnShow; override;
      procedure ReloadSongs(ScreenReturn: boolean = true);
    private
      ReturnToSongScreenAfterLoadSongs: boolean;
      function CheckSongs(): boolean;
      class procedure HandleUpdateConfirmation(Value: boolean; Data: Pointer); static;
  end;

implementation

uses
  dglOpenGL,
  UAvatars,
  UGraphic,
  UNote,
  UIni,
  USongs,
  ULanguage,
  UParty,
  URecord,
  UScreenSong,
  UScreenPartyOptions,
  UScreenJukebox,
  UScreenOptions,
  UScreenOptionsMicrophones,
  UScreenPlayerSelector,
  UScreenPopup,
  UScreenStatMain,
  UScreenAbout,
  UUnicodeUtils,
  UUpdater;

const
  ITEMS_PER_ROW = 3;   // Number of buttons for row of buttons in Main menu.

function TScreenMain.ParseInput(PressedKey: Cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  Screen: PMenu;
  I: integer;
begin
  Result := true;
  if (PressedDown) then
  begin
    //check special keys
    case PressedKey of
      SDLK_ESCAPE, SDLK_BACKSPACE:
        Result := false;
      SDLK_RETURN:
        begin
          if //loaded in draw, but a fast interaction can finish here in crash
            (not Assigned(UGraphic.ScreenSong))
            and (Self.IsSelected('ButtonSolo') or Self.IsSelected('ButtonMulti') or Self.IsSelected('ButtonJukebox'))
          then
            UGraphic.ScreenSong := TScreenSong.Create();

          //reset
          Party.bPartyGame := false;
          Screen := nil;
          case Self.InteractionName of
            'ButtonSolo':
            begin
              if Self.CheckSongs() then
              begin
                if UGraphic.ScreenSong.Mode <> smNormal then
                begin
                  UGraphic.ScreenSong.Mode := smNormal;
                  for I := 0 to UIni.IMaxPlayerCount - 1 do
                    UIni.Ini.SingColor[I] := UIni.Ini.PlayerColor[I];
                  UNote.PlayersPlay := StrToInt(UIni.IPlayers[UIni.Ini.Players]); //scores screen is created with this number of players
                  UAvatars.GetAvatarsList().LoadConfig();
                end;
                Screen := @UGraphic.ScreenSong;
                if not UIni.Ini.IsPlayerSaved(0) then //choose the players before the first time
                begin
                  if not Assigned(UGraphic.ScreenPlayerSelector) then //load the screens only the first time
                    UGraphic.ScreenPlayerSelector := TScreenPlayerSelector.Create();

                  UGraphic.ScreenPlayerSelector.ReturnScreen := @UGraphic.ScreenSong;
                  Screen := @UGraphic.ScreenPlayerSelector;
                end;
                if (Length(URecord.AudioInputProcessor.DeviceList) > 0) and (not UIni.Ini.HasMicrophones()) then //and before configure a microphone
                begin
                  if not Assigned(UGraphic.ScreenOptionsMicrophones) then //load the screens only the first time
                    UGraphic.ScreenOptionsMicrophones := TScreenOptionsMicrophones.Create();

                  UGraphic.ScreenOptionsMicrophones.ReturnScreen := Screen;
                  Screen := @UGraphic.ScreenOptionsMicrophones;
                end;
              end;
            end;
            'ButtonMulti':
            begin
              if Self.CheckSongs() then
              begin
                if not Assigned(UGraphic.ScreenPartyOptions) then //load the screens only the first time
                  UGraphic.ScreenPartyOptions := TScreenPartyOptions.Create();

                Party.bPartyGame := true;
                Screen := @UGraphic.ScreenPartyOptions;
              end
            end;
            'ButtonJukebox':
            begin
              if Self.CheckSongs() then
              begin
                if not Assigned(UGraphic.ScreenJukebox) then //load the screens only the first time
                  UGraphic.ScreenJukebox := TScreenJukebox.Create();

                if UGraphic.ScreenJukebox.LoadSongs() then
                  Screen := @UGraphic.ScreenJukebox
                else
                  UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('PARTY_MODE_JUKEBOX_NO_SONGS'));
              end;
            end;
            'ButtonAbout':
            begin
              if not Assigned(UGraphic.ScreenAbout) then //load the screens only the first time
                UGraphic.ScreenAbout := TScreenAbout.Create();

              Screen := @UGraphic.ScreenAbout;
            end;
            'ButtonStats':
            begin
              if not Assigned(UGraphic.ScreenStatMain) then //load the screens only the first time
                UGraphic.ScreenStatMain := TScreenStatMain.Create();

              if Self.CheckSongs() then
                Screen := @UGraphic.ScreenStatMain;
            end;
            'ButtonOptions':
            begin
              if not Assigned(UGraphic.ScreenOptions) then //load the screens only the first time
                UGraphic.ScreenOptions := TScreenOptions.Create();

              Screen := @UGraphic.ScreenOptions;
            end;
            'ButtonExit':
              Result := false;
          end;
          if Result and Assigned(Screen) then
            Self.FadeTo(Screen, UMusic.SoundLib.Start);
        end;
      SDLK_DOWN:
        InteractMainNextRow(ITEMS_PER_ROW);
      SDLK_UP:
        InteractMainPrevRow(ITEMS_PER_ROW);
      SDLK_RIGHT:
        InteractNext;
      SDLK_LEFT:
        InteractPrev;
      SDLK_F5:
        Self.ReloadSongs(false);
    end;
  end
end;

constructor TScreenMain.Create();
begin
  inherited Create();
  Self.LoadScreen('Main');
  Self.ReturnToSongScreenAfterLoadSongs := false;
end;

function TScreenMain.Draw: boolean;
var
  ProgressSong: TProgressSong;
  Version: string;
begin
  inherited Draw;
  Result := true;
  ProgressSong := USongs.Songs.GetLoadProgress();
  if not ProgressSong.Finished then //while song loading show progress
    Self.TextByName('TextProgressSongs').Text := ProgressSong.Folder+': '+IntToStr(ProgressSong.Total)+'\n\n'+ProgressSong.FolderProcessed
  else if Self.TextByName('TextProgressSongs').Visible then //after finish song loading, return to normal mode and close popup
  begin
    if Self.ReturnToSongScreenAfterLoadSongs then
    begin
      Self.ReturnToSongScreenAfterLoadSongs := false;
      if Self.CheckSongs() then
      begin
        UDisplay.Display.AbortScreenChange();
        Self.FadeTo(@UGraphic.ScreenSong);
      end;
    end;
    Self.TextByName('TextProgressSongs').Visible := false;
    if ProgressSong.Total > 0 then
      UGraphic.ScreenPopupError.Visible := false;
  end;
  if //ask to update if there is a new version, waiting until the screen is totally visible and without other messages
    Assigned(UUpdater.Updater)
    and UUpdater.Updater.Finished
    and (UDisplay.Display.CurrentScreen = @UGraphic.ScreenMain)
    and (not Assigned(UDisplay.Display.NextScreen))
    and (not UGraphic.ScreenPopupCheck.Visible)
    and (not UGraphic.ScreenPopupError.Visible)
    and (not UGraphic.ScreenPopupInfo.Visible)
  then
  begin
    Version := UUpdater.Updater.GetNewVersion();
    FreeAndNil(UUpdater.Updater);
    if Version <> '' then
      UGraphic.ScreenPopupCheck.ShowPopup(
        Format(ULanguage.Language.Translate('MSG_UPDATE_AVAILABLE'), [Version]),
        @HandleUpdateConfirmation,
        nil
      );
  end;
end;

procedure TScreenMain.OnShow;
begin
  inherited;
  Self.TextByName('TextProgressSongs').Visible := true;
  SoundLib.StartBgMusic;

 {**
  * Clean up TPartyGame here
  * at the moment there is no better place for this
  *}
  Party.Clear;

end;

function TScreenMain.CheckSongs(): boolean;
begin
  Result := false;
  if not USongs.Songs.GetLoadProgress().Finished then
    UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('ERROR_LOADING_SONGS'))
  else if USongs.Songs.SongList.Count = 0 then
    UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('ERROR_NO_SONGS'))
  else
    Result := true;
end;

class procedure TScreenMain.HandleUpdateConfirmation(Value: boolean; Data: Pointer);
begin
  if not Value then
    Exit;

  if UUpdater.TUpdater.InstallerUrl = '' then
    UUpdater.TUpdater.OpenWebsite()
  else
  begin
    if not Assigned(UGraphic.ScreenPopupUpdate) then
      UGraphic.ScreenPopupUpdate := TScreenPopupUpdate.Create();

    UGraphic.ScreenPopupUpdate.ShowPopup();
  end;
end;

procedure TScreenMain.ReloadSongs(ScreenReturn: boolean = true);
begin
  if USongs.Songs.GetLoadProgress().Finished then
  begin
    UIni.Ini.Load();
    UNote.CurrentSong := nil;
    FreeAndNil(USongs.CatSongs); //before songs because it checks them to free the categories
    FreeAndNil(USongs.Songs);
    USongs.CatSongs := TCatSongs.Create();
    USongs.Songs := TSongs.Create();
    Self.ReturnToSongScreenAfterLoadSongs := ScreenReturn;
  end
  else
    UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('ERROR_LOADING_SONGS'))
end;

end.
