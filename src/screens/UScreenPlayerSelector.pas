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


unit UScreenPlayerSelector;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UIni,
  UScreenPlayerSelectorBase;

type
  TPlayerDraft = record
    Name: UTF8String;
    Color, Level, Avatar: integer;
  end;

  TScreenPlayerSelector = class(UScreenPlayerSelectorBase.TScreenPlayerSelectorBase)
    private
      PlayerSelect: cardinal;
      SingButton: integer;
      ProfileSelect: integer;
      ProfileOption: integer;
      MicrophoneOption: integer;
      MicrophoneSelect: integer;
      MicrophoneOptions: array of integer;
      SelectedMicrophones: array[0..UIni.IMaxPlayerCount-1] of integer; //0 is without microphone
      CountIndex: integer; //position in IPlayers
      ActivePlayers: integer; //number of players that are going to sing
      ProfileOptions: array of integer;
      SelectedProfiles: array[0..UIni.IMaxPlayerCount-1] of integer;
      Drafts: array[0..UIni.IMaxPlayerCount-1] of TPlayerDraft; //values of the players without profile
      PlayerCurrent: array [0..UIni.IMaxPlayerCount-1] of integer;
      PlayerCurrentMicrophone: array [0..UIni.IMaxPlayerCount-1] of integer;
      MicrophoneText: integer; //channel and device of the selected microphone
      procedure ChangeSelectPlayerPosition(Player: integer);
      procedure RefreshPlayers();
      procedure RefreshProfile();
      procedure SetPlayerAvatar(Player: integer);
      procedure UpdateMicrophoneOptions();
      procedure UpdateMicrophoneText();
      procedure UpdateProfileOptions();
      procedure UpdatePlayersCount();
      procedure SetPlayerMicrophone(Player: integer);
      procedure SelectPlayer(Player: integer);
      procedure SelectProfile(Profile: integer);
      procedure SaveDraft();
      procedure LoadProfile();
      procedure CheckProfile();
      function GetFreeMicrophone(): integer;
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      function ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean; override;
      procedure OnShow; override;
      function Draw: boolean; override;
  end;

implementation

uses
  Math,
  sdl2,
  SysUtils,
  UAvatars,
  UCommon,
  UGraphic,
  ULanguage,
  ULog,
  UNote,
  URecord,
  UThemes,
  UUnicodeUtils;

function TScreenPlayerSelector.ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean;
var
  I, MouseX, MouseY: integer;
  AvatarClicked: boolean;
begin
  MouseX := X;
  MouseY := Y;
  Self.TransferMouseCords(MouseX, MouseY);
  if (MouseButton = 0) or (BtnDown and (MouseButton = SDL_BUTTON_LEFT)) then //without button is a mouse movement
    for I := 0 to Self.ActivePlayers - 1 do
      if InRegion(MouseX, MouseY, Self.Statics[Self.PlayerCurrent[I]].GetMouseOverArea()) then
      begin
        Self.Interaction := 1;
        if I <> Self.PlayerIndex then
          Self.SelectPlayer(I);

        Exit(true);
      end;
  if Self.ParseAvatarMouse(MouseButton, BtnDown, MouseX, MouseY, 7, AvatarClicked) then
  begin
    Self.CheckProfile();
    Exit(true);
  end;
  if BtnDown and InRegion(MouseX, MouseY, Self.Button[Self.PlayerSelect].GetMouseOverArea()) and
     ((MouseButton = SDL_BUTTON_WHEELDOWN) or (MouseButton = SDL_BUTTON_WHEELUP)) then
  begin
    Self.Interaction := 1;
    Self.ParseInput(IfThen(MouseButton = SDL_BUTTON_WHEELDOWN, SDLK_RIGHT, SDLK_LEFT), 0, true);
    Exit(true);
  end;
  Result := inherited ParseMouse(MouseButton, BtnDown, X, Y);
end;

