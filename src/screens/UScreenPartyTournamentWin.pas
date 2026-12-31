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


unit UScreenPartyTournamentWin;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  sdl2,
  SysUtils,
  UCommon,
  UMenu,
  UDisplay,
  UMusic,
  UIni,
  UThemes;

type
  TScreenPartyTournamentWin = class(TMenu)
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure UpdateRounds;
  end;

implementation

uses
  UGraphic,
  UMain,
  UPartyTournament,
  ULanguage,
  UMenuStatic,
  UScreenPartyTournamentRounds,
  UNote,
  ULog,
  UUnicodeUtils;

function TScreenPartyTournamentWin.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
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

          if ((StrToInt(Self.TextByName('TextScorePlayer1').Text) > PartyTournament.Rounds[PartyTournament.Phase] / 2) or (StrToInt(Self.TextByName('TextScorePlayer2').Text) > PartyTournament.Rounds[PartyTournament.Phase] / 2)) then
          begin

            if (PartyTournament.Phase <> 3) then
            begin
              SetLength(PartyTournament.EliminatedPlayers, Length(PartyTournament.EliminatedPlayers) + 1);

              if (StrToInt(Self.TextByName('TextScorePlayer1').Text) > StrToInt(Self.TextByName('TextScorePlayer2').Text)) then
                PartyTournament.EliminatedPlayers[High(PartyTournament.EliminatedPlayers)] := PartyTournament.Next.Player2
              else
                PartyTournament.EliminatedPlayers[High(PartyTournament.EliminatedPlayers)] := PartyTournament.Next.Player1;

            end
            else
            begin
              if (StrToInt(Self.TextByName('TextScorePlayer1').Text) > StrToInt(Self.TextByName('TextScorePlayer2').Text)) then
                PartyTournament.Winner := PartyTournament.Next.NamePlayer1
              else
                PartyTournament.Winner := PartyTournament.Next.NamePlayer2;

              PartyTournament.TournamentFinish := true;

            end;
          end;

          PartyTournament.LastPlayer := PartyTournament.Next.Player2;

          if (PartyTournament.Phase = 3) then
          begin
            if not (PartyTournament.TournamentFinish) then
              FadeTo(@ScreenSong)
            else
              FadeTo(@ScreenPartyTournamentRounds);
          end
          else
            FadeTo(@ScreenPartyTournamentRounds);

        end;
    end;
  end;
end;

constructor TScreenPartyTournamentWin.Create;
begin
  inherited Create;

  Self.LoadScreen('PartyTournamentWin');
end;

procedure TScreenPartyTournamentWin.OnShow;
var
  I: integer;
  Col: TRGB;
  BGPlayer: TStatic;
begin
  inherited;

  for I := 0 to 1 do
  begin
    Col := GetPlayerColor(Ini.SingColor[I]);
    BGPlayer := Self.StaticByName('StaticBGPlayer'+IntToStr(I + 1));
    BGPlayer.Texture.ColR := Col.R;
    BGPlayer.Texture.ColG := Col.G;
    BGPlayer.Texture.ColB := Col.B;
  end;

  Self.TextByName('TextNamePlayer1').Text := PartyTournament.Next.NamePlayer1;
  Self.TextByName('TextNamePlayer2').Text := PartyTournament.Next.NamePlayer2;

  UpdateRounds;

  Self.TextByName('TextScorePlayer1').Text := PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player1].Text;
  Self.TextByName('TextScorePlayer2').Text := PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player2].Text;

end;

procedure TScreenPartyTournamentWin.UpdateRounds;
begin
  if (PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player1].Text = '') then
    PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player1].Text := '0';

  if (PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player2].Text = '') then
    PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player2].Text := '0';

  if (ScreenSing.SungToEnd) then
  begin
    if (player[0].ScoreTotalInt > player[1].ScoreTotalInt) then
      PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player1].Text := IntToStr(StrToInt(PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player1].Text) + 1);

    if (player[0].ScoreTotalInt < player[1].ScoreTotalInt) then
      PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player2].Text := IntToStr(StrToInt(PartyTournament.ResultPlayer[PartyTournament.Phase, PartyTournament.Next.Player2].Text) + 1);
  end;

end;

end.
