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


unit UScreenOptionsLyrics;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  sdl2,
  ULyrics,
  UMenu,
  UMenuStatic;

type
  TScreenOptionsLyrics = class(TMenu)
    protected
      Lyrics: TLyricEngine;
      SelectModeProperty, SelectFont, SelectEffect, SelectTransparency, SelectLines, SelectProperty, SelectColor, SelectMode: integer;
      ColorSample: TStatic; //only in option lyrics
      Red, Green, Blue: integer;
      SingColor: string;
      SingOutlineColor: string;
      CurrentColor: string;
      CurrentOutlineColor: string;
      NextColor: string;
      NextOutlineColor: string;
      function GetColorPosition(Colors: array of UTF8String; HexColor: string; OtherIndex: integer): integer;
      procedure SetColor(); //Change range colors and selected color for each line type and property
      procedure SetModeValues(); //Set ini values into selects for each mode
      procedure SetValues(); //Set lyric sample and slides properties
    public
      constructor Create(); override;
      function Draw(): boolean; override;
      procedure OnShow(); override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
  end;

implementation

uses
  Math,
  UCommon,
  UGraphic,
  UIni,
  ULanguage,
  UMenuSelectSlide,
  UMusic,
  UThemes,
  UUnicodeUtils;

constructor TScreenOptionsLyrics.Create();
var
  Line: TLine;
  LyricBar: TThemeLyricBar;
begin
  inherited Create();
  Self.LoadScreen('OptionsLyrics');
  Self.BindSelect('SelectMode', Self.SelectMode, ['CLASSIC', 'JUKEBOX'], 'PARTY_MODE_');
  Self.BindSelect('SelectFont', Self.SelectFont, UIni.ILyricsFont, 'OPTION_VALUE_');
  Self.BindSelect('SelectEffect', Self.SelectEffect, UIni.ILyricsEffect, 'OPTION_VALUE_');
  Self.BindSelect('SelectTransparency', Self.SelectTransparency, UIni.ILyricsAlpha);
  Self.BindSelect('SelectLines', Self.SelectLines, UIni.ILine, 'OPTION_VALUE_');
  Self.BindSelect('SelectProperty', Self.SelectProperty, UIni.IProperty, 'OPTION_VALUE_');
  Self.BindSelect('SelectR', Self.Red, UIni.IRed);
  Self.BindSelect('SelectG', Self.Green, UIni.IGreen);
  Self.BindSelect('SelectB', Self.Blue, UIni.IBlue);
  Self.ColorSample := Self.StaticByName('StaticColor');
  Self.SetModeValues();

  //add lyric lines
  UThemes.Theme.ThemeLoadLyricBar(LyricBar, 'OptionsLyricsUpperBar');
  Self.Lyrics := TLyricEngine.Create(LyricBar, -1);
  SetLength(Line.Note, 3);
  Line.Note[0].Text := 'Lor';
  Line.Note[1].Text := 'em';
  Line.Note[2].Text := ' ipsum dolor sit amet';
  Line.Note[0].Start := 0;
  Line.Note[1].Start := 10;
  Line.Note[2].Start := 20;
  Line.Note[0].Length := 10;
  Line.Note[1].Length := 10;
  Line.Note[2].Length := 40;
  Self.Lyrics.AddLine(@Line);
  SetLength(Line.Note, 1);
  Line.Note[0].Text := 'consectetur adipiscing elit';
  Line.Note[0].Start := 60;
  Self.Lyrics.AddLine(@Line);
  Self.SetValues();
end;

function TScreenOptionsLyrics.Draw(): boolean;
begin
  Result := inherited Draw();
  Self.Lyrics.Draw(11); //to see effects in the second note in slide mode too
end;

procedure TScreenOptionsLyrics.OnShow();
begin
  inherited;
  Self.Interaction := 0;
  Self.SetModeValues();
end;