function TScreenPlayerSelector.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  I, J, NewAvatar, NewPlayer: integer;
begin
  Result := true;
  if not PressedDown then
    Exit;

  if (Self.Interaction = 4) and IsPrintableChar(CharCode) then
  begin
    if Length(Self.Button[Self.PlayerName].Text[0].Text) < 12 then
    begin
      Self.Button[Self.PlayerName].Text[0].Text := Self.Button[Self.PlayerName].Text[0].Text + UCS4ToUTF8String(CharCode);
      Self.Names[Self.PlayerIndex] := Self.Button[Self.PlayerName].Text[0].Text;
      Self.Text[Self.PlayerCurrentText[Self.PlayerIndex]].Text := Self.Names[Self.PlayerIndex];
      Self.CheckProfile();
    end;
    Exit;
  end;

  if (Self.Interaction <> 4) and (UCS4UpperCase(CharCode) = Ord('R')) and
     (Length(Self.PlayerAvatarButton) > 1) then
  begin
    Randomize();
    repeat //another photo different from the current one
      NewAvatar := Random(High(Self.PlayerAvatarButton)) + 1;
    until (NewAvatar <> Self.AvatarTarget) or (High(Self.PlayerAvatarButton) = 1);
    Self.SkipTo(NewAvatar);
    Self.CheckProfile();
    Exit;
  end;

  case PressedKey of
    SDLK_BACKSPACE:
      if Self.Interaction = 4 then
      begin
        Self.Button[Self.PlayerName].Text[0].DeleteLastLetter();
        Self.Names[Self.PlayerIndex] := Self.Button[Self.PlayerName].Text[0].Text;
        Self.Text[Self.PlayerCurrentText[Self.PlayerIndex]].Text := Self.Names[Self.PlayerIndex];
      end
      else
        Self.FadeTo(UGraphic.ScreenSong.ReturnScreen);
    SDLK_ESCAPE:
      Self.FadeTo(UGraphic.ScreenSong.ReturnScreen);
    SDLK_RETURN:
      if Self.Interaction = 8 then
      begin
        for I := 0 to Self.ActivePlayers - 1 do
          if Self.SelectedMicrophones[I] = 0 then
          begin
            UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('ERROR_MICROPHONE_MISSING'));
            Exit;
          end;

        for I := 0 to Self.ActivePlayers - 1 do
          for J := 0 to I - 1 do
            if Self.Num[I] = Self.Num[J] then
            begin
              UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_PLAYER_COLOR_USED'));
              Exit;
            end;

        UIni.Ini.SavePlayers(Self.CountIndex, Self.Names, Self.Num, Self.Levels, Self.PlayerAvatarButtonMD5, Self.PlayerAvatars, Self.SelectedMicrophones);
        UNote.PlayersPlay := Self.ActivePlayers;
        UAvatars.GetAvatarsList().LoadConfig();
        Self.FadeTo(@UGraphic.ScreenSing);
      end;
    SDLK_DOWN: Self.InteractNext();
    SDLK_UP: Self.InteractPrev();
    SDLK_LEFT, SDLK_RIGHT:
    begin
      if Self.Interaction in [0, 2, 3, 5, 6] then //options with a list of values
        if PressedKey = SDLK_RIGHT then
          Self.InteractInc()
        else
          Self.InteractDec();

      case Self.Interaction of
        0:
          Self.UpdatePlayersCount();
        1:
        begin
          NewPlayer := Self.PlayerIndex + IfThen(PressedKey = SDLK_RIGHT, 1, -1);
          if (NewPlayer >= 0) and (NewPlayer < Self.ActivePlayers) then
            Self.SelectPlayer(NewPlayer);
        end;
        2:
        begin
          Self.SelectedMicrophones[Self.PlayerIndex] := Self.MicrophoneOptions[Self.MicrophoneOption];
          Self.SetPlayerMicrophone(Self.PlayerIndex);
          Self.UpdateMicrophoneText();
        end;
        3:
          if Self.SelectedProfiles[Self.PlayerIndex] <> Self.ProfileOptions[Self.ProfileOption] then
            Self.SelectProfile(Self.ProfileOptions[Self.ProfileOption]);
        5:
        begin
          Self.Num[Self.PlayerIndex] := Self.ColorIndex + 1;
          Self.PlayerColorButton(Self.Num[Self.PlayerIndex]);
          Self.SelectsS[Self.PlayerColor].SetSelect(true);
        end;
        6:
          Self.Levels[Self.PlayerIndex] := Self.LevelIndex;
        7:
          Self.MoveAvatar(PressedKey = SDLK_RIGHT);
        8: //button without values to change, move to the next or previous element
          if PressedKey = SDLK_RIGHT then
            Self.InteractNext()
          else
            Self.InteractPrev();
      end;
    end;
  end;
  Self.CheckProfile();
end;

procedure TScreenPlayerSelector.ChangeSelectPlayerPosition(Player: integer);
begin
  Self.Button[Self.PlayerSelect].X := UThemes.Theme.PlayerSelector.PlayerSelect[Player].X + UThemes.Theme.PlayerSelector.PlayerSelectCurrent.X;
  Self.Button[Self.PlayerSelect].Y := UThemes.Theme.PlayerSelector.PlayerSelect[Player].Y + UThemes.Theme.PlayerSelector.PlayerSelectCurrent.Y;
