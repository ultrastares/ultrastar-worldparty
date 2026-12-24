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
  dglOpenGL,
  SysUtils,
  sdl2,
  UDisplay,
  UFiles,
  md5,
  UMenu,
  UIni,
  UMusic,
  UNote,
  UScreenScore,
  UScreenPlayerSelectorBase,
  UScreenSingController,
  ULog,
  UTexture,
  UThemes;

type
  TPlayerDraft = record
    Initialized: boolean;
    Name: UTF8String;
    Color, Level, Avatar: integer;
  end;

  TScreenPlayerSelector = class(UScreenPlayerSelectorBase.TScreenPlayerSelectorBase)
    private
      CountIndex: integer;
      PlayerSelect:  cardinal;
      SingButton: integer;
      ProfileSelect, SaveProfileButton, ExitButton: integer;
      ProfileOption: integer;
      ProfileOptions: array of integer;
      SelectedProfiles: array[0..UIni.IMaxPlayerCount-1] of integer;
      Drafts: array[0..UIni.IMaxPlayerCount-1, 0..UIni.MaxProfiles+1] of TPlayerDraft;
      PlayerCurrent:       array [0..UIni.IMaxPlayerCount-1] of integer;
      procedure ChangeSelectPlayerPosition(Player: integer);
      procedure RefreshPlayers();
      procedure RefreshProfile();
      procedure RefreshColor();
      procedure SetPlayerAvatar(Player: integer);
      procedure UpdateProfileOptions();
      procedure SelectProfile(Profile: integer);
      procedure SaveDraft();
      procedure UpdateSaveProfileButton();
      procedure SaveProfile();
      function ColorsAreUnique(): boolean;
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      function ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean; override;
      procedure OnShow; override;
      function NoRepeatColors(ColorP: integer; CurrentInteraction: integer; Pos: integer):integer;
    protected
      procedure SkipTo(Target: cardinal); override;
  end;

implementation

uses
  Classes,
  Math,
  UAvatars,
  UCommon,
  UGraphic,
  ULanguage,
  UMenuButton,
  UPath,
  USkins,
  USongs,
  UTime,
  UUnicodeUtils;

function TScreenPlayerSelector.ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean;
var
  I, MouseX, MouseY: integer;
  AvatarClicked: boolean;
begin
  MouseX := X;
  MouseY := Y;
  Self.TransferMouseCords(MouseX, MouseY);
  if BtnDown and (MouseButton = SDL_BUTTON_LEFT) then
    for I := 0 to StrToInt(UIni.IPlayers[Self.CountIndex]) - 1 do
      if InRegion(MouseX, MouseY, Self.Statics[Self.PlayerCurrent[I]].GetMouseOverArea()) then
      begin
        Self.PlayerIndex := I;
        Self.Interaction := 1;
        Self.RefreshProfile();
        Self.SkipTo(Self.PlayerAvatars[I]);
        Exit(true);
      end;
  if Self.ParseAvatarMouse(MouseButton, BtnDown, MouseX, MouseY, 6, AvatarClicked) then
  begin
    if AvatarClicked then
      Self.UpdateSaveProfileButton();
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
  CurrentAvatar, I, J, PrevAvatar, NewPlayer, PreviousOption: integer;