function TScreenOptionsLyrics.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  SDL_ModState:  word;
  LeftPressedKey: boolean;
  HexColor: UTF8String;
  ColorValue: integer;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    SDL_ModState := SDL_GetModState and (KMOD_LSHIFT + KMOD_RSHIFT + KMOD_LCTRL + KMOD_RCTRL + KMOD_LALT  + KMOD_RALT);

    // check special keys
    case PressedKey of
      SDLK_BACKSPACE, SDLK_ESCAPE:
        begin
          UIni.Ini.Save();
          Self.FadeTo(@UGraphic.ScreenOptions, UMusic.SoundLib.Back);
        end;
      SDLK_RETURN:
        if Self.IsSelected('ButtonExit') then
          Self.ParseInput(SDLK_ESCAPE, 0, true);
      SDLK_DOWN:
        Self.InteractNext();
      SDLK_UP :
        Self.InteractPrev();
      SDLK_LEFT, SDLK_RIGHT:
        begin
          LeftPressedKey := PressedKey = SDLK_LEFT;
          if not Self.ChangeSelect(not LeftPressedKey) then
            Exit();

          case Self.InteractionName of
            'SelectMode':
              Self.SetModeValues();
            'SelectLines', 'SelectProperty': //set line type color
              Self.SetColor();
            'SelectColor':
              if Self.SelectProperty = 0 then //fill
                case Self.SelectLines of
                  0:
                    if Self.SelectColor < Length(UIni.PlayerColorHex) then
                      Self.SingColor := UIni.PlayerColorHex[Self.SelectColor];
                  1:
                    if Self.SelectColor < High(UIni.IHexGrayColor) then
                      Self.CurrentColor := UIni.IHexGrayColor[Self.SelectColor];
                  2:
                    if Self.SelectColor < High(UIni.IHexGrayColor) then
                      Self.NextColor := UIni.IHexGrayColor[Self.SelectColor];
                end
              else if Self.SelectColor < High(UIni.IHexOColor) then //outline
                case Self.SelectLines of
                  0: Self.SingOutlineColor := UIni.IHexOColor[Self.SelectColor];
                  1: Self.CurrentOutlineColor := UIni.IHexOColor[Self.SelectColor];
                  2: Self.NextOutlineColor := UIni.IHexOColor[Self.SelectColor];
                end;
            'SelectR', 'SelectG', 'SelectB': //change personalized color
              begin
                ColorValue := Self.SelectByName(Self.InteractionName).SelectedOption + IfThen(LeftPressedKey, -1, 1) * IfThen(SDL_ModState and (KMOD_LSHIFT or KMOD_RSHIFT) <> 0, 9, 1);
                if (ColorValue >= 0) and (ColorValue <= 255) then
                  Self.SelectByName(Self.InteractionName).SelectedOption := ColorValue;

                HexColor := RGBToHex(Self.Red, Self.Green, Self.Blue);
                //set color and change to known color position if possible
                if Self.SelectProperty = 0 then //fill
                  case Self.SelectLines of
                    0:
                      begin
                        Self.SingColor := HexColor;
                        Self.SelectByName('SelectColor').SelectedOption := Self.GetColorPosition(UIni.PlayerColorHex, HexColor, High(UIni.LineColor));
                      end;
                    1:
                      begin
                        Self.CurrentColor := HexColor;
                        Self.SelectByName('SelectColor').SelectedOption := Self.GetColorPosition(UIni.IHexGrayColor, HexColor, High(UIni.IHexGrayColor))
                      end;
                    2:
                      begin
                        Self.NextColor := HexColor;
                        Self.SelectByName('SelectColor').SelectedOption := Self.GetColorPosition(UIni.IHexGrayColor, HexColor, High(UIni.IHexGrayColor))
                      end;
                  end
                else //outline
                begin
                  case Self.SelectLines of
                    0: Self.SingOutlineColor := HexColor;
                    1: Self.CurrentOutlineColor := HexColor;
                    2: Self.NextOutlineColor := HexColor;
                  end;
                  Self.SelectByName('SelectColor').SelectedOption := Self.GetColorPosition(UIni.IHexOColor, HexColor, High(UIni.IHexOColor));
                end;
              end;
          end;
        end;
    end;
    if Self.SelectMode = 0 then
    begin
      UIni.Ini.NoteLines := Self.SelectModeProperty;
      UIni.Ini.LyricsFont := Self.SelectFont;
      UIni.Ini.LyricsEffect := Self.SelectEffect;
      UIni.Ini.LyricsTransparency := Self.SelectTransparency;
      UIni.Ini.LyricsSingColor := Self.SingColor;
      UIni.Ini.LyricsSingOutlineColor := Self.SingOutlineColor;
      UIni.Ini.LyricsCurrentColor := Self.CurrentColor;
      UIni.Ini.LyricsCurrentOutlineColor := Self.CurrentOutlineColor;
      UIni.Ini.LyricsNextColor := Self.NextColor;
      UIni.Ini.LyricsNextOutlineColor := Self.NextOutlineColor;
    end
    else
    begin
      UIni.Ini.JukeboxOffset := Self.SelectModeProperty;
      UIni.Ini.JukeboxFont := Self.SelectFont;
      UIni.Ini.JukeboxEffect := Self.SelectEffect;
      UIni.Ini.JukeboxTransparency := Self.SelectTransparency;
      UIni.Ini.JukeboxSingColor := Self.SingColor;
      UIni.Ini.JukeboxSingOutlineColor := Self.SingOutlineColor;
      UIni.Ini.JukeboxCurrentColor := Self.CurrentColor;
      UIni.Ini.JukeboxCurrentOutlineColor := Self.CurrentOutlineColor;
      UIni.Ini.JukeboxNextColor := Self.NextColor;
      UIni.Ini.JukeboxNextOutlineColor := Self.NextOutlineColor;
    end;
    Self.SetValues();
  end;
