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


unit UScreenOptionsSound;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  sdl2,
  UDisplay,
  UFiles,
  UIni,
  ULanguage,
  UMenu,
  UMusic;

type
  TScreenOptionsSound = class(TMenu)
  public
    constructor Create; override;
    function ParseInput(PressedKey: Cardinal; CharCode: UCS4Char;
      PressedDown: boolean): boolean; override;
    procedure OnShow; override;
  end;

implementation

uses
  UGraphic,
  UUnicodeUtils,
  StrUtils,
  SysUtils;

function TScreenOptionsSound.ParseInput(PressedKey: cardinal;
  CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE:
      begin
        Ini.Save;
        AudioPlayback.PlaySound(SoundLib.Back);
        FadeTo(@ScreenOptions);
      end;
      SDLK_RETURN:
      begin
        if Self.IsSelected('ButtonExit') then
        begin
          Ini.Save;
          AudioPlayback.PlaySound(SoundLib.Back);
          FadeTo(@ScreenOptions);
        end;
      end;
      SDLK_DOWN:
        InteractNext;
      SDLK_UP:
        InteractPrev;
      SDLK_RIGHT:
      begin
        AudioPlayback.PlaySound(SoundLib.Option);
        InteractInc;
      end;
      SDLK_LEFT:
      begin
        AudioPlayback.PlaySound(SoundLib.Option);
        InteractDec;
      end;
    end;
  end;

  if Self.IsSelected('SelectBackgroundMusic') then
  begin
      SoundLib.PauseBgMusic;
      SoundLib.StartBgMusic
  end;

end;

constructor TScreenOptionsSound.Create;
var
  PreviewFading: array[0..High(UIni.IPreviewFading)] of UTF8String;
  I: integer;
begin
  inherited Create;
  Self.LoadScreen('OptionsSound');
  Self.BindSelect('SelectVoicePassthrough', UIni.Ini.VoicePassthrough, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectBackgroundMusic', UIni.Ini.MusicVolume, UIni.Percentage, 'OPTION_VALUE_');
  Self.BindSelect('SelectClickAssist', UIni.Ini.ClickAssist, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectBeatClick', UIni.Ini.BeatClick, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectSlideMusicAutoGain', UIni.Ini.MusicAutoGain, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectSlideSongVolume', UIni.Ini.SongVolume, UIni.Percentage, 'OPTION_VALUE_');
  PreviewFading[0] := ULanguage.Language.Translate('OPTION_VALUE_OFF');
  for I := 1 to High(PreviewFading) do
    PreviewFading[I] := IntToStr(I)+' '+LowerCase(ULanguage.Language.Translate(IfThen(I = 1, 'OPTION_VALUE_SEC', 'OPTION_VALUE_SECS')));

  Self.BindSelect('SelectSlidePreviewFading', UIni.Ini.PreviewFading, PreviewFading);
  Self.Interaction := 0;
end;

procedure TScreenOptionsSound.OnShow;
begin
  inherited;
  Interaction := 0;
end;

end.