begin
  Result := true;
  if not PressedDown then
    Exit;

  if (Self.Interaction = 3) and IsPrintableChar(CharCode) then
  begin
    if Length(Self.Button[Self.PlayerName].Text[0].Text) < 12 then
    begin
      Self.Button[Self.PlayerName].Text[0].Text := Self.Button[Self.PlayerName].Text[0].Text + UCS4ToUTF8String(CharCode);
      Self.Names[Self.PlayerIndex] := Self.Button[Self.PlayerName].Text[0].Text;
      Self.Text[Self.PlayerCurrentText[Self.PlayerIndex]].Text := Self.Names[Self.PlayerIndex];
      Self.UpdateSaveProfileButton();
    end;
    Exit;
  end;

  if (Self.Interaction <> 3) and (UCS4UpperCase(CharCode) = Ord('R')) and
     (Length(Self.PlayerAvatarButton) > 1) then
  begin
    Randomize();
    PrevAvatar := Self.AvatarTarget;
    if (PrevAvatar > 0) and (Length(Self.PlayerAvatarButton) > 2) then
      CurrentAvatar := Random(Length(Self.PlayerAvatarButton) - 2) + 1
    else
      CurrentAvatar := Random(Length(Self.PlayerAvatarButton) - 1) + 1;
    if (PrevAvatar > 0) and (Length(Self.PlayerAvatarButton) > 2) and
       (CurrentAvatar >= PrevAvatar) then
      Inc(CurrentAvatar);
    Self.SkipTo(CurrentAvatar);
    Self.UpdateSaveProfileButton();
    Exit;
  end;

  case PressedKey of
    SDLK_BACKSPACE:
      if Self.Interaction = 3 then
      begin
        Self.Button[Self.PlayerName].Text[0].DeleteLastLetter();
        Self.Names[Self.PlayerIndex] := Self.Button[Self.PlayerName].Text[0].Text;
        Self.Text[Self.PlayerCurrentText[Self.PlayerIndex]].Text := Self.Names[Self.PlayerIndex];
        Self.UpdateSaveProfileButton();
      end
      else
        Self.FadeTo(@UGraphic.ScreenSong);
    SDLK_ESCAPE:
      Self.FadeTo(@UGraphic.ScreenSong);
    SDLK_RETURN:
      case Self.Interaction of
        7: Self.SaveProfile();
        8:
        begin
          for I := 0 to StrToInt(UIni.IPlayers[Self.CountIndex]) - 1 do
            for J := 0 to I - 1 do
              if Self.Num[I] = Self.Num[J] then
              begin
                UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_PLAYER_COLOR_USED'));
                Exit;
              end;

          UIni.Ini.SavePlayers(Self.CountIndex, Self.Names, Self.Num, Self.Levels, Self.PlayerAvatarButtonMD5, Self.PlayerAvatars);
          UNote.PlayersPlay := StrToInt(UIni.IPlayers[UIni.Ini.Players]);
          UAvatars.GetAvatarsList().LoadConfig();
          Self.FadeTo(@UGraphic.ScreenSing);
        end;
        9: Self.FadeTo(@UGraphic.ScreenSong);
      end;
    SDLK_DOWN: Self.InteractNext();
    SDLK_UP: Self.InteractPrev();
    SDLK_LEFT, SDLK_RIGHT:
      case Self.Interaction of
        0:
        begin
          if PressedKey = SDLK_RIGHT then Self.InteractInc()
          else Self.InteractDec();
          Self.RefreshPlayers();
        end;
        1:
        begin
          NewPlayer := Self.PlayerIndex + IfThen(PressedKey = SDLK_RIGHT, 1, -1);
          if (NewPlayer >= 0) and (NewPlayer < StrToInt(UIni.IPlayers[Self.CountIndex])) then
          begin
            Self.PlayerIndex := NewPlayer;
            Self.RefreshProfile();
            Self.SkipTo(Self.PlayerAvatars[Self.PlayerIndex]);
          end;
        end;
        2:
        begin
          PreviousOption := Self.ProfileOption;
          if PressedKey = SDLK_RIGHT then Self.InteractInc()
          else Self.InteractDec();
          if PreviousOption <> Self.ProfileOption then
            Self.SelectProfile(Self.ProfileOptions[Self.ProfileOption]);
        end;
        4:
        begin
          if PressedKey = SDLK_RIGHT then Self.InteractInc()
          else Self.InteractDec();
          Self.Num[Self.PlayerIndex] := Self.APlayerColor[Self.ColorIndex];
          Self.RefreshColor();
          Self.SetPlayerAvatar(Self.PlayerIndex);
          Self.UpdateSaveProfileButton();
        end;
        5:
        begin
          if PressedKey = SDLK_RIGHT then Self.InteractInc()
          else Self.InteractDec();
          Self.Levels[Self.PlayerIndex] := Self.LevelIndex;
          Self.UpdateSaveProfileButton();
        end;
        6:
        begin
          Self.MoveAvatar(PressedKey = SDLK_RIGHT);
          Self.UpdateSaveProfileButton();
        end;
      end;
  end;