end;

procedure TScreenPlayerSelector.RefreshPlayers();
var
  I: integer;
begin
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.Text[Self.PlayerCurrentText[I]].Text := Self.Names[I];
    Self.SetPlayerMicrophone(I);
  end;

  Self.RefreshProfile();
  Self.AvatarTarget := Self.PlayerAvatars[Self.PlayerIndex];
  Self.AvatarCurrent := Self.AvatarTarget;
end;

procedure TScreenPlayerSelector.RefreshProfile();
begin
  Self.Button[Self.PlayerAvatarButton[0]].Texture.TexNum := UAvatars.GetAvatarsList().GetPlayersNo()[Self.PlayerIndex + 1].TexNum;
  Self.Button[Self.PlayerName].Text[0].Text := Self.Names[Self.PlayerIndex];
  Self.SelectsS[Self.PlayerSelectLevel].SetSelectOpt(Self.Levels[Self.PlayerIndex]);
  Self.ChangeSelectPlayerPosition(Self.PlayerIndex);
  Self.PlayerColorButton(Self.Num[Self.PlayerIndex]);
  Self.SelectsS[Self.PlayerColor].SetSelectOpt(Self.Num[Self.PlayerIndex] - 1);
  Self.UpdateMicrophoneOptions();
  Self.UpdateProfileOptions();
  if Self.Interaction = 4 then Self.Button[Self.PlayerName].SetSelect(true);
  if Self.Interaction = 5 then Self.SelectsS[Self.PlayerColor].SetSelect(true);
  if Self.Interaction = 6 then Self.SelectsS[Self.PlayerSelectLevel].SetSelect(true);
  if Self.Interaction = 7 then Self.Button[Self.PlayerAvatar].SetSelect(true);
end;

{ Return the last microphone used by current player if it is available, otherwise the first available one or 0 if there are none }
function TScreenPlayerSelector.GetFreeMicrophone(): integer;
var
  Microphone: integer;
  FreeMicrophones: TIntegerDynArray;
begin
  FreeMicrophones := URecord.AudioInputProcessor.GetFreeMicrophones(Self.SelectedMicrophones, Self.PlayerIndex);
  for Microphone in FreeMicrophones do
    if Microphone = UIni.Ini.PlayersMicrophones[Self.PlayerIndex] then
      Exit(Microphone);

  if Length(FreeMicrophones) > 0 then
    Result := FreeMicrophones[0]
  else
    Result := 0;
end;

{ Fill the microphone options with the free microphone profiles }
procedure TScreenPlayerSelector.UpdateMicrophoneOptions();
var
  I: integer;
  FreeMicrophones: TIntegerDynArray;
  Options: array of UTF8String;
begin
  FreeMicrophones := URecord.AudioInputProcessor.GetFreeMicrophones(Self.SelectedMicrophones, Self.PlayerIndex);
  SetLength(Options, Length(FreeMicrophones) + 1);
  SetLength(Self.MicrophoneOptions, Length(FreeMicrophones) + 1);
  Options[0] := '-';
  Self.MicrophoneOptions[0] := 0;
  Self.MicrophoneOption := 0;
  for I := 1 to High(Options) do
  begin
    Options[I] := IntToStr(FreeMicrophones[I - 1]);
    Self.MicrophoneOptions[I] := FreeMicrophones[I - 1];
    if Self.SelectedMicrophones[Self.PlayerIndex] = FreeMicrophones[I - 1] then
      Self.MicrophoneOption := I;
  end;
  Self.UpdateSelectSlideOptions(UThemes.Theme.PlayerSelector.SelectMicrophone, Self.MicrophoneSelect, Options, Self.MicrophoneOption);
  Self.UpdateMicrophoneText();
end;

{ Show the channel and the device of the selected microphone next to its number }
procedure TScreenPlayerSelector.UpdateMicrophoneText();
var
  Microphone: integer;
begin
  Microphone := Self.SelectedMicrophones[Self.PlayerIndex];
  Self.Text[Self.MicrophoneText].Visible := Microphone > 0;
  Self.Text[Self.MicrophoneText].Text := URecord.AudioInputProcessor.GetMicrophoneDescription(Microphone);
end;

{ Prepare the players added or removed with the selected number of players.
  The user profile and the microphone of the removed ones are released }