end;

{ Get color position from ini array or set the last for personalized color }
function TScreenOptionsLyrics.GetColorPosition(Colors: array of UTF8String; HexColor: string; OtherIndex: integer): integer;
begin
  Result := UCommon.GetArrayIndex(Colors, HexColor);
  if Result = -1 then
    Result := OtherIndex;
end;

{ Change range colors and selected color for each line type and property }
procedure TScreenOptionsLyrics.SetColor();
begin
  if Self.SelectProperty = 0 then //fill
    case Self.SelectLines of
      0: //sing
        begin
          Self.SelectColor := Self.GetColorPosition(UIni.PlayerColorHex, Self.SingColor, High(UIni.LineColor));
          Self.BindSelect('SelectColor', Self.SelectColor, UIni.LineColor, 'C_COLOR_');
        end;
      1: //upper
        begin
          Self.SelectColor := Self.GetColorPosition(UIni.IHexGrayColor, Self.CurrentColor, High(UIni.IHexGrayColor));
          Self.BindSelect('SelectColor', Self.SelectColor, UIni.Ini.GetGreyScaleNames());
        end;
      2: //lower
        begin
          Self.SelectColor := Self.GetColorPosition(UIni.IHexGrayColor, Self.NextColor, High(UIni.IHexGrayColor));
          Self.BindSelect('SelectColor', Self.SelectColor, UIni.Ini.GetGreyScaleNames());
        end;
    end
  else //outline
  begin
    case Self.SelectLines of
      0: Self.SelectColor := Self.GetColorPosition(UIni.IHexOColor, Self.SingOutlineColor, High(UIni.IHexOColor));
      1: Self.SelectColor := Self.GetColorPosition(UIni.IHexOColor, Self.CurrentOutlineColor, High(UIni.IHexOColor));
      2: Self.SelectColor := Self.GetColorPosition(UIni.IHexOColor, Self.NextOutlineColor, High(UIni.IHexOColor));
    end;
    Self.BindSelect('SelectColor', Self.SelectColor, UIni.OutlineColor, 'C_COLOR_');
  end;
end;

