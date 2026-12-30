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


unit UScreenPartyNewRound;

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
  UFiles;

type
  TScreenPartyNewRound = class(TMenu)
    private
      VisibleRound:  Integer;

    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure Refresh;
  end;

implementation

uses
  UGraphic,
  UMain,
  UIni,
  UTexture,
  UParty,
  ULanguage,
  USong,
  ULog,
  UUnicodeUtils;

function TScreenPartyNewRound.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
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
          CheckFadeTo(@ScreenMain,'MSG_END_PARTY');
        end;

      SDLK_RETURN:
        begin
          AudioPlayback.PlaySound(SoundLib.Start);
          Party.CallBeforeSongSelect;
        end;

      SDLK_UP:
        begin
         if VisibleRound > 0 then
         begin
           Dec(VisibleRound);
           Refresh;
         end;
        end;

      SDLK_DOWN:
        begin
          if VisibleRound < (Length(Party.Rounds) - 7) then
          begin
            Inc(VisibleRound);
            Refresh;
          end;
        end;
    end;
  end;
end;

procedure TScreenPartyNewRound.Refresh;
var
  N, I: Integer;
  NumRounds: Integer;
  HasRound: boolean;
begin
  //Set Visibility of Round Infos
  NumRounds := Length(Party.Rounds);

  N := VisibleRound;

  if ((NumRounds-7) < N) then
  begin
    N := NumRounds - 7;
    VisibleRound := N;
  end;

  if (N < 0) then
  begin
    N := 0;
    VisibleRound := 0;
  end;

  //Set Visibility of Round Infos
  for I := 0 to 6 do
  begin
    HasRound := I <= High(Party.Rounds);
    Self.TextByName('TextRound'+IntToStr(I + 1)).Visible := HasRound;
    Self.TextByName('TextWinner'+IntToStr(I + 1)).Visible := HasRound;
    if HasRound then
    begin
      Self.TextByName('TextRound'+IntToStr(I + 1)).Text := IntToStr(I + 1 + N)+') ' + Language.Translate('MODE_' + uppercase(Party.Modes[Party.Rounds[I + N].Mode].Name) + '_NAME');
      Self.TextByName('TextWinner'+IntToStr(I + 1)).Text := Party.GetWinnerString(I + N);
    end;
  end;
end;

constructor TScreenPartyNewRound.Create;
begin
  inherited Create;
  Self.LoadScreen('PartyNewRound');
end;

procedure TScreenPartyNewRound.OnShow;
  function GetTeamPlayers(const Num: integer): UTF8String;
  var
    Players: array of UTF8String;
    J: integer;
  begin
    if (Num > High(Party.Teams)) or (Num < 0) then
    begin
      Result := '';
      Exit();
    end;

    //Create Players array
    SetLength(Players, Length(Party.Teams[Num].Players));
    For J := 0 to High(Party.Teams[Num].Players) do
      Players[J] := UTF8String(Party.Teams[Num].Players[J].Name);

    //Implode and Return
    Result := Language.Implode(Players);
  end;

var
  I: integer;
  Team: string;
  HasTeam: boolean;
begin
  inherited;

  if (Party.CurrentRound > 0) then
  begin
    if (Party.CurrentRound > 1) then
      VisibleRound := Party.CurrentRound - 2
    else
      VisibleRound := Party.CurrentRound - 1;
  end;

  Refresh;

  //Display teams
  for I := 0 to 2 do
  begin
    Team := IntToStr(I + 1);
    HasTeam := I <= High(Party.Teams);
    Self.TextByName('TextScoreTeam'+Team).Visible := HasTeam;
    Self.TextByName('TextNameTeam'+Team).Visible := HasTeam;
    Self.TextByName('TextTeam'+Team+'Players').Visible := HasTeam;
    Self.TextByName('TextNextPlayer'+Team).Visible := HasTeam;
    Self.StaticByName('StaticTeam'+Team).Visible := HasTeam;
    Self.StaticByName('StaticNextPlayer'+Team).Visible := HasTeam;
    if HasTeam then
    begin
      Self.TextByName('TextScoreTeam'+Team).Text := IntToStr(Party.Teams[I].Score);
      Self.TextByName('TextNameTeam'+Team).Text := UTF8String(Party.Teams[I].Name);
      Self.TextByName('TextTeam'+Team+'Players').Text := GetTeamPlayers(I);
      Self.TextByName('TextNextPlayer'+Team).Text := Party.Teams[I].Players[Party.Teams[I].NextPlayer].Name;
    end;
  end;

  //nextRound Texts
  Self.TextByName('TextNextRound').Text := Language.Translate('MODE_' + uppercase(Party.Modes[Party.Rounds[Party.CurrentRound].Mode].Name) + '_DESC');
  Self.TextByName('TextNextRoundNo').Text := IntToStr(Party.CurrentRound + 1);
end;

end.
