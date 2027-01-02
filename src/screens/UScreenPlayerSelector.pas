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
  UMenu,
  UScreenPlayerSelectorBase;

type
  TPlayerDraft = record
    Name: UTF8String;
    Color, Level, Avatar: integer;
  end;

  TScreenPlayerSelector = class(UScreenPlayerSelectorBase.TScreenPlayerSelectorBase)
    private
      SelectionX, SelectionY: real; //position of ButtonPlayer from the frame of the selected player
      ProfileOption: integer;
      MicrophoneOption: integer;
      MicrophoneOptions: array of integer;
      SelectedMicrophones: array[0..UIni.IMaxPlayerCount-1] of integer; //0 is without microphone
      CountIndex: integer; //position in IPlayers
      ActivePlayers: integer; //number of players that are going to sing
      ProfileOptions: array of integer;
      SelectedProfiles: array[0..UIni.IMaxPlayerCount-1] of integer;
      Drafts: array[0..UIni.IMaxPlayerCount-1] of TPlayerDraft; //values of the players without profile
      ReturnButton: string; //button that opened an options screen, to keep the players that aren't saved yet when it returns from there
      procedure ChangeSelectPlayerPosition(Player: integer);
      procedure RefreshPlayers();
      procedure RefreshProfile();
      procedure SetPlayerAvatar(Player: integer);
      procedure UpdateMicrophoneOptions();
      procedure UpdateMicrophoneText();
      procedure UpdateMicrophones();
      procedure OpenMicrophones();
      procedure LoadPlayers();
      procedure UpdateProfileOptions();
      procedure UpdatePlayersCount();
      procedure SetPlayerMicrophone(Player: integer);
      procedure SelectPlayer(Player: integer);
      procedure SelectProfile(Profile: integer);
      procedure SaveDraft();
      procedure LoadProfile();
      procedure CheckProfile();
      procedure ReloadProfiles();
      procedure Cancel();
      function GetFreeMicrophone(): integer;
    public
      ReturnScreen: PMenu; //screen to go on close, if it isn't set the selected song is sung. It must be set each time the screen is opened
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
  StrUtils,
  SysUtils,
  UAvatars,
  UCommon,
  UGraphic,
  ULanguage,
  ULog,
  UMenuStatic,
  UMenuText,
  UNote,
  URecord,
  UScreenOptionsMicrophones,
  UScreenOptionsProfiles,
  UTexture,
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
      if InRegion(MouseX, MouseY, Self.StaticByName('StaticPlayer'+IntToStr(I + 1)).GetMouseOverArea()) then
      begin
        Self.InteractionName := 'ButtonPlayer';
        if I <> Self.PlayerIndex then
          Self.SelectPlayer(I);

        Exit(true);
      end;
  if Self.ParseAvatarMouse(MouseButton, BtnDown, MouseX, MouseY, AvatarClicked) then
  begin
    Self.CheckProfile();
    Exit(true);
  end;
  if BtnDown and InRegion(MouseX, MouseY, Self.ButtonByName('ButtonPlayer').GetMouseOverArea()) and
     ((MouseButton = SDL_BUTTON_WHEELDOWN) or (MouseButton = SDL_BUTTON_WHEELUP)) then
  begin
    Self.InteractionName := 'ButtonPlayer';
    Self.ParseInput(IfThen(MouseButton = SDL_BUTTON_WHEELDOWN, SDLK_RIGHT, SDLK_LEFT), 0, true);
    Exit(true);
  end;
  Result := inherited ParseMouse(MouseButton, BtnDown, X, Y);
end;

function TScreenPlayerSelector.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  I, J, NewAvatar, NewPlayer: integer;
  UseMicrophones: boolean;