{ Set ini values into selects for each mode }
procedure TScreenOptionsLyrics.SetModeValues();
begin
  if Self.SelectMode = 0 then
  begin
    Self.SelectModeProperty := UIni.Ini.NoteLines;
    Self.BindSelect('SelectModeProperty', Self.SelectModeProperty, UIni.Switch, 'OPTION_VALUE_');
    Self.SelectByName('SelectModeProperty').Text.Text := ULanguage.Language.Translate('SING_OPTIONS_LYRICS_NOTELINES');
    Self.SelectByName('SelectFont').SelectedOption := UIni.Ini.LyricsFont;
    Self.SelectByName('SelectEffect').SelectedOption := UIni.Ini.LyricsEffect;
    Self.SelectByName('SelectTransparency').SelectedOption := UIni.Ini.LyricsTransparency;
    Self.SingColor := UIni.Ini.LyricsSingColor;
    Self.SingOutlineColor := UIni.Ini.LyricsSingOutlineColor;
    Self.CurrentColor := UIni.Ini.LyricsCurrentColor;
    Self.CurrentOutlineColor := UIni.Ini.LyricsCurrentOutlineColor;
    Self.NextColor := UIni.Ini.LyricsNextColor;
    Self.NextOutlineColor := UIni.Ini.LyricsNextOutlineColor;
  end
  else
  begin
    Self.SelectModeProperty := UIni.Ini.JukeboxOffset;
    Self.BindSelect('SelectModeProperty', Self.SelectModeProperty, UIni.JukeboxOffsetLyric);
    Self.SelectByName('SelectModeProperty').Text.Text := ULanguage.Language.Translate('SING_OPTIONS_LYRICS_POSITION');
    Self.SelectByName('SelectFont').SelectedOption := UIni.Ini.JukeboxFont;
    Self.SelectByName('SelectEffect').SelectedOption := UIni.Ini.JukeboxEffect;
    Self.SelectByName('SelectTransparency').SelectedOption := UIni.Ini.JukeboxTransparency;
    Self.SingColor := UIni.Ini.JukeboxSingColor;
    Self.SingOutlineColor := UIni.Ini.JukeboxSingOutlineColor;
    Self.CurrentColor := UIni.Ini.JukeboxCurrentColor;
    Self.CurrentOutlineColor := UIni.Ini.JukeboxCurrentOutlineColor;
    Self.NextColor := UIni.Ini.JukeboxNextColor;
    Self.NextOutlineColor := UIni.Ini.JukeboxNextOutlineColor;
  end;
  if Assigned(Self.ColorSample) then
  begin
    Self.TextByName('TextStaves').Visible := Self.SelectMode = 0;
    Self.TextByName('TextPosition').Visible := Self.SelectMode = 1;
    Self.TextByName('TextProperty').Visible := Self.SelectMode = 1;
  end;
  Self.SetColor();
end;

{ Set lyric sample and slides properties }
procedure TScreenOptionsLyrics.SetValues();

  { Move a color component and its pointer }
  procedure SetComponent(const Component: string; const Value: real);
  var
    Slide: TSelectSlide;
    Pointer: TStatic;
  begin
    Slide := Self.SelectByName('Select'+Component);
    Slide.SelectedOption := Round(Value);
    Pointer := Self.StaticByName('StaticPointer'+Component);
    Pointer.Texture.X := Slide.TextureSBG.X + ((Slide.TextureSBG.W - Pointer.Texture.W) / 255) * Value;
  end;

var
  HexColor: string;
  RGBColor: TRGB;
begin
  Self.Lyrics.SetProperties(Self.SelectMode = 1);
  Self.SelectByName('SelectProperty').Visible := Self.SelectFont <> 0;
  HexColor := '';
  if Self.SelectProperty = 0 then //fill
    case Self.SelectLines of
      0: HexColor := Self.SingColor;
      1: HexColor := Self.CurrentColor;
      2: HexColor := Self.NextColor;
    end
  else //outline
    case Self.SelectLines of
      0: HexColor := Self.SingOutlineColor;
      1: HexColor := Self.CurrentOutlineColor;
      2: HexColor := Self.NextOutlineColor;
    end;

  RGBColor := UCommon.HexToRGB(HexColor, false);
  SetComponent('R', RGBColor.R);
  SetComponent('G', RGBColor.G);
  SetComponent('B', RGBColor.B);
  if Assigned(Self.ColorSample) then
  begin
    Self.ColorSample.Texture.ColR := RGBColor.R / 255;
    Self.ColorSample.Texture.ColG := RGBColor.G / 255;
    Self.ColorSample.Texture.ColB := RGBColor.B / 255;
  end;
end;

end.
