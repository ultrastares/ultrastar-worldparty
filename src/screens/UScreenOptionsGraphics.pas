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


unit UScreenOptionsGraphics;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UMenu,
  sdl2,
  UDisplay,
  UMusic,
  UFiles,
  UIni;

type
  TScreenOptionsGraphics = class(TMenu)
    private
      ResolutionEmpty:     integer; // not used, only to prevent changing original by-ref passed variable

      OldWindowMode:       integer;
      procedure UpdateWindowMode;
      procedure UpdateResolution;

    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure OnHide; override;
      procedure OnWindowResized; override;
  end;

implementation

uses
  UGraphic,
  UUnicodeUtils,
  SysUtils;

function TScreenOptionsGraphics.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE:
        Self.FadeTo(@UGraphic.ScreenOptions, UMusic.SoundLib.Back);
      SDLK_RETURN:
        if Self.IsSelected('ButtonExit') then
          Self.FadeTo(@UGraphic.ScreenOptions, UMusic.SoundLib.Back);
      SDLK_DOWN:
        InteractNext;
      SDLK_UP :
        InteractPrev;
      SDLK_LEFT, SDLK_RIGHT:
        if Self.ChangeSelect(PressedKey = SDLK_RIGHT) and Self.IsSelected('SelectFullscreen') then
          Self.UpdateResolution();
    end;
  end;
end;

constructor TScreenOptionsGraphics.Create;
begin
  inherited Create;
  Self.LoadScreen('OptionsGraphics');
  Self.BindSelect('SelectScreenFade', UIni.Ini.ScreenFade, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectEffectSing', UIni.Ini.EffectSing, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectVisualizer', UIni.Ini.VisualizerOption, UIni.IVisualizer, 'OPTION_VALUE_');
  Self.BindSelect('SelectMovieSize', UIni.Ini.MovieSize, ['HALF', 'FULL_VID', 'FULL_VID_BG'], 'OPTION_VALUE_');
  Self.BindSelect('SelectMaxFramerate', UIni.Ini.MaxFramerate, UIni.IMaxFramerate, 'OPTION_VALUE_');
  Self.UpdateWindowMode();
  Self.UpdateResolution();
end;

procedure TScreenOptionsGraphics.OnShow;
begin
  inherited;

  if CurrentWindowMode = Mode_Windowed then
    UIni.Ini.SetResolution(ScreenW, ScreenH);

  UpdateWindowMode();
  UpdateResolution();
  Interaction := 0;
end;

procedure TScreenOptionsGraphics.OnHide;
begin
  inherited;
  UIni.Ini.ClearCustomResolutions();
  UIni.Ini.Save();
  if Self.OldWindowMode <> UIni.Ini.FullScreen then
    UGraphic.UpdateVideoMode()
  else
    UGraphic.UpdateResolution();
end;

procedure TScreenOptionsGraphics.OnWindowResized;
begin
  inherited;
  UpdateWindowMode;
  if CurrentWindowMode = Mode_Windowed then
    UIni.Ini.SetResolution(ScreenW, ScreenH);

  UpdateResolution;
end;

procedure TScreenOptionsGraphics.UpdateWindowMode;
begin
  Self.BindSelect('SelectFullscreen', UIni.Ini.FullScreen, UIni.IFullScreen, 'OPTION_VALUE_');
  OldWindowMode := integer(UIni.Ini.FullScreen);
end;

procedure TScreenOptionsGraphics.UpdateResolution;
begin
  if UIni.Ini.Fullscreen = 2 then
    Self.BindSelect('SelectSlideResolution', Self.ResolutionEmpty, ['---'])
  else if UIni.Ini.Fullscreen = 1 then
    Self.BindSelect('SelectSlideResolution', UIni.Ini.ResolutionFullscreen, UIni.IResolutionFullScreen)
  else
    Self.BindSelect('SelectSlideResolution', UIni.Ini.Resolution, UIni.IResolution);
end;

end.