begin
  Result := true;
  if not PressedDown then
    Exit;

  if Self.IsSelected('ButtonName') and IsPrintableChar(CharCode) then
  begin
    if Length(Self.ButtonByName('ButtonName').Text[0].Text) < 12 then
    begin
      Self.ButtonByName('ButtonName').Text[0].Text := Self.ButtonByName('ButtonName').Text[0].Text + UCS4ToUTF8String(CharCode);
      Self.Names[Self.PlayerIndex] := Self.ButtonByName('ButtonName').Text[0].Text;
      Self.TextByName('TextPlayer'+IntToStr(Self.PlayerIndex + 1)).Text := Self.Names[Self.PlayerIndex];
      Self.CheckProfile();
    end;
    Exit;
  end;

  if (not Self.IsSelected('ButtonName')) and (UCS4UpperCase(CharCode) = Ord('R')) and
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
      if Self.IsSelected('ButtonName') then
      begin
        Self.ButtonByName('ButtonName').Text[0].DeleteLastLetter();
        Self.Names[Self.PlayerIndex] := Self.ButtonByName('ButtonName').Text[0].Text;
        Self.TextByName('TextPlayer'+IntToStr(Self.PlayerIndex + 1)).Text := Self.Names[Self.PlayerIndex];
      end
      else
        Self.Cancel();
    SDLK_ESCAPE:
      Self.Cancel();
    SDLK_RETURN:
      if Self.IsSelected('ButtonMicrophones') then
        Self.OpenMicrophones()
      else if Self.IsSelected('ButtonProfiles') then
      begin
        if not Assigned(UGraphic.ScreenOptionsProfiles) then //load the screens only the first time
          UGraphic.ScreenOptionsProfiles := UScreenOptionsProfiles.TScreenOptionsProfiles.Create();

        UGraphic.ScreenOptionsProfiles.ReturnScreen := @UGraphic.ScreenPlayerSelector;
        Self.ReturnButton := 'ButtonProfiles';
        Self.FadeTo(@UGraphic.ScreenOptionsProfiles);
      end
      else if Self.IsSelected('ButtonSing') then
      begin
        //without devices or configured microphones there is nothing to assign, so it's still possible to go to song selection
        UseMicrophones := (not Assigned(Self.ReturnScreen)) or ((Length(URecord.AudioInputProcessor.DeviceList) > 0) and UIni.Ini.HasMicrophones());
        for I := 0 to Self.ActivePlayers - 1 do
          if UseMicrophones and (Self.SelectedMicrophones[I] = 0) then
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

        UIni.Ini.SavePlayers(Self.CountIndex, Self.Names, Self.Num, Self.Levels, Self.PlayerAvatarButtonMD5, Self.PlayerAvatars);
        if UseMicrophones then
          for I := 0 to UIni.IMaxPlayerCount - 1 do
            UIni.Ini.PlayersMicrophones[I] := Self.SelectedMicrophones[I];
        UNote.PlayersPlay := Self.ActivePlayers;
        UAvatars.GetAvatarsList().LoadConfig();
        if Assigned(Self.ReturnScreen) then
        begin
          if Self.ReturnScreen = @UGraphic.ScreenSong then
            UGraphic.ScreenSong.QuitSearch();

          Self.FadeTo(Self.ReturnScreen);
        end
        else
          Self.FadeTo(@UGraphic.ScreenSing);
      end;
    SDLK_DOWN: Self.InteractNext();
    SDLK_UP: Self.InteractPrev();
    SDLK_LEFT, SDLK_RIGHT:
    begin
      Self.ChangeSelect(PressedKey = SDLK_RIGHT);
      case Self.InteractionName of
        'SelectPlayerCount':
          Self.UpdatePlayersCount();
        'ButtonPlayer':
        begin
          NewPlayer := Self.PlayerIndex + IfThen(PressedKey = SDLK_RIGHT, 1, -1);
          if (NewPlayer >= 0) and (NewPlayer < Self.ActivePlayers) then
            Self.SelectPlayer(NewPlayer);
        end;
        'SelectMicrophone':
        begin
          Self.SelectedMicrophones[Self.PlayerIndex] := Self.MicrophoneOptions[Self.MicrophoneOption];
          Self.SetPlayerMicrophone(Self.PlayerIndex);
          Self.UpdateMicrophoneText();
        end;
        'SelectProfile':
          if Self.SelectedProfiles[Self.PlayerIndex] <> Self.ProfileOptions[Self.ProfileOption] then
            Self.SelectProfile(Self.ProfileOptions[Self.ProfileOption]);
        'SelectColor':
        begin
          Self.Num[Self.PlayerIndex] := Self.ColorIndex + 1;
          Self.PlayerColorButton(Self.Num[Self.PlayerIndex]);
        end;
        'SelectLevel':
          Self.Levels[Self.PlayerIndex] := Self.LevelIndex;
        'ButtonAvatar':
          Self.MoveAvatar(PressedKey = SDLK_RIGHT);
        'ButtonSing', 'ButtonMicrophones', 'ButtonProfiles': //buttons without values to change, move to the next or previous element
          if PressedKey = SDLK_RIGHT then
            Self.InteractNext()
          else
            Self.InteractPrev();
      end;
    end;
  end;
  Self.CheckProfile();