procedure TScreenPlayerSelector.UpdatePlayersCount();
var
  I, CurrentPlayer, PreviousPlayers: integer;
begin
  CurrentPlayer := Self.PlayerIndex;
  PreviousPlayers := Self.ActivePlayers;
  Self.ActivePlayers := StrToInt(UIni.IPlayers[Self.CountIndex]);
  for I := Min(PreviousPlayers, Self.ActivePlayers) to Max(PreviousPlayers, Self.ActivePlayers) - 1 do
  begin
    Self.PlayerIndex := I;
    Self.SelectedMicrophones[I] := IfThen(I < Self.ActivePlayers, Self.GetFreeMicrophone(), 0);
    Self.SelectProfile(IfThen(I < Self.ActivePlayers, I + 1, 0)); //added players use the profile with their number
    if Self.ProfileOption = 0 then //remove the profile because it's already assigned to another player or doesn't exist
      Self.SelectProfile(0);
  end;
  Self.PlayerIndex := Min(CurrentPlayer, Self.ActivePlayers - 1);
  Self.RefreshPlayers();
end;

{ Show the number of the selected microphone below the name of the player }
procedure TScreenPlayerSelector.SetPlayerMicrophone(Player: integer);
begin
  Self.Text[Self.PlayerCurrentMicrophone[Player]].Visible := Self.SelectedMicrophones[Player] > 0;
  Self.Text[Self.PlayerCurrentMicrophone[Player]].Text := ULanguage.Language.Translate('C_MICROPHONE') + ' ' + IntToStr(Self.SelectedMicrophones[Player]);
end;

procedure TScreenPlayerSelector.UpdateProfileOptions();
var
  I, J, N: integer;
  Available: boolean;
  Options: array of UTF8String;
begin
  SetLength(Options, 1);
  SetLength(Self.ProfileOptions, 1);
  Options[0] := ULanguage.Language.Translate('SING_PLAYER_NO_PROFILE');
  Self.ProfileOptions[0] := 0;
  Self.ProfileOption := 0;
  for I := 0 to UIni.MaxProfiles do
    if Trim(UIni.Ini.ProfilesNames[I]) <> '' then
    begin
      Available := true;
      for J := 0 to UIni.IMaxPlayerCount - 1 do
        if (J <> Self.PlayerIndex) and (Self.SelectedProfiles[J] = I + 1) then
        begin
          Available := false;
          Break;
        end;
      if not Available then
        Continue;
      N := Length(Options);
      SetLength(Options, N + 1);
      SetLength(Self.ProfileOptions, N + 1);
      Options[N] := IntToStr(I + 1);
      Self.ProfileOptions[N] := I + 1;
      if Self.SelectedProfiles[Self.PlayerIndex] = I + 1 then
        Self.ProfileOption := N;
    end;
  Self.UpdateSelectSlideOptions(UThemes.Theme.PlayerSelector.SelectProfile, Self.ProfileSelect, Options, Self.ProfileOption);
end;

{ Keep the values of a player without profile to restore them if it leaves the selected profile }
procedure TScreenPlayerSelector.SaveDraft();
begin
  if Self.SelectedProfiles[Self.PlayerIndex] > 0 then
    Exit;

  Self.Drafts[Self.PlayerIndex].Name := Self.Names[Self.PlayerIndex];
  Self.Drafts[Self.PlayerIndex].Color := Self.Num[Self.PlayerIndex];
  Self.Drafts[Self.PlayerIndex].Level := Self.Levels[Self.PlayerIndex];
  Self.Drafts[Self.PlayerIndex].Avatar := Self.PlayerAvatars[Self.PlayerIndex];
end;

procedure TScreenPlayerSelector.SelectPlayer(Player: integer);
begin
  Self.PlayerIndex := Player;
  Self.RefreshProfile();
  Self.SkipTo(Self.PlayerAvatars[Player]);
end;

procedure TScreenPlayerSelector.SelectProfile(Profile: integer);
begin
  Self.SaveDraft();
  Self.SelectedProfiles[Self.PlayerIndex] := Profile;
  Self.LoadProfile();
end;

{ Show the saved values of the selected profile or the last ones used without profile }
procedure TScreenPlayerSelector.LoadProfile();
var
  P: integer;
