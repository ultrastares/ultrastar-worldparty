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
  UTexture,
  UThemes;

type
  TScreenMain = class(TMenu)
    public
      constructor Create(); override;
      function ParseInput(PressedKey: Cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      function Draw: boolean; override;
      procedure OnShow; override;
      procedure ReloadSongs(ScreenReturn: boolean = true);
      procedure SetInteraction(Num: integer); override;
      procedure SetAnimationProgress(Progress: real); override;
    private
      ReturnToSongScreenAfterLoadSongs: boolean;
      TextDescription, TextDescriptionLong, TextProgressSongs: integer;
      function CheckSongs(): boolean;
      procedure SetNormalMode();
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
  UScreenSong,
  UScreenPartyOptions,
  UScreenJukebox,
  UScreenOptions,
  UScreenRandomSong,
  UScreenStatMain,
  UScreenAbout,
  UUnicodeUtils;

const
  ITEMS_PER_ROW = 5;   // Number of buttons for row of buttons in Main menu.

function TScreenMain.ParseInput(PressedKey: Cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  Screen: PMenu;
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
          //reset
          Party.bPartyGame := false;
          if Interaction < ITEMS_PER_ROW then //all of them need the song screen
          begin
            TScreenSong.ShowAllSongs(Interaction = 1);
            UGraphic.ScreenSong.ReturnScreen := @UGraphic.ScreenSong;
          end;
          Screen := nil;
          case Interaction of
            0, 1: //solo, with the song menu of the options or with all songs
            begin
              if Self.CheckSongs() then
              begin
                Self.SetNormalMode();
                Screen := @UGraphic.ScreenSong;
              end;
            end;
            2: //random song
            begin
              if Self.CheckSongs() then
              begin
                if not Assigned(UGraphic.ScreenRandomSong) then //load the screens only the first time
                  UGraphic.ScreenRandomSong := TScreenRandomSong.Create();

                Self.SetNormalMode();
                Screen := @UGraphic.ScreenRandomSong;
              end;
            end;
            3: //party
            begin
              if Self.CheckSongs() then
              begin
                if not Assigned(UGraphic.ScreenPartyOptions) then //load the screens only the first time
                  UGraphic.ScreenPartyOptions := TScreenPartyOptions.Create();

                Party.bPartyGame := true;
                Screen := @UGraphic.ScreenPartyOptions;
              end
            end;
            4: //jukebox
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
            5: //about
            begin
              if not Assigned(UGraphic.ScreenAbout) then //load the screens only the first time
                UGraphic.ScreenAbout := TScreenAbout.Create();

              Screen := @UGraphic.ScreenAbout;
            end;
            6: //stats
            begin
              if not Assigned(UGraphic.ScreenStatMain) then //load the screens only the first time
                UGraphic.ScreenStatMain := TScreenStatMain.Create();

              if Self.CheckSongs() then
                Screen := @UGraphic.ScreenStatMain;
            end;
            7: //options
            begin
              if not Assigned(UGraphic.ScreenOptions) then //load the screens only the first time
                UGraphic.ScreenOptions := TScreenOptions.Create();

              Screen := @UGraphic.ScreenOptions;
            end;
            8: //exit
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
{**
 * Attention ^^:
 * New Creation Order needed because of LoadFromTheme
 * and Button Collections.
 * At First Custom Texts and Statics
 * Then LoadFromTheme
 * after LoadFromTheme the Buttons and Selects
 *}
  TextDescription := AddText(Theme.Main.TextDescription);
  TextDescriptionLong := AddText(Theme.Main.TextDescriptionLong);
  TextProgressSongs := AddText(Theme.Main.ProgressSongsText);

  LoadFromTheme(Theme.Main);

  AddButton(Theme.Main.ButtonSolo);
  Self.AddButton(UThemes.Theme.Main.ButtonAllSongs);
  Self.AddButton(UThemes.Theme.Main.ButtonRandomSong);
  AddButton(Theme.Main.ButtonMulti);
  AddButton(Theme.Main.ButtonJukebox);

  AddButton(Theme.Main.ButtonAbout);
  AddButton(Theme.Main.ButtonStat);
  AddButton(Theme.Main.ButtonOptions);
  AddButton(Theme.Main.ButtonExit);

  Interaction := 0;
  Self.ReturnToSongScreenAfterLoadSongs := false;
end;

function TScreenMain.Draw: boolean;
var
  ProgressSong: TProgressSong;
begin
  inherited Draw;
  Result := true;
  ProgressSong := USongs.Songs.GetLoadProgress();
  if not ProgressSong.Finished then //while song loading show progress
    Self.Text[Self.TextProgressSongs].Text := ProgressSong.Folder+': '+IntToStr(ProgressSong.Total)+'\n\n'+ProgressSong.FolderProcessed
  else if not Self.Text[Self.TextDescriptionLong].Visible then //after finish song loading, return to normal mode and close popup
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
    Self.Text[Self.TextDescriptionLong].Visible := true;
    Self.Text[Self.TextProgressSongs].Visible := false;
    if ProgressSong.Total > 0 then
      UGraphic.ScreenPopupError.Visible := false;
  end;
end;

procedure TScreenMain.OnShow;
begin
  inherited;
  Self.Text[Self.TextProgressSongs].Visible := true;
  Self.Text[Self.TextDescriptionLong].Visible := false;
  SoundLib.StartBgMusic;

 {**
  * Clean up TPartyGame here
  * at the moment there is no better place for this
  *}
  Party.Clear;

end;

procedure TScreenMain.SetInteraction(Num: integer);
begin
  inherited SetInteraction(Num);
  Text[TextDescription].Text     := Theme.Main.Description[Interaction];
  Text[TextDescriptionLong].Text := Theme.Main.DescriptionLong[Interaction];
end;

procedure TScreenMain.SetAnimationProgress(Progress: real);
begin
  Statics[0].Texture.ScaleW := Progress;
  Statics[0].Texture.ScaleH := Progress;
end;

{ Restore the players options after a party }
procedure TScreenMain.SetNormalMode();
var
  I: integer;
begin
  if UGraphic.ScreenSong.Mode <> smNormal then
  begin
    UGraphic.ScreenSong.Mode := smNormal;
    for I := 0 to UIni.IMaxPlayerCount - 1 do
      UIni.Ini.SingColor[I] := UIni.Ini.PlayerColor[I];
    UNote.PlayersPlay := StrToInt(UIni.IPlayers[UIni.Ini.Players]); //scores screen is created with this number of players
    UAvatars.GetAvatarsList().LoadConfig();
  end;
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
