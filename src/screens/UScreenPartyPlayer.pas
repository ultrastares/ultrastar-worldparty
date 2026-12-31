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


unit UScreenPartyPlayer;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  UCommon,
  UMenu,
  UMenuButton,
  ULog,
  sdl2,
  UDisplay,
  UMusic,
  UNote,
  UFiles,
  SysUtils,
  UScreenSingController,
  UScreenPartyNewRound,
  UScreenPartyPlayerBase,
  UScreenPartyWin,
  UScreenPartyScore;

type
  TScreenPartyPlayer = class(TScreenPartyPlayerBase)
    private
      CountTeams: integer;
      CountPlayer: array [0..2] of integer;

      function GetNameButton(Team: integer; Position: integer): TButton;
      procedure UpdateInterface;
      procedure UpdateParty;
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;

      procedure TeamColorButton(K: integer; Interact: integer);

  end;

const
  ITeams:   array[0..1] of UTF8String = ('2', '3');
  IPlayers: array[0..3] of UTF8String = ('1', '2', '3', '4');

implementation

uses
  StrUtils,
  UAvatars,
  UGraphic,
  UMain,
  UMenuSelectSlide,
  UMenuStatic,
  UThemes,
  UIni,
  UTexture,
  UParty,
  UUnicodeUtils,
  UScreenPartyOptions,
  ULanguage;

var
  Num: array[0..2]of integer;

{ Get the button with the name of a team (position 0) or with the one of its players (positions 1 to 4) }
function TScreenPartyPlayer.GetNameButton(Team: integer; Position: integer): TButton;
begin
  if Position = 0 then
    Result := Self.ButtonByName('ButtonTeam'+IntToStr(Team + 1))
  else
    Result := Self.ButtonByName('ButtonPlayer'+IntToStr(Team * 4 + Position));
end;

procedure TScreenPartyPlayer.UpdateInterface;
var
  I, J: integer;
begin
  Self.SelectByName('SelectPlayers3').Visible := CountTeams = 1;
  for I := 0 to 2 do
  begin
    TeamColorButton(Num[I], I);
    for J := 0 to 4 do
      Self.GetNameButton(I, J).Visible := (I <= CountTeams + 1) and (J <= CountPlayer[I] + 1);
  end;
end;

procedure TScreenPartyPlayer.UpdateParty;
var
    I, J: integer;
begin

  if not Self.SaveMicrophones() then
    Exit;

  // add teams to party

  for I := 0 to CountTeams + 1 do
  begin
    UIni.Ini.SingColor[I] := Num[I];
    UIni.Ini.TeamColor[I] := Num[I];

    Party.AddTeam(Self.GetNameButton(I, 0).Text[0].Text);

    for J := 0 to CountPlayer[I] do
      Party.AddPlayer(I, Self.GetNameButton(I, J + 1).Text[0].Text);

  end;

  // no avatar on Party
  UAvatars.GetAvatarsList().LoadConfig(true);

  // MOD Colors
  UIni.Ini.SaveTeamColors;
  ScreenSong.ColorizeJokers;

  // Reload ScreenSing and ScreenScore because of player colors
  // TODO: do this better
  freeandnil(ScreenSing);
  freeandnil(ScreenPartyNewRound);
  freeandnil(ScreenPartyWin);
  freeandnil(ScreenPartyScore);

  Party.bPartyGame := true;
  PlayersPlay := Length(Party.Teams);

  ScreenSing := TScreenSingController.Create;
  ScreenPartyNewRound := TScreenPartyNewRound.Create;
  ScreenPartyWin := TScreenPartyWin.Create;
  ScreenPartyScore := TScreenPartyScore.Create;

  if (Party.ModesAvailable) then
  begin //mode for current playersetup available
    FadeTo(@ScreenPartyRounds, SoundLib.Start);
  end
  else
  begin
    // no mode available for current player setup
    ScreenPopupError.ShowPopup(Language.Translate('ERROR_NO_MODES_FOR_CURRENT_SETUP'));
    Party.Clear;
  end;
end;