begin
  P := Self.SelectedProfiles[Self.PlayerIndex] - 1;
  if P < 0 then
  begin
    Self.Names[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex].Name;
    Self.Num[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex].Color;
    Self.Levels[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex].Level;
    Self.PlayerAvatars[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex].Avatar;
  end
  else
  begin
    if (UIni.Ini.ProfilesColors[P] < 0) or (UIni.Ini.ProfilesColors[P] >= Length(UIni.PlayerColors)) or
       (UIni.Ini.ProfilesLevels[P] < 0) or (UIni.Ini.ProfilesLevels[P] > High(UIni.IDifficulty)) or
       ((UIni.Ini.ProfilesAvatars[P] <> '') and (Self.GetAvatarIndex(UIni.Ini.ProfilesAvatars[P]) = 0)) then
      ULog.Log.LogWarn('Profile contains unavailable values: ' + IntToStr(P + 1), 'TScreenPlayerSelector.LoadProfile');
    Self.Names[Self.PlayerIndex] := UIni.Ini.ProfilesNames[P];
    Self.Num[Self.PlayerIndex] := EnsureRange(UIni.Ini.ProfilesColors[P] + 1, 1, Length(UIni.PlayerColors));
    Self.Levels[Self.PlayerIndex] := EnsureRange(UIni.Ini.ProfilesLevels[P], 0, High(UIni.IDifficulty));
    Self.PlayerAvatars[Self.PlayerIndex] := Self.GetAvatarIndex(UIni.Ini.ProfilesAvatars[P]);
  end;
  Self.RefreshProfile();
  Self.SkipTo(Self.PlayerAvatars[Self.PlayerIndex]);
  Self.Text[Self.PlayerCurrentText[Self.PlayerIndex]].Text := Self.Names[Self.PlayerIndex];
end;

{ Select the available profile with the same values as current player or no profile if there are none }
procedure TScreenPlayerSelector.CheckProfile();
var
  Profile, Found: integer;
begin
  Found := 0;
  for Profile in Self.ProfileOptions do
    if
      (Profile > 0)
      and (Self.Names[Self.PlayerIndex] = UIni.Ini.ProfilesNames[Profile - 1])
      and (Self.Num[Self.PlayerIndex] = EnsureRange(UIni.Ini.ProfilesColors[Profile - 1] + 1, 1, Length(UIni.PlayerColors)))
      and (Self.Levels[Self.PlayerIndex] = EnsureRange(UIni.Ini.ProfilesLevels[Profile - 1], 0, High(UIni.IDifficulty)))
      and (Self.PlayerAvatars[Self.PlayerIndex] = Self.GetAvatarIndex(UIni.Ini.ProfilesAvatars[Profile - 1]))
    then
    begin
      Found := Profile;
      if Found = Self.SelectedProfiles[Self.PlayerIndex] then
        Exit;
    end;

  if Found <> Self.SelectedProfiles[Self.PlayerIndex] then
  begin
    Self.SelectedProfiles[Self.PlayerIndex] := Found;
    Self.UpdateProfileOptions();
  end;
end;

constructor TScreenPlayerSelector.Create;
var
  I: integer;
begin
  inherited Create;

  Self.LoadFromTheme(UThemes.Theme.PlayerSelector);
  Self.PlayersCount := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectPlayersCount, Self.CountIndex, UIni.IPlayers);
  Self.PlayerSelect := Self.AddButton(UThemes.Theme.PlayerSelector.PlayerSelectCurrent);
  Self.Button[Self.PlayerSelect].Texture.Alpha := 0; //the selected player is highlighted with its color, see SetPlayerAvatar

  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.PlayerCurrentAvatar[I] := Self.AddStatic(UThemes.Theme.PlayerSelector.PlayerSelectAvatar[I]);
    Self.PlayerCurrent[I] := Self.AddStatic(UThemes.Theme.PlayerSelector.PlayerSelect[I]);
    Self.PlayerCurrentText[I] := Self.AddText(UThemes.Theme.PlayerSelector.PlayerSelectText[I]);
    Self.PlayerCurrentMicrophone[I] := Self.AddText(UThemes.Theme.PlayerSelector.PlayerSelectMicrophone[I]);
  end;
  Self.MicrophoneText := Self.AddText(UThemes.Theme.PlayerSelector.MicrophoneText);

  Self.MicrophoneSelect := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectMicrophone, Self.MicrophoneOption, ['']);
  Self.ProfileSelect := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectProfile, Self.ProfileOption, ['']);
  Self.PlayerName := Self.AddButton(UThemes.Theme.PlayerSelector.PlayerButtonName);
  Self.Button[Self.PlayerName].Text[0].Writable := true;
  Self.PlayerColor := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectPlayerColor, Self.ColorIndex, UIni.PlayerColors, 'C_COLOR_');
  Self.PlayerSelectLevel := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectPlayerLevel, Self.LevelIndex, UIni.IDifficulty, 'OPTION_VALUE_');
  Self.PlayerAvatar := Self.AddButton(UThemes.Theme.PlayerSelector.PlayerButtonAvatar);
  Self.SingButton := Self.AddButton(UThemes.Theme.PlayerSelector.SingButton);
  Self.GenerateAvatars();