end;

procedure TScreenPlayerSelector.ChangeSelectPlayerPosition(Player: integer);
begin
  Self.Button[Self.PlayerSelect].X := UThemes.Theme.PlayerSelector.PlayerSelect[Player].X + UThemes.Theme.PlayerSelector.PlayerSelectCurrent.X;
  Self.Button[Self.PlayerSelect].Y := UThemes.Theme.PlayerSelector.PlayerSelect[Player].Y;
end;

procedure TScreenPlayerSelector.RefreshPlayers();
var
  Count, I, J, PreviousPlayer: integer;
  DesCol: TRGB;
  DuplicateProfile: boolean;
begin
  Count := StrToInt(UIni.IPlayers[Self.CountIndex]);
  DuplicateProfile := false;
  while (PlayerIndex > Count-1) do
    PlayerIndex := PlayerIndex - 1;

  PreviousPlayer := Self.PlayerIndex;
  for I := 0 to Count - 1 do
    for J := 0 to I - 1 do
      if (Self.SelectedProfiles[I] <> 0) and
         (Self.SelectedProfiles[I] = Self.SelectedProfiles[J]) then
      begin
        Self.PlayerIndex := I;
        Self.SelectProfile(0);
        DuplicateProfile := true;
        Break;
      end;
  Self.PlayerIndex := PreviousPlayer;

  for I := 0 to UIni.IMaxPlayerCount-1 do
  begin
    Statics[PlayerCurrent[I]].Visible := I < Count;
    Text[PlayerCurrentText[I]].Visible := I < Count;
    Statics[PlayerCurrentAvatar[I]].Visible := I < Count;
  end;

  for I := 0 to Count -1 do
  begin
    DesCol := GetPlayerColor(Num[I]);
    Statics[PlayerCurrent[I]].Texture.ColR := DesCol.R;
    Statics[PlayerCurrent[I]].Texture.ColG := DesCol.G;
    Statics[PlayerCurrent[I]].Texture.ColB := DesCol.B;
    Text[PlayerCurrentText[I]].Text := Names[I];
    SetPlayerAvatar(I);
  end;

  RefreshProfile();
  AvatarTarget := PlayerAvatars[PlayerIndex];
  AvatarCurrent := AvatarTarget;
  if DuplicateProfile then
    UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_PLAYER_PROFILE_RESET'));
end;

procedure TScreenPlayerSelector.RefreshProfile();
var
  ITmp: array of UTF8String;
  I: integer;
begin
  Self.Button[Self.PlayerAvatarButton[0]].Texture.TexNum := UAvatars.GetAvatarsList().GetPlayersNo()[PlayerIndex + 1].TexNum;
  Button[PlayerName].Text[0].Text := Names[PlayerIndex];
  SelectsS[PlayerSelectLevel].SetSelectOpt(Levels[PlayerIndex]);
  ChangeSelectPlayerPosition(PlayerIndex);
  PlayerColorButton(Num[PlayerIndex]);
  SetLength(ITmp, Length(PlayerColors));
  SetLength(APlayerColor, Length(PlayerColors));
  for I := 0 to High(PlayerColors) do      //for every color
  begin
    ITmp[I] := ULanguage.Language.Translate('C_COLOR_'+PlayerColors[I]);
    APlayerColor[I] := I + 1;
  end;
  Self.ColorIndex := Self.Num[Self.PlayerIndex] - 1;
  Self.UpdateSelectSlideOptions(UThemes.Theme.PlayerSelector.SelectPlayerColor, Self.PlayerColor, ITmp, Self.ColorIndex);
  Self.UpdateProfileOptions();
  Self.UpdateSaveProfileButton();
  if Self.Interaction = 3 then Self.Button[Self.PlayerName].SetSelect(true);
  if Self.Interaction = 4 then Self.SelectsS[Self.PlayerColor].SetSelect(true);
  if Self.Interaction = 5 then Self.SelectsS[Self.PlayerSelectLevel].SetSelect(true);
  if Self.Interaction = 6 then Self.Button[Self.PlayerAvatar].SetSelect(true);