end;

{ Close the screen without save the players }
procedure TScreenPlayerSelector.Cancel();
begin
  if Assigned(Self.ReturnScreen) then
    Self.FadeTo(Self.ReturnScreen)
  else
    Self.FadeTo(@UGraphic.ScreenSong);
end;

procedure TScreenPlayerSelector.ChangeSelectPlayerPosition(Player: integer);
begin
  with Self.StaticByName('StaticPlayer'+IntToStr(Player + 1)).Texture do
  begin
    Self.ButtonByName('ButtonPlayer').X := X + Self.SelectionX;
    Self.ButtonByName('ButtonPlayer').Y := Y + Self.SelectionY;
  end;
end;

procedure TScreenPlayerSelector.RefreshPlayers();
var
  I: integer;
begin
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.TextByName('TextPlayer'+IntToStr(I + 1)).Text := Self.Names[I];
    Self.SetPlayerMicrophone(I);
  end;

  Self.RefreshProfile();
  Self.AvatarTarget := Self.PlayerAvatars[Self.PlayerIndex];
  Self.AvatarCurrent := Self.AvatarTarget;
end;

procedure TScreenPlayerSelector.RefreshProfile();
begin
  Self.Button[Self.PlayerAvatarButton[0]].Texture.TexNum := UAvatars.GetAvatarsList().GetPlayersNo()[Self.PlayerIndex + 1].TexNum;
  Self.ButtonByName('ButtonName').Text[0].Text := Self.Names[Self.PlayerIndex];
  Self.SelectByName('SelectLevel').SetSelectOpt(Self.Levels[Self.PlayerIndex]);
  Self.ChangeSelectPlayerPosition(Self.PlayerIndex);
  Self.PlayerColorButton(Self.Num[Self.PlayerIndex]);
  Self.SelectByName('SelectColor').SetSelectOpt(Self.Num[Self.PlayerIndex] - 1);
  Self.UpdateMicrophoneOptions();
  Self.UpdateProfileOptions();
end;

{ Return the first microphone available for current player or 0 if there are none }
function TScreenPlayerSelector.GetFreeMicrophone(): integer;
var
  FreeMicrophones: TIntegerDynArray;
begin
  FreeMicrophones := URecord.AudioInputProcessor.GetFreeMicrophones(Self.SelectedMicrophones, Self.PlayerIndex);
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
  Self.BindSelect('SelectMicrophone', Self.MicrophoneOption, Options);
  Self.UpdateMicrophoneText();
end;

{ Show the channel and the device of the selected microphone next to its number }
procedure TScreenPlayerSelector.UpdateMicrophoneText();
var
  Microphone: integer;
begin
  Microphone := Self.SelectedMicrophones[Self.PlayerIndex];
  Self.TextByName('TextMicrophone').Visible := Microphone > 0;
  Self.TextByName('TextMicrophone').Text := URecord.AudioInputProcessor.GetMicrophoneDescription(Microphone);
end;

