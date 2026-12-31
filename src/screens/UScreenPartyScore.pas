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


unit UScreenPartyScore;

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
  UMusic,
  UTexture;

type
  TScreenPartyScore = class(TMenu)
    private
      Decorations: array[1..3] of TTexture; //one for each position in the ranking
    public
      MaxScore:          word;

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
  end;

implementation

uses
  UGraphic,
  UMain,
  UParty,
  ULanguage,
  UMenuStatic,
  UThemes,
  USkins,
  USong,
  UUnicodeUtils;

function TScreenPartyScore.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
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

          Party.NextRound; //< go to next round

          if (not Party.GameFinished) then
          begin
            FadeTo(@ScreenPartyNewRound);
          end
          else
          begin
            FadeTo(@ScreenPartyWin);
          end;
        end;
    end;
  end;
end;

constructor TScreenPartyScore.Create;
var
  I: integer;
  Decoration: TThemeStatic;
begin
  inherited Create;
  Self.LoadScreen('PartyScore');
  for I := 1 to High(Self.Decorations) do
  begin
    UThemes.Theme.ThemeLoadStatic(Decoration, 'PartyScoreDecoration'+IntToStr(I));
    Self.Decorations[I] := UTexture.Texture.LoadTexture(
      Skin.GetTextureFileName(Decoration.Tex),
      Decoration.Typ,
      UMenu.RGBFloatToInt(Decoration.ColR, Decoration.ColG, Decoration.ColB)
    );
    Self.Decorations[I].ColR := Decoration.ColR;
    Self.Decorations[I].ColG := Decoration.ColG;
    Self.Decorations[I].ColB := Decoration.ColB;
  end;
end;

procedure TScreenPartyScore.OnShow;
var
  Ranking: AParty_TeamRanking;
  I: integer;
  Team: string;
  HasTeam: boolean;
  Decoration: TStatic;
begin
  inherited;

  // restart time
  //if (ScreenSong.Mode = smPartyTournament) then
  //  ScreenSong.CurrentPartyTime := 0;

  // indicate that round is finished
  Party.RoundPlayed;

  // get rankings for current round
  Ranking := Party.Rounds[Party.CurrentRound].Ranking;

  {//Set Statics Length
  Statics[StaticTeam1].Texture.ScaleW := ScreenSingModi.PlayerInfo.Playerinfo[0].Percentage / 100;
  Statics[StaticTeam2].Texture.ScaleW := ScreenSingModi.PlayerInfo.Playerinfo[1].Percentage / 100;
  Statics[StaticTeam3].Texture.ScaleW := ScreenSingModi.PlayerInfo.Playerinfo[2].Percentage / 100;

  //fix: prevents statics from drawn out of bounds.
  if Statics[StaticTeam1].Texture.ScaleW > 99 then Statics[StaticTeam1].Texture.ScaleW := 99;
  if Statics[StaticTeam2].Texture.ScaleW > 99 then Statics[StaticTeam2].Texture.ScaleW := 99;
  if Statics[StaticTeam3].Texture.ScaleW > 99 then Statics[StaticTeam3].Texture.ScaleW := 99; }

  //Set Winnertext
  Self.TextByName('TextWinner').Text := Format(Language.Translate('PARTY_SCORE_WINS'), [Party.GetWinnerString(Party.CurrentRound)]);

  for I := 0 to 2 do
  begin
    Team := IntToStr(I + 1);
    HasTeam := I <= High(Party.Teams);
    Decoration := Self.StaticByName('StaticTeam'+Team+'Deco');
    Decoration.Visible := HasTeam;
    Self.StaticByName('StaticTeam'+Team).Visible := HasTeam;
    Self.StaticByName('StaticTeam'+Team+'BG').Visible := HasTeam;
    Self.TextByName('TextScoreTeam'+Team).Visible := HasTeam;
    Self.TextByName('TextNameTeam'+Team).Visible := HasTeam;
    if HasTeam then
    begin
      Self.TextByName('TextScoreTeam'+Team).Text := IntToStr(Party.Teams[I].Score);
      Self.TextByName('TextNameTeam'+Team).Text := UTF8String(Party.Teams[I].Name);
      if (I <= High(Ranking)) and (Ranking[I].Rank >= 1) and (Ranking[I].Rank <= High(Self.Decorations)) then
      begin
        Decoration.Texture.TexNum := Self.Decorations[Ranking[I].Rank].TexNum;
        Decoration.Texture.ColR := Self.Decorations[Ranking[I].Rank].ColR;
        Decoration.Texture.ColG := Self.Decorations[Ranking[I].Rank].ColG;
        Decoration.Texture.ColB := Self.Decorations[Ranking[I].Rank].ColB;
      end;
    end;
  end;

  //start Background-Music
  SoundLib.StartBgMusic;
end;

end.