end;

procedure TScreenPlayerSelector.RefreshColor();
begin
  Self.PlayerColorButton(Self.APlayerColor[Self.ColorIndex]);
  Self.SelectsS[Self.PlayerColor].SetSelect(true);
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
      for J := 0 to StrToInt(UIni.IPlayers[Self.CountIndex]) - 1 do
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

procedure TScreenPlayerSelector.SaveDraft();
var
  P: integer;
begin
  P := Self.SelectedProfiles[Self.PlayerIndex];
  Self.Drafts[Self.PlayerIndex, P].Initialized := true;
  Self.Drafts[Self.PlayerIndex, P].Name := Self.Names[Self.PlayerIndex];
  Self.Drafts[Self.PlayerIndex, P].Color := Self.Num[Self.PlayerIndex];
  Self.Drafts[Self.PlayerIndex, P].Level := Self.Levels[Self.PlayerIndex];
  Self.Drafts[Self.PlayerIndex, P].Avatar := Self.PlayerAvatars[Self.PlayerIndex];
end;

procedure TScreenPlayerSelector.SelectProfile(Profile: integer);
var
  I, P: integer;
begin
  if Profile <> 0 then
    for I := 0 to StrToInt(UIni.IPlayers[Self.CountIndex]) - 1 do
      if (I <> Self.PlayerIndex) and (Self.SelectedProfiles[I] = Profile) then
      begin
        UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_PLAYER_PROFILE_USED'));
        Self.UpdateProfileOptions();
        Exit;
      end;

  Self.SaveDraft();
  Self.SelectedProfiles[Self.PlayerIndex] := Profile;
  if not Self.Drafts[Self.PlayerIndex, Profile].Initialized then
  begin
    P := Profile - 1;
    if (UIni.Ini.ProfilesColors[P] < 0) or (UIni.Ini.ProfilesColors[P] >= Length(PlayerColors)) or
       (UIni.Ini.ProfilesLevels[P] < 0) or (UIni.Ini.ProfilesLevels[P] > High(UIni.IDifficulty)) or
       (UIni.Ini.ProfilesAvatars[P] < 0) or (UIni.Ini.ProfilesAvatars[P] > High(Self.PlayerAvatarButton)) then
      ULog.Log.LogWarn('Profile contains unavailable values: ' + IntToStr(Profile), 'TScreenPlayerSelector.SelectProfile');
    Self.Drafts[Self.PlayerIndex, Profile].Initialized := true;
    Self.Drafts[Self.PlayerIndex, Profile].Name := UIni.Ini.ProfilesNames[P];
    Self.Drafts[Self.PlayerIndex, Profile].Color := EnsureRange(UIni.Ini.ProfilesColors[P] + 1, 1, Length(PlayerColors));
    Self.Drafts[Self.PlayerIndex, Profile].Level := EnsureRange(UIni.Ini.ProfilesLevels[P], 0, High(UIni.IDifficulty));
    Self.Drafts[Self.PlayerIndex, Profile].Avatar := EnsureRange(UIni.Ini.ProfilesAvatars[P], 0, High(Self.PlayerAvatarButton));
  end;
  Self.Names[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex, Profile].Name;
  Self.Num[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex, Profile].Color;
  Self.Levels[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex, Profile].Level;
  Self.PlayerAvatars[Self.PlayerIndex] := Self.Drafts[Self.PlayerIndex, Profile].Avatar;
  Self.RefreshProfile();
  Self.SkipTo(Self.PlayerAvatars[Self.PlayerIndex]);
  Self.Text[Self.PlayerCurrentText[Self.PlayerIndex]].Text := Self.Names[Self.PlayerIndex];
  Self.SetPlayerAvatar(Self.PlayerIndex);
end;

procedure TScreenPlayerSelector.UpdateSaveProfileButton();
var
  P: integer;
  Changed: boolean;