function TScreenPartyPlayer.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
  var
    SDL_ModState:  word;
    Team: integer;
    I: integer;
  procedure IntNext;
  begin
    repeat
      InteractNext;
    until ((Interactions[Interaction].Typ = iSelectS) and
      SelectsS[Interactions[Interaction].Num].Visible) or
      (Button[Interactions[Interaction].Num].Visible);
  end;
  procedure IntPrev;
  begin
    repeat
      InteractPrev;
    until ((Interactions[Interaction].Typ = iSelectS) and
      SelectsS[Interactions[Interaction].Num].Visible) or
      (Button[Interactions[Interaction].Num].Visible);
  end;

begin
  Result := true;

  if (PressedDown) then
    SDL_ModState := SDL_GetModState and (KMOD_LSHIFT + KMOD_RSHIFT
        + KMOD_LCTRL + KMOD_RCTRL + KMOD_LALT  + KMOD_RALT)
  else
    SDL_ModState := 0;

  // Key Down
  // check normal keys
  if (Interactions[Interaction].Typ = iButton) then
  begin

    // check normal keys
    if (IsPrintableChar(CharCode)) then
    begin
      Button[Interactions[Interaction].Num].Text[0].Text := Button[Interactions[Interaction].Num].Text[0].Text +
                                          UCS4ToUTF8String(CharCode);
      Exit;
    end;

    // check special keys
    case PressedKey of

      SDLK_BACKSPACE:
        begin
          Button[Interactions[Interaction].Num].Text[0].DeleteLastLetter;
        end;
    end;
  end;

  case PressedKey of
    SDLK_ESCAPE:
      begin
        Ini.SaveNames;
        AudioPlayback.PlaySound(SoundLib.Back);
        FadeTo(@ScreenPartyOptions);
      end;

    SDLK_RETURN: UpdateParty;

    // Up and Down could be done at the same time,
    // but I don't want to declare variables inside
    // functions like this one, called so many times
    SDLK_DOWN:
      begin
        Team := AnsiIndexText(Self.InteractionName, ['ButtonTeam1', 'ButtonTeam2', 'ButtonTeam3']);
        if (Team <> -1) and (SDL_ModState = KMOD_LCTRL) then
        begin
          Num[Team] := UIni.Ini.GetFreePlayerColor(Num[Team] - 1, Team, -1, Slice(Num, CountTeams + 2));
          TeamColorButton(Num[Team], Team);
        end
        else
          IntNext;
      end;
    SDLK_UP:
      begin
        Team := AnsiIndexText(Self.InteractionName, ['ButtonTeam1', 'ButtonTeam2', 'ButtonTeam3']);
        if (Team <> -1) and (SDL_ModState = KMOD_LCTRL) then
        begin
          Num[Team] := UIni.Ini.GetFreePlayerColor(Num[Team] + 1, Team, 1, Slice(Num, CountTeams + 2));
          TeamColorButton(Num[Team], Team);
        end
        else
          IntPrev;
      end;
    SDLK_RIGHT:
      begin
        if (Interactions[Interaction].Typ = iSelectS) then
        begin
          AudioPlayback.PlaySound(SoundLib.Option);
          InteractInc;
          Self.ChangeMicrophone();
          if Self.IsSelected('SelectTeams') then
            Self.AssignMicrophones(CountTeams + 2);
          UpdateInterface;

          if Self.IsSelected('SelectTeams') then
          begin
            Num[2] := UIni.Ini.GetFreePlayerColor(Num[2], 2, 1, Slice(Num, CountTeams + 2));
            TeamColorButton(Num[2], 2);
          end;

        //CORRECT
        for I := 0 to 3 do
          IntNext;

        for I := 0 to 3 do
          IntPrev;

        end;
      end;
    SDLK_LEFT:
      begin
        if (Interactions[Interaction].Typ = iSelectS) then
        begin
          AudioPlayback.PlaySound(SoundLib.Option);
          InteractDec;
          Self.ChangeMicrophone();
          if Self.IsSelected('SelectTeams') then
            Self.AssignMicrophones(CountTeams + 2);
          UpdateInterface;
        end;

        //CORRECT
        for I := 0 to 3 do
          IntNext;

        for I := 0 to 3 do
          IntPrev;

      end;
  end;
