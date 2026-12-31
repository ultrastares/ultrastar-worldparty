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


unit UScreenOptionsGeneral;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  sdl2,
  UMenu,
  UUnicodeUtils;

type
  TScreenOptionsGeneral = class(TMenu)
    private
      Language, SongMenu, FindUnsetMedley: integer; static;
      procedure ReloadScreen();
      procedure ReloadScreens();
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
  end;

implementation

uses
  SysUtils,
  UGraphic,
  UIni,
  ULanguage,
  UMusic,
  UScreensong,
  UScreenOptions,
  USongs,
  UThemes;

function TScreenOptionsGeneral.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if PressedDown then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE :
          Self.ReloadScreens();
      SDLK_RETURN:
          if Self.IsSelected('ButtonExit') then
            Self.ReloadScreens();
      SDLK_DOWN:
        InteractNext;
      SDLK_UP :
        InteractPrev;
      SDLK_LEFT, SDLK_RIGHT:
        if Self.ChangeSelect(PressedKey = SDLK_RIGHT) and Self.IsSelected('SelectSlideLanguage') then
          Self.ReloadScreen();
    end;
  end;
end;

constructor TScreenOptionsGeneral.Create;
begin
  inherited Create;

  Self.LoadScreen('OptionsGeneral');
  Self.BindSelect('SelectSlideLanguage', UIni.Ini.Language, UIni.ILanguage);
  Self.BindSelect('SelectSongMenu', UIni.Ini.SongMenu, UIni.ISongMenuMode, 'OPTION_VALUE_');
  Self.BindSelect('SelectDuets', UIni.Ini.ShowDuets, UIni.IShowDuets, 'OPTION_VALUE_');
  Self.BindSelect('SelectTabs', UIni.Ini.Tabs, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectSlideSorting', UIni.Ini.Sorting, UIni.Ini.GetSortingNames());
  Self.BindSelect('SelectShowScores', UIni.Ini.ShowScores, UIni.IShowScores, 'OPTION_VALUE_');
  Self.BindSelect('SelectSingScores', UIni.Ini.SingScores, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectFindUnsetMedley', UIni.Ini.FindUnsetMedley, UIni.Switch, 'OPTION_VALUE_');
end;

procedure TScreenOptionsGeneral.OnShow;
begin
  inherited;
  Self.Language := UIni.Ini.Language;
  Self.SongMenu := UIni.Ini.SongMenu;
  Self.FindUnsetMedley := UIni.Ini.FindUnsetMedley;
  Self.Interaction := 0;
end;

// Reload all screens, after Language changed or screen song after songmenu, sorting or tabs changed
procedure TScreenOptionsGeneral.ReloadScreens();
begin
  UIni.Ini.Save();
  if (Self.SongMenu <> UIni.Ini.SongMenu) then
  begin
    UThemes.Theme.ThemeSongLoad();
    if USongs.Songs.GetLoadProgress().Finished then
    begin
      FreeAndNil(UGraphic.ScreenSong);
      UGraphic.ScreenSong := TScreenSong.Create();
    end;
  end;
  if Self.Language <> UIni.Ini.Language then
  begin
    ULanguage.Language.ChangeLanguage(UIni.ILanguage[Ini.Language]);
    UGraphic.UnLoadScreens();
    UThemes.Theme.LoadTheme(UIni.Ini.Theme, UIni.Ini.Color);
    UGraphic.LoadScreens();
    UGraphic.ScreenOptions := TScreenOptions.Create();
    UGraphic.ScreenOptionsGeneral := TScreenOptionsGeneral.Create();
  end;
  if Self.FindUnsetMedley <> UIni.Ini.FindUnsetMedley then //medleys are calculated when songs are parsed
    UGraphic.ScreenMain.ReloadSongs(false);
  AudioPlayback.PlaySound(SoundLib.Back);
  FadeTo(@ScreenOptions);
end;

procedure TScreenOptionsGeneral.ReloadScreen();
begin
  ULanguage.Language.ChangeLanguage(ILanguage[UIni.Ini.Language]);
  FreeAndNil(UGraphic.ScreenOptionsGeneral);
  UGraphic.ScreenOptionsGeneral := TScreenOptionsGeneral.Create();
  UGraphic.ScreenOptionsGeneral.Background.OnShow();
end;

end.