begin
  P := Self.SelectedProfiles[Self.PlayerIndex] - 1;
  if P < 0 then
    Changed := true
  else
    Changed := (Self.Names[Self.PlayerIndex] <> UIni.Ini.ProfilesNames[P]) or
      (Self.Num[Self.PlayerIndex] <> UIni.Ini.ProfilesColors[P] + 1) or
      (Self.Levels[Self.PlayerIndex] <> UIni.Ini.ProfilesLevels[P]) or
      (Self.PlayerAvatars[Self.PlayerIndex] <> UIni.Ini.ProfilesAvatars[P]);
  Self.Button[Self.SaveProfileButton].Visible := Changed;
  if (not Self.Button[Self.SaveProfileButton].Visible) and (Self.Interaction = 7) then
    Self.InteractNext();
end;

procedure TScreenPlayerSelector.SaveProfile();
var
  P: integer;
begin
  if (Trim(Self.Names[Self.PlayerIndex]) = '') or
     (Pos('|', Self.Names[Self.PlayerIndex]) <> 0) then
  begin
    UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_PLAYER_PROFILE_NAME_REQUIRED'));
    Exit;
  end;
  if UIni.Ini.Filename.IsReadOnly() then
    Exit;
  P := Self.SelectedProfiles[Self.PlayerIndex] - 1;
  if P < 0 then
  begin
    P := 0;
    while (P <= UIni.MaxProfiles) and (Trim(UIni.Ini.ProfilesNames[P]) <> '') do
      Inc(P);
    if P > UIni.MaxProfiles then
    begin
      UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_PLAYER_PROFILE_FULL'));
      Exit;
    end;
    Self.SaveDraft();
  end;
  UIni.Ini.ProfilesNames[P] := Self.Names[Self.PlayerIndex];
  UIni.Ini.ProfilesColors[P] := Self.Num[Self.PlayerIndex] - 1;
  UIni.Ini.ProfilesLevels[P] := Self.Levels[Self.PlayerIndex];
  UIni.Ini.ProfilesAvatars[P] := Self.PlayerAvatars[Self.PlayerIndex];
  UIni.Ini.SaveProfiles(UIni.Ini.ProfilesNames, UIni.Ini.ProfilesColors, UIni.Ini.ProfilesLevels, UIni.Ini.ProfilesAvatars);
  Self.SelectedProfiles[Self.PlayerIndex] := P + 1;
  Self.SaveDraft();
  Self.UpdateProfileOptions();
  Self.UpdateSaveProfileButton();
end;

function TScreenPlayerSelector.ColorsAreUnique(): boolean;
var
  I, J: integer;
begin
  for I := 0 to StrToInt(UIni.IPlayers[Self.CountIndex]) - 1 do
    for J := 0 to I - 1 do
      if Self.Num[I] = Self.Num[J] then
        Exit(false);
  Result := true;
end;

function TScreenPlayerSelector.NoRepeatColors(ColorP:integer; CurrentInteraction:integer; Pos:integer):integer;
var
  Z, Count:integer;
begin
  Count := StrToInt(UIni.IPlayers[Self.CountIndex]);

  if (ColorP > Length(PlayerColors)) then
    ColorP := NoRepeatColors(1, CurrentInteraction, Pos);

  if (ColorP <= 0) then
    ColorP := NoRepeatColors(High(PlayerColors), CurrentInteraction, Pos);

  for Z := Count -1 downto 0 do
  begin
    if (Num[Z] = ColorP) and (Z <> CurrentInteraction) then
      ColorP := NoRepeatColors(ColorP + Pos, CurrentInteraction, Pos)
  end;

  Result := ColorP;

end;

constructor TScreenPlayerSelector.Create;
var
  I: integer;
