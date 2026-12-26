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
  UScreenPartyScore,
  UThemes;

type
  TScreenPartyPlayer = class(TScreenPartyPlayerBase)
    private
      CountTeams: integer;
      CountPlayer: array [0..2] of integer;

      SelectTeams:     cardinal;
      SelectPlayers: array [0..2] of cardinal;
      procedure UpdateInterface;
      procedure UpdateParty;
    public
      Team1Name: cardinal;
      Player1Name: cardinal;
      Player2Name: cardinal;
      Player3Name: cardinal;
      Player4Name: cardinal;

      Team2Name: cardinal;
      Player5Name: cardinal;
      Player6Name: cardinal;
      Player7Name: cardinal;
      Player8Name: cardinal;

      Team3Name: cardinal;
      Player9Name: cardinal;
      Player10Name: cardinal;
      Player11Name: cardinal;
      Player12Name: cardinal;

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;

      procedure SetAnimationProgress(Progress: real); override;
      procedure TeamColorButton(K: integer; Interact: integer);

  end;

const
  ITeams:   array[0..1] of UTF8String = ('2', '3');
  IPlayers: array[0..3] of UTF8String = ('1', '2', '3', '4');

implementation

uses
  UAvatars,
  UGraphic,
  UMain,
  UIni,
  UTexture,
  UParty,
  UUnicodeUtils,
  UScreenPartyOptions,
  ULanguage;

var
  Num: array[0..2]of integer;

procedure TScreenPartyPlayer.UpdateInterface;
  var
    I: integer;
    Btn: integer;
begin
  SelectsS[SelectPlayers[2]].Visible := (CountTeams = 1);

  Btn := 0;
  for I := 0 to 2 do
  begin
    TeamColorButton(Num[I], I);

    if (CountTeams + 1 >= I) then
    begin
      Button[Btn + 0].Visible := true;
      Button[Btn + 1].Visible := (CountPlayer[I] + 1 >= 1);
      Button[Btn + 2].Visible := (CountPlayer[I] + 1 >= 2);
      Button[Btn + 3].Visible := (CountPlayer[I] + 1 >= 3);
      Button[Btn + 4].Visible := (CountPlayer[I] + 1 >= 4);
    end
    else
    begin
      Button[Btn + 0].Visible := false;
      Button[Btn + 1].Visible := false;
      Button[Btn + 2].Visible := false;
      Button[Btn + 3].Visible := false;
      Button[Btn + 4].Visible := false;
    end;
    Inc(Btn, 5);
  end;
end;

procedure TScreenPartyPlayer.UpdateParty;
var
    I, J: integer;
begin

  {//Save PlayerNames
  for I := 0 to PartySession.Teams.NumTeams-1 do
  begin
    PartySession.Teams.Teaminfo[I].Name := PChar(Button[I*5].Text[0].Text);
    for J := 0 to PartySession.Teams.Teaminfo[I].NumPlayers-1 do
    begin
      PartySession.Teams.Teaminfo[I].Playerinfo[J].Name := PChar(Button[I*5 + J+1].Text[0].Text);
      PartySession.Teams.Teaminfo[I].Playerinfo[J].TimesPlayed := 0;
    end;
  end; }

  if not Self.SaveMicrophones() then
    Exit;

  // add teams to party

  for I := 0 to CountTeams + 1 do
  begin
    UIni.Ini.SingColor[I] := Num[I];
    UIni.Ini.TeamColor[I] := Num[I];

    Party.AddTeam(Button[I * 5].Text[0].Text);

    for J := 0 to CountPlayer[I] do
      Party.AddPlayer(I, Button[I * 5 + 1 + J].Text[0].Text);

  end;

  // no avatar on Party
  UAvatars.GetAvatarsList().LoadConfig(true);

  // MOD Colors
  UIni.Ini.SaveTeamColors;
  Theme.ThemePartyLoad;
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
        if
          (Interactions[Interaction].Typ = iButton)
          and (Interactions[Interaction].Num in [Team1Name, Team2Name, Team3Name])
          and (SDL_ModState = KMOD_LCTRL)
        then
        begin
          Team := Interactions[Interaction].Num div 5; //each team has the button of its name and four players

          Num[Team] := UIni.Ini.GetFreePlayerColor(Num[Team] - 1, Team, -1, Slice(Num, CountTeams + 2));
          TeamColorButton(Num[Team], Team);
        end
        else
          IntNext;
      end;
    SDLK_UP:
      begin
        if
          (Interactions[Interaction].Typ = iButton)
          and (Interactions[Interaction].Num in [Team1Name, Team2Name, Team3Name])
          and (SDL_ModState = KMOD_LCTRL)
        then
        begin
          Team := Interactions[Interaction].Num div 5; //each team has the button of its name and four players

          //Button[Team * 5].Text[0].Text := 'BUTTON ' + IntTostr(Team);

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
          if (Interaction = 0) then
            Self.AssignMicrophones(CountTeams + 2);
          UpdateInterface;

          if (Interaction = 0) then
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
          if (Interaction = 0) then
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
  ButtonID: integer;