{ Assign a free microphone to the players without it or with one that isn't available after change the microphones options }
procedure TScreenPlayerSelector.UpdateMicrophones();
var
  I, Microphone, CurrentPlayer: integer;
  Available: boolean;
begin
  CurrentPlayer := Self.PlayerIndex;
  for I := 0 to Self.ActivePlayers - 1 do
  begin
    Self.PlayerIndex := I;
    Available := false;
    for Microphone in URecord.AudioInputProcessor.GetFreeMicrophones(Self.SelectedMicrophones, I) do
      if Microphone = Self.SelectedMicrophones[I] then
        Available := true;

    if not Available then
      Self.SelectedMicrophones[I] := Self.GetFreeMicrophone();
  end;
  Self.PlayerIndex := CurrentPlayer;
end;

{ Open the microphones options to return here later }
procedure TScreenPlayerSelector.OpenMicrophones();
begin
  if not Assigned(UGraphic.ScreenOptionsMicrophones) then //load the screens only the first time
    UGraphic.ScreenOptionsMicrophones := TScreenOptionsMicrophones.Create();

  UGraphic.ScreenOptionsMicrophones.ReturnScreen := @UGraphic.ScreenPlayerSelector;
  Self.ReturnButton := 'ButtonMicrophones';
  Self.FadeTo(@UGraphic.ScreenOptionsMicrophones);
end;

{ Prepare the players added or removed with the selected number of players.
  The profile and the microphone of the removed ones are released, but they keep their values }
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
    Self.SelectedProfiles[I] := 0;
    if I < Self.ActivePlayers then
    begin
      Self.UpdateProfileOptions();
      Self.CheckProfile();
    end;
  end;
  Self.PlayerIndex := Min(CurrentPlayer, Self.ActivePlayers - 1);
  Self.RefreshPlayers();
end;

{ Show the number of the selected microphone below the name of the player }
procedure TScreenPlayerSelector.SetPlayerMicrophone(Player: integer);
begin
  with Self.TextByName('TextMicrophone'+IntToStr(Player + 1)) do
  begin
    Visible := Self.SelectedMicrophones[Player] > 0;
    Text := ULanguage.Language.Translate('C_MICROPHONE') + ' ' + IntToStr(Self.SelectedMicrophones[Player]);
  end;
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
  Self.BindSelect('SelectProfile', Self.ProfileOption, Options);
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
  Self.TextByName('TextPlayer'+IntToStr(Self.PlayerIndex + 1)).Text := Self.Names[Self.PlayerIndex];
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

{ Show the current values of the profiles in the players that have one selected, because they could be edited in the profiles options }
procedure TScreenPlayerSelector.ReloadProfiles();
var
  I, CurrentPlayer: integer;
begin
  CurrentPlayer := Self.PlayerIndex;
  for I := 0 to Self.ActivePlayers - 1 do
    if Self.SelectedProfiles[I] > 0 then
    begin
      Self.PlayerIndex := I;
      if Trim(UIni.Ini.ProfilesNames[Self.SelectedProfiles[I] - 1]) = '' then //deleted, so the player keeps its values without profile
        Self.SelectedProfiles[I] := 0
      else
        Self.LoadProfile();
    end;

  Self.PlayerIndex := CurrentPlayer;
end;

constructor TScreenPlayerSelector.Create;
begin
  inherited Create;

  Self.LoadScreen('Name');
  Self.BindSelect('SelectPlayerCount', Self.CountIndex, UIni.IPlayers);
  Self.BindSelect('SelectMicrophone', Self.MicrophoneOption, ['']);
  Self.BindSelect('SelectProfile', Self.ProfileOption, ['']);
  Self.BindSelect('SelectColor', Self.ColorIndex, UIni.PlayerColors, 'C_COLOR_');
  Self.BindSelect('SelectLevel', Self.LevelIndex, UIni.IDifficulty, 'OPTION_VALUE_');
  Self.ButtonByName('ButtonName').Text[0].Writable := true;
  Self.SelectionX := Self.ButtonByName('ButtonPlayer').X;
  Self.SelectionY := Self.ButtonByName('ButtonPlayer').Y;
  Self.GenerateAvatars();
end;

procedure TScreenPlayerSelector.OnShow;
begin
  inherited;

  case Self.ReturnButton of
    'ButtonMicrophones':
      Self.UpdateMicrophones();
    'ButtonProfiles':
      Self.ReloadProfiles();
    else
      Self.LoadPlayers();
  end;

  Self.RefreshPlayers();
  Self.InteractionName := IfThen(Self.ReturnButton <> '', Self.ReturnButton, 'ButtonSing');
  Self.ButtonByName('ButtonPlayer').Selected := false;
  Self.ReturnButton := '';
end;

{ Load the saved players and assign them their profile and a microphone }
procedure TScreenPlayerSelector.LoadPlayers();
var
  I: integer;
begin
  Self.CountIndex := UIni.Ini.Players;
  Self.SelectByName('SelectPlayerCount').SetSelectOpt(Self.CountIndex);
  Self.ActivePlayers := StrToInt(UIni.IPlayers[Self.CountIndex]);
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.SelectedMicrophones[I] := 0;
    Self.SelectedProfiles[I] := 0;
  end;

  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.Names[I] := ULanguage.Language.Translate('OPTION_PLAYER_' + IntToStr(I + 1));
    Self.Num[I] := UIni.Ini.GetDefaultPlayerColor(I);
    Self.Levels[I] := 0;
    Self.PlayerAvatars[I] := 0;
    Self.PlayerIndex := I;
    Self.SaveDraft();
    if UIni.Ini.IsPlayerSaved(I) then
      Self.Names[I] := UIni.Ini.Name[I];

    Self.Num[I] := EnsureRange(UIni.Ini.PlayerColor[I], 1, Length(UIni.PlayerColors));
    Self.Levels[I] := EnsureRange(UIni.Ini.PlayerLevel[I], 0, High(UIni.IDifficulty));
    Self.PlayerAvatars[I] := Self.GetAvatarIndex(UIni.Ini.PlayerAvatar[I]);
    if I < Self.ActivePlayers then
    begin
      Self.SelectedMicrophones[I] := Self.GetFreeMicrophone();
      Self.UpdateProfileOptions();
      Self.CheckProfile();
    end;
  end;
  Self.PlayerIndex := 0;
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
  Avatar, Frame: TStatic;
  NameText: TText;
  Previous: TTexture;
  Intensity: real;
  Col: TRGB;
begin
  Avatar := Self.StaticByName('StaticAvatar'+IntToStr(Player + 1));
  Frame := Self.StaticByName('StaticPlayer'+IntToStr(Player + 1));
  NameText := Self.TextByName('TextPlayer'+IntToStr(Player + 1));
  Col := GetPlayerColor(Self.Num[Player]);
  Frame.Texture.ColR := Col.R;
  Frame.Texture.ColG := Col.G;
  Frame.Texture.ColB := Col.B;

  Previous := Avatar.Texture; //to keep its position
  if Self.PlayerAvatars[Player] = 0 then
  begin
    Avatar.Texture := UAvatars.GetAvatarsList().GetPlayersNo()[Player + 1];
    Avatar.Texture.ColR := Col.R;
    Avatar.Texture.ColG := Col.G;
    Avatar.Texture.ColB := Col.B;
  end
  else
    Avatar.Texture := Self.Button[Self.PlayerAvatarButton[Self.PlayerAvatars[Player]]].Texture;

  Avatar.Texture.X := Previous.X;
  Avatar.Texture.Y := Previous.Y;
  Avatar.Texture.W := Previous.W;
  Avatar.Texture.H := Previous.H;
  Avatar.Texture.Z := Previous.Z;

  Intensity := IfThen(Player <> Self.PlayerIndex, 0.4, IfThen(Self.IsSelected('ButtonPlayer'), 1.0, 0.75));
  Avatar.Texture.Int := Intensity;
  Frame.Texture.Int := Intensity;
  NameText.Int := Intensity;
  Self.TextByName('TextMicrophone'+IntToStr(Player + 1)).Int := Intensity;
  Avatar.Visible := Player < Self.ActivePlayers;
  Frame.Visible := Avatar.Visible;
  NameText.Visible := Avatar.Visible;
end;

end.