begin
  inherited Create;

  Self.LoadFromTheme(UThemes.Theme.PlayerSelector);
  Self.PlayersCount := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectPlayersCount, Self.CountIndex, UIni.IPlayers);
  Self.PlayerSelect := Self.AddButton(UThemes.Theme.PlayerSelector.PlayerSelectCurrent);

  for I := 0 to UIni.IMaxPlayerCount -1 do
  begin
    Self.PlayerCurrentAvatar[I] := Self.AddStatic(UThemes.Theme.PlayerSelector.PlayerSelectAvatar[I]);
    Self.PlayerCurrent[I] := Self.AddStatic(UThemes.Theme.PlayerSelector.PlayerSelect[I]);
    Self.PlayerCurrentText[I] := Self.AddText(UThemes.Theme.PlayerSelector.PlayerSelectText[I]);
  end;

  Self.ProfileSelect := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectProfile, Self.ProfileOption, ['']);
  Self.PlayerName := Self.AddButton(UThemes.Theme.PlayerSelector.PlayerButtonName);
  Button[PlayerName].Text[0].Writable := true;
  Self.PlayerColor := AddSelectSlide(UThemes.Theme.PlayerSelector.SelectPlayerColor, Self.ColorIndex, PlayerColors, 'OPTION_VALUE_');
  Self.PlayerSelectLevel := Self.AddSelectSlide(UThemes.Theme.PlayerSelector.SelectPlayerLevel, Self.LevelIndex, UIni.IDifficulty, 'OPTION_VALUE_');
  Self.PlayerAvatar := Self.AddButton(UThemes.Theme.PlayerSelector.PlayerButtonAvatar);
  Self.SaveProfileButton := Self.AddButton(UThemes.Theme.PlayerSelector.SaveProfileButton);
  Self.SingButton := Self.AddButton(UThemes.Theme.PlayerSelector.SingButton);
  Self.ExitButton := Self.AddButton(UThemes.Theme.PlayerSelector.ExitButton);
  Self.GenerateAvatars();
end;

procedure TScreenPlayerSelector.OnShow;
var
  I, J: integer;
begin
  inherited;
  Self.CountIndex := Ini.Players;
  Self.PlayerIndex := 0;
  for I := 0 to UIni.IMaxPlayerCount-1 do
  begin
    for J := 0 to UIni.MaxProfiles + 1 do
      Self.Drafts[I, J] := Default(TPlayerDraft);
    Self.SelectedProfiles[I] := 0;
    Self.Names[I] := ULanguage.Language.Translate('OPTION_PLAYER_' + IntToStr(I + 1));
    Self.Num[I] := I + 1;
    Self.Levels[I] := 0;
    Self.PlayerAvatars[I] := 0;
    Self.PlayerIndex := I;
    Self.SaveDraft();
  end;
  Self.PlayerIndex := 0;
  Self.SelectsS[Self.PlayersCount].SetSelectOpt(Self.CountIndex);
  Self.RefreshPlayers();
  Self.IsScrolling := false;
  Self.Interaction := 8;
  Self.Button[Self.PlayerSelect].Selected := false;
end;

procedure TScreenPlayerSelector.SkipTo(Target: cardinal);
begin
  inherited SkipTo(Target);
  Self.SetPlayerAvatar(Self.PlayerIndex);
end;

procedure TScreenPlayerSelector.SetPlayerAvatar(Player: integer);
var
  Col: TRGB;
begin
  Col := GetPlayerColor(Num[Player]);
  Self.Statics[Self.PlayerCurrent[Player]].Texture.ColR := Col.R;
  Self.Statics[Self.PlayerCurrent[Player]].Texture.ColG := Col.G;
  Self.Statics[Self.PlayerCurrent[Player]].Texture.ColB := Col.B;
  if (PlayerAvatars[Player] = 0) then
  begin
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture := UAvatars.GetAvatarsList().GetPlayersNo()[Player + 1];
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.ColR := Col.R;
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.ColG := Col.G;
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.ColB := Col.B;
  end
  else
    Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture := Button[PlayerAvatarButton[PlayerAvatars[Player]]].Texture;

  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.X := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].X;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.Y := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].Y;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.W := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].W;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.H := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].H;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.Z := UThemes.Theme.PlayerSelector.PlayerSelectAvatar[Player].Z;
  Self.Statics[Self.PlayerCurrentAvatar[Player]].Texture.Int := 1;
end;

end.