begin
  inherited Create;

  LoadFromTheme(Theme.PartyPlayer);

  Theme.PartyPlayer.SelectTeams.oneItemOnly := true;
  Theme.PartyPlayer.SelectTeams.showArrows := true;
  SelectTeams     := AddSelectSlide(Theme.PartyPlayer.SelectTeams, CountTeams, ITeams);

  Team1Name := AddButton(Theme.PartyPlayer.Team1Name);
  Button[Team1Name].Text[0].Text := ULanguage.Language.Translate('C_TEAM') + ' ' +('1');
  Button[Team1Name].Text[0].Writable := true;

  Theme.PartyPlayer.SelectPlayers1.oneItemOnly := true;
  Theme.PartyPlayer.SelectPlayers1.showArrows := true;
  SelectPlayers[0]  := AddSelectSlide(Theme.PartyPlayer.SelectPlayers1, CountPlayer[0], IPlayers);
  Self.AddMicrophone(0, Theme.PartyPlayer.SelectMicrophones[0], Theme.PartyPlayer.MicrophonesTexts[0]);

  ButtonID := AddButton(Theme.PartyPlayer.Player1Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' + ('1');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player2Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('2');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player3Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('3');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player4Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('4');
  Button[ButtonID].Text[0].Writable := true;


  Team2Name := AddButton(Theme.PartyPlayer.Team2Name);
  Button[Team2Name].Text[0].Text := ULanguage.Language.Translate('C_TEAM') + ' ' +('2');
  Button[Team2Name].Text[0].Writable := true;

  Theme.PartyPlayer.SelectPlayers2.oneItemOnly := true;
  Theme.PartyPlayer.SelectPlayers2.showArrows := true;
  SelectPlayers[1]  := AddSelectSlide(Theme.PartyPlayer.SelectPlayers2, CountPlayer[1], IPlayers);
  Self.AddMicrophone(1, Theme.PartyPlayer.SelectMicrophones[1], Theme.PartyPlayer.MicrophonesTexts[1]);

  ButtonID := AddButton(Theme.PartyPlayer.Player5Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('5');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player6Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('6');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player7Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('7');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player8Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('8');
  Button[ButtonID].Text[0].Writable := true;


  Team3Name := AddButton(Theme.PartyPlayer.Team3Name);
  Button[Team3Name].Text[0].Text := ULanguage.Language.Translate('C_TEAM') + ' ' +('3');
  Button[Team3Name].Text[0].Writable := true;

  Theme.PartyPlayer.SelectPlayers3.oneItemOnly := true;
  Theme.PartyPlayer.SelectPlayers3.showArrows := true;
  SelectPlayers[2]  := AddSelectSlide(Theme.PartyPlayer.SelectPlayers3, CountPlayer[2], IPlayers);
  Self.AddMicrophone(2, Theme.PartyPlayer.SelectMicrophones[2], Theme.PartyPlayer.MicrophonesTexts[2]);

  ButtonID := AddButton(Theme.PartyPlayer.Player9Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('9');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player10Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('10');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player11Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('11');
  Button[ButtonID].Text[0].Writable := true;

  ButtonID := AddButton(Theme.PartyPlayer.Player12Name);
  Button[ButtonID].Text[0].Text := ULanguage.Language.Translate('C_PLAYER') + ' ' +('12');
  Button[ButtonID].Text[0].Writable := true;

  Button[Team2Name].Text[0].Selected  := true;

  AddButton(Theme.PartyPlayer.ButtonContinue);

  Interaction := 0;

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
  ColorName: string;

  procedure ColorSelect(S: integer);
  begin
    SelectsS[S].ColR := Col.R;
    SelectsS[S].ColG := Col.G;
    SelectsS[S].ColB := Col.B;

    SelectsS[S].DColR := DesCol.R;
    SelectsS[S].DColG := DesCol.G;
    SelectsS[S].DColB := DesCol.B;

    SelectsS[S].SBGColR := Col.R;
    SelectsS[S].SBGColG := Col.G;
    SelectsS[S].SBGColB := Col.B;

    SelectsS[S].SBGDColR := DesCol.R;
    SelectsS[S].SBGDColG := DesCol.G;
    SelectsS[S].SBGDColB := DesCol.B;
  end;

begin

  Col := GetPlayerLightColor(K);
  DesCol := GetPlayerColor(K);

  for I := 0 to High(Theme.PartyPlayer.Statics) do
  begin
    ColorName := Theme.PartyPlayer.Statics[I].Color;
    if ColorName = 'P' + IntToStr(Interact + 1) + 'Dark' then
      StaticCol := DesCol
    else if ColorName = 'P' + IntToStr(Interact + 1) + 'Light' then
      StaticCol := Col
    else if ColorName = 'P' + IntToStr(Interact + 1) + 'Lightest' then
      StaticCol := ColorSqrt(Col)
    else
      Continue;
    Statics[I].Texture.ColR := StaticCol.R;
    Statics[I].Texture.ColG := StaticCol.G;
    Statics[I].Texture.ColB := StaticCol.B;
  end;

  for I := 0 to 4 do
  begin
    Button[Interact * 5 + I].SelectColR:= Col.R;
    Button[Interact * 5 + I].SelectColG:= Col.G;
    Button[Interact * 5 + I].SelectColB:= Col.B;

    Button[Interact * 5 + I].DeselectColR:= DesCol.R;
    Button[Interact * 5 + I].DeselectColG:= DesCol.G;
    Button[Interact * 5 + I].DeselectColB:= DesCol.B;
  end;

  ColorSelect(SelectPlayers[Interact]);
  ColorSelect(Self.MicrophoneSelects[Interact]);

  //Interaction := Interact;

  //CORRECT
  for I := 0 to 15 do
    InteractNext;

  for I := 0 to 15 do
    InteractPrev;

end;

procedure TScreenPartyPlayer.SetAnimationProgress(Progress: real);
// var
//   I:    integer;
begin
  {for I := 0 to high(Button) do
    Button[I].Texture.ScaleW := Progress;   }
end;

end.
