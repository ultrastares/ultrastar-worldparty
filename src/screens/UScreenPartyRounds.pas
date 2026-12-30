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


unit UScreenPartyRounds;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  UMenu,
  sdl2,
  UCommon,
  UDisplay,
  UMusic,
  UFiles,
  SysUtils,
  ULog;

type
  TScreenPartyRounds = class(TMenu)
    private
      Actual: integer;

      RoundCount: integer;
      Round: array [0..6] of integer;
      RoundMode: array [0..98] of integer;

      IModeNames: array of UTF8String;
      IModeIDs: array of integer;

      procedure UpdateInterface;
      procedure ScrollRounds(Increase: integer);
      procedure StartParty;
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure InteractNext; override;
      procedure InteractPrev; override;
  end;

implementation

uses
  UGraphic,
  UMain,
  UIni,
  UTexture,
  ULanguage,
  UParty,
  USong,
  UPlaylist,
  USongs,
  UUnicodeUtils;

{ Change the first round shown in the slides }
procedure TScreenPartyRounds.ScrollRounds(Increase: integer);
var
  I: integer;
begin
  Actual := Actual + Increase;
  for I := 0 to High(Round) do
  begin
    Self.SelectByName('SelectRound'+IntToStr(I + 1)).Text.Text := Format(Language.Translate('PARTY_SELECTMODE'), [(Actual + I + 1)]);
    Self.SelectByName('SelectRound'+IntToStr(I + 1)).SetSelectOpt(RoundMode[Actual + I]);
  end;
end;

procedure TScreenPartyRounds.InteractNext;
begin
  if Self.IsSelected('SelectRound'+IntToStr(Length(Round))) and (Actual + High(Round) <= RoundCount) then
    Self.ScrollRounds(1)
  else
    inherited InteractNext;
end;

procedure TScreenPartyRounds.InteractPrev;
begin
  if Self.IsSelected('SelectRound1') and (Actual > 0) then
    Self.ScrollRounds(-1)
  else
    inherited InteractPrev;
end;

procedure TScreenPartyRounds.UpdateInterface;
var
  I: integer;
begin
  for I := 0 to High(Round) do
    Self.SelectByName('SelectRound'+IntToStr(I + 1)).Visible := I < RoundCount + 2;
end;

procedure TScreenPartyRounds.StartParty;
  var
    GameRounds: ARounds;
    I: integer;
begin
  SetLength(GameRounds, RoundCount + 2);

  for I := 0 to High(GameRounds) do
    GameRounds[I] := IModeIds[RoundMode[I]];

  // start party game
  if (Party.StartGame(GameRounds)) then
  begin
    FadeTo(@ScreenPartyNewRound, SoundLib.Start);
  end
  else
  begin
    //error starting party game
    ScreenPopupError.ShowPopup(Language.Translate('ERROR_CAN_NOT_START_PARTY'));
  end;
end;

function TScreenPartyRounds.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  I: integer;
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
          FadeTo(@ScreenPartyPlayer);
        end;

      SDLK_RETURN: StartParty;

      // Up and Down could be done at the same time,
      // but I don't want to declare variables inside
      // functions like this one, called so many times
      SDLK_DOWN:    InteractNext;
      SDLK_UP:      InteractPrev;
      SDLK_LEFT, SDLK_RIGHT:
        begin
          Self.ChangeSelect(PressedKey = SDLK_RIGHT);
          if Self.IsSelected('SelectRoundCount') then
            UpdateInterface
          else
            for I := 0 to High(Round) do
              RoundMode[Actual + I] := Round[I];
        end;
    end;
  end;
end;

constructor TScreenPartyRounds.Create;
var
  I: integer;
  IRoundCount:  array[0..97] of UTF8String;
begin
  inherited Create;
  RoundCount := 5;

  for I := 0 to 97 do
    IRoundCount[I] := IntToStr(I + 2);

  Self.LoadScreen('PartyRounds');
  Self.BindSelect('SelectRoundCount', RoundCount, IRoundCount);
  for I := 0 to High(Round) do
    Self.BindSelect('SelectRound'+IntToStr(I + 1), Round[I], ['---']);

  Self.ScrollRounds(-Actual); //to the first one
end;

procedure TScreenPartyRounds.OnShow;
  var
    ModeList: AParty_ModeList;
    temp: TParty_RoundList;
    I, J: integer;
begin
  inherited;

  // check if there are loaded modes
  if Party.ModesAvailable then
  begin
    ModeList := Party.GetAvailableModes;
    SetLength(IModeNames, Length(ModeList));
    SetLength(IModeIds, Length(ModeList));

    // sort
    for I := Length(ModeList) - 1 downto 1 do
    begin
      for J := 2 to i do
      begin
        If UTF8CompareText(ModeList[J - 1].Name, ModeList[J].Name) > 0 then
        begin
          temp := ModeList[J - 1];
          ModeList[J - 1] := ModeList[J];
          ModeList[J] := temp;
        end;
      end;
    end;

    for I := 0 to High(ModeList) do
    begin
      IModeNames[I] := ModeList[I].Name;
      IModeIds[I]   := ModeList[I].Index;
    end;

    for I := 0 to High(Round) do
      Self.BindSelect('SelectRound'+IntToStr(I + 1), Round[I], IModeNames);

    UpdateInterface;
  end
  else
  begin
    // no mode available for current player setup
    ScreenPopupError.ShowPopup(Language.Translate('ERROR_NO_MODES_FOR_CURRENT_SETUP'));
    Party.Clear;
    Display.AbortScreenChange;
  end;
end;

end.