end;

procedure TScreenPlayerSelector.OnShow;
var
  I: integer;
  Microphones: TIntegerDynArray;
begin
  inherited;

  Self.CountIndex := UIni.Ini.Players;
  Self.SelectsS[Self.PlayersCount].SetSelectOpt(Self.CountIndex);
  Self.ActivePlayers := StrToInt(UIni.IPlayers[Self.CountIndex]);
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.SelectedMicrophones[I] := 0;
    Self.SelectedProfiles[I] := 0;
  end;
  Microphones := URecord.AudioInputProcessor.AssignMicrophones(UIni.Ini.PlayersMicrophones, Self.ActivePlayers);

  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.Names[I] := ULanguage.Language.Translate('OPTION_PLAYER_' + IntToStr(I + 1));
    Self.Num[I] := UIni.Ini.GetDefaultPlayerColor(I);
    Self.Levels[I] := 0;
    Self.PlayerAvatars[I] := 0;
    Self.PlayerIndex := I;
    Self.SaveDraft();
    if I < Self.ActivePlayers then
    begin
      Self.SelectedMicrophones[I] := Microphones[I];
      if UIni.Ini.Name[I] <> 'Player' + IntToStr(I + 1) then //players never saved keep the translated name
        Self.Names[I] := UIni.Ini.Name[I];
      Self.Num[I] := EnsureRange(UIni.Ini.PlayerColor[I], 1, Length(UIni.PlayerColors));
      Self.Levels[I] := EnsureRange(UIni.Ini.PlayerLevel[I], 0, High(UIni.IDifficulty));
      Self.PlayerAvatars[I] := Self.GetAvatarIndex(UIni.Ini.PlayerAvatar[I]);
      Self.UpdateProfileOptions();
      Self.CheckProfile();
    end;
  end;
  Self.PlayerIndex := 0;
  Self.RefreshPlayers();
  Self.Interaction := 8;
  Self.Button[Self.PlayerSelect].Selected := false;
end;

function TScreenPlayerSelector.Draw(): boolean;
var
  I: integer;
begin
  for I := 0 to UIni.IMaxPlayerCount - 1 do
    Self.SetPlayerAvatar(I);

  Result := inherited Draw();
end;

procedure TScreenPlayerSelector.SetPlayerAvatar(Player: integer);
var
  Intensity: real;
  Col: TRGB;
begin
  Col := GetPlayerColor(Self.Num[Player]);
  Self.Statics[Self.PlayerCurrent[Player]].Texture.ColR := Col.R;
  Self.Statics[Self.PlayerCurrent[Player]].Texture.ColG := Col.G;
  Self.Statics[Self.PlayerCurrent[Player]].Texture.ColB := Col.B;
  if Self.PlayerAvatars[Player] = 0 then
  begin
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture := UAvatars.GetAvatarsList().GetPlayersNo()[Player + 1];
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.ColR := Col.R;
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.ColG := Col.G;
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.ColB := Col.B;
  end
  else
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture := Self.Button[Self.PlayerAvatarButton[Self.PlayerAvatars[Player]]].Texture;

  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.X := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].X;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.Y := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].Y;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.W := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].W;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.H := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].H;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.Z := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].Z;
  Intensity := IfThen(Player <> Self.PlayerIndex, 0.5, IfThen(Self.Interaction = 1, 1.0, 0.9));
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.Int := Intensity;
  Self.Statics[Self.PlayerCurrent[Player]].Texture.Int := Intensity;
  Self.Text[Self.PlayerCurrentText[Player]].Int := Intensity;
  Self.Text[Self.PlayerCurrentMicrophone[Player]].Int := Intensity;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Visible := Player < Self.ActivePlayers;
  Self.Statics[Self.PlayerCurrent[Player]].Visible := Player < Self.ActivePlayers;
  Self.Text[Self.PlayerCurrentText[Player]].Visible := Player < Self.ActivePlayers;
end;

end.
