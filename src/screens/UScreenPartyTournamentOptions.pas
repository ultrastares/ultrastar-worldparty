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


unit UScreenPartyTournamentOptions;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  UMenu,
  sdl2,
  UDisplay,
  UMusic,
  UFiles,
  SysUtils;

type
  TScreenPartyTournamentOptions = class(TMenu)
    private
      RoundFinalCount:  integer;
      Round2FinalCount: integer;
      Round4FinalCount: integer;
      Round8FinalCount: integer;

    public
      constructor Create; override;
      procedure UpdateTournament;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
  end;

const
  IRoundCount:  array[0..2] of UTF8String = ('1', '3', '5');

implementation

uses
  UGraphic,
  UMain,
  UIni,
  UTexture,
  ULanguage,
  UPartyTournament,
  USong,
  UPlaylist,
  USongs,
  ULog,
  UNote,
  UUnicodeUtils;

procedure TScreenPartyTournamentOptions.UpdateTournament();
begin

  if Self.SelectByName('SelectRounds8Final').Visible then
    PartyTournament.Rounds[0] := StrToInt(IRoundCount[Round8FinalCount]);

  if Self.SelectByName('SelectRounds4Final').Visible then
    PartyTournament.Rounds[1] := StrToInt(IRoundCount[Round4FinalCount]);

  if Self.SelectByName('SelectRounds2Final').Visible then
    PartyTournament.Rounds[2] := StrToInt(IRoundCount[Round2FinalCount]);

  PartyTournament.Rounds[3] := StrToInt(IRoundCount[RoundFinalCount]);

end;

function TScreenPartyTournamentOptions.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE :
        begin
          AudioPlayback.PlaySound(SoundLib.Back);
          FadeTo(@ScreenPartyTournamentPlayer);
        end;

      SDLK_RETURN:
      begin
        UpdateTournament;
        FadeTo(@ScreenPartyTournamentRounds, SoundLib.Start);
      end;

      // Up and Down could be done at the same time,
      // but I don't want to declare variables inside
      // functions like this one, called so many times
      SDLK_DOWN:    InteractNext;
      SDLK_UP:      InteractPrev;
      SDLK_LEFT, SDLK_RIGHT:
        Self.ChangeSelect(PressedKey = SDLK_RIGHT);
    end;
  end;
end;

constructor TScreenPartyTournamentOptions.Create;
begin
  inherited Create;
  Self.LoadScreen('PartyTournamentOptions');
  Self.BindSelect('SelectRoundsFinal', RoundFinalCount, IRoundCount);
  Self.BindSelect('SelectRounds2Final', Round2FinalCount, IRoundCount);
  Self.BindSelect('SelectRounds4Final', Round4FinalCount, IRoundCount);
  Self.BindSelect('SelectRounds8Final', Round8FinalCount, IRoundCount);
end;

procedure TScreenPartyTournamentOptions.OnShow;
begin
  inherited;
  Self.SelectByName('SelectRounds2Final').Visible := PartyTournament.PlayersCount > 2;
  Self.SelectByName('SelectRounds4Final').Visible := PartyTournament.PlayersCount > 4;
  Self.SelectByName('SelectRounds8Final').Visible := PartyTournament.PlayersCount > 8;
end;

end.