end;

constructor TScreenPartyPlayer.Create;
var
  I, J: integer;
begin
  inherited Create;
  Self.LoadScreen('PartyPlayer');
  Self.BindSelect('SelectTeams', CountTeams, ITeams);
  Self.BindMicrophones(3);
  for I := 0 to 2 do
  begin
    Self.BindSelect('SelectPlayers'+IntToStr(I + 1), CountPlayer[I], IPlayers);
    for J := 0 to 4 do
      with Self.GetNameButton(I, J).Text[0] do
      begin
        Writable := true;
        if J = 0 then
          Text := ULanguage.Language.Translate('C_TEAM')+' '+IntToStr(I + 1)
        else
          Text := ULanguage.Language.Translate('C_PLAYER')+' '+IntToStr(I * 4 + J);
      end;
  end;
  Self.ButtonByName('ButtonTeam2').Text[0].Selected := true;

  //Clear Selects
  CountTeams := 0;
  CountPlayer[0] := 0;
  CountPlayer[1] := 0;
  CountPlayer[2] := 0;
end;

procedure TScreenPartyPlayer.OnShow;
var
  I:    integer;
begin
  inherited;

  for I := 0 to 2 do
    Num[I] := UIni.Ini.GetFreePlayerColor(UIni.Ini.TeamColor[I], I, 1, Slice(Num, CountTeams + 2));

  Party.Clear;

  Self.AssignMicrophones(CountTeams + 2);
  UpdateInterface;
end;

procedure TScreenPartyPlayer.TeamColorButton(K: integer; Interact: integer);
var
  Col, DesCol, StaticCol: TRGB;
  I: integer;
  Element: TStatic;

  procedure ColorSelect(Select: TSelectSlide);
  begin
    Select.ColR := Col.R;
    Select.ColG := Col.G;
    Select.ColB := Col.B;

    Select.DColR := DesCol.R;
    Select.DColG := DesCol.G;
    Select.DColB := DesCol.B;

    Select.SBGColR := Col.R;
    Select.SBGColG := Col.G;
    Select.SBGColB := Col.B;

    Select.SBGDColR := DesCol.R;
    Select.SBGDColG := DesCol.G;
    Select.SBGDColB := DesCol.B;
  end;

begin

  Col := GetPlayerLightColor(K);
  DesCol := GetPlayerColor(K);

  for Element in Self.Statics do
  begin
    if Element.ColorName = 'P' + IntToStr(Interact + 1) + 'Dark' then
      StaticCol := DesCol
    else if Element.ColorName = 'P' + IntToStr(Interact + 1) + 'Light' then
      StaticCol := Col
    else if Element.ColorName = 'P' + IntToStr(Interact + 1) + 'Lightest' then
      StaticCol := ColorSqrt(Col)
    else
      Continue;
    Element.Texture.ColR := StaticCol.R;
    Element.Texture.ColG := StaticCol.G;
    Element.Texture.ColB := StaticCol.B;
  end;

  for I := 0 to 4 do
  begin
    Self.GetNameButton(Interact, I).SelectColR:= Col.R;
    Self.GetNameButton(Interact, I).SelectColG:= Col.G;
    Self.GetNameButton(Interact, I).SelectColB:= Col.B;

    Self.GetNameButton(Interact, I).DeselectColR:= DesCol.R;
    Self.GetNameButton(Interact, I).DeselectColG:= DesCol.G;
    Self.GetNameButton(Interact, I).DeselectColB:= DesCol.B;
  end;

  ColorSelect(Self.SelectByName('SelectPlayers'+IntToStr(Interact + 1)));
  ColorSelect(Self.SelectByName('SelectMicrophone'+IntToStr(Interact + 1)));

  //Interaction := Interact;

  //CORRECT
  for I := 0 to 15 do
    InteractNext;

  for I := 0 to 15 do
    InteractPrev;

end;

end.
