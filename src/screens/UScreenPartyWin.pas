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


unit UScreenPartyWin;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  sdl2,
  SysUtils,
  UMenu,
  UDisplay,
  UMusic;

type
  TScreenPartyWin = class(TMenu)
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
  end;

implementation

uses
  UGraphic,
  UMain,
  UParty,
  UMenuStatic,
  UThemes,
  UUnicodeUtils;

function TScreenPartyWin.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE,
      SDLK_RETURN :
        begin
          AudioPlayback.PlaySound(SoundLib.Start);
          FadeTo(@ScreenMain);
        end;
    end;
  end;
end;

constructor TScreenPartyWin.Create;
begin
  inherited Create;
  Self.LoadScreen('PartyWin');
end;

procedure TScreenPartyWin.OnShow;
var
  I: integer;
  Ranking: AParty_TeamRanking;
  Team: string;
  HasTeam: boolean;

  { Show a static with the color of its team if the theme asks for it }
  procedure ShowStatic(Element: TStatic);
  var
    ColorIndex: integer;
  begin
    Element.Visible := HasTeam;
    if HasTeam and (Element.ColorName = 'TeamColor') then
    begin
      ColorIndex := ColorExists('P'+IntToStr(Ranking[I].Team + 1)+'Dark');
      if ColorIndex <> -1 then
      begin
        Element.Texture.ColR := Color[ColorIndex].RGB.R;
        Element.Texture.ColG := Color[ColorIndex].RGB.G;
        Element.Texture.ColB := Color[ColorIndex].RGB.B;
      end;
    end;
  end;

begin
  inherited;

  Ranking := Party.GetTeamRanking; //sorted by score
  for I := 0 to 2 do
  begin
    Team := IntToStr(I + 1);
    HasTeam := I <= High(Party.Teams);
    ShowStatic(Self.StaticByName('StaticTeam'+Team));
    ShowStatic(Self.StaticByName('StaticTeam'+Team+'BG'));
    ShowStatic(Self.StaticByName('StaticTeam'+Team+'Deco'));
    Self.TextByName('TextScoreTeam'+Team).Visible := HasTeam;
    Self.TextByName('TextNameTeam'+Team).Visible := HasTeam;
    if HasTeam then
    begin
      Self.TextByName('TextScoreTeam'+Team).Text := IntToStr(Party.Teams[Ranking[I].Team].Score);
      Self.TextByName('TextNameTeam'+Team).Text := Party.Teams[Ranking[I].Team].Name;
    end;
  end;
end;

end.
