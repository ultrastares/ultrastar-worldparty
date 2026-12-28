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
unit UScreenOptionsPlayers;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UIni,
  UMenu,
  UMusic,
  URecord,
  UScreenOptionsMicrophones;

type
  { A channel of a device that can be assigned to a player }
  TMicrophoneChoice = record
    Device: string; //name in the config, empty if there is no microphone
    Channel: integer;
    DeviceIndex: integer; //position in DeviceList, -1 if it is not connected
  end;

  { Number of players and microphone of each one }
  TScreenOptionsPlayers = class(TMenu)
    private
      Choices: array of TMicrophoneChoice; //options of all microphone slides, the first one is without microphone
      PlayersChoices: array[0..UIni.IMaxPlayerCount - 1] of integer; //option selected by each player
      PreviousChoices: array[0..UIni.IMaxPlayerCount - 1] of integer; //options when the current slide was selected
      CountIndex: integer; //position in IPlayers
      ActivePlayers: integer;
      Buffers: array[0..UIni.IMaxPlayerCount - 1] of TCaptureBuffer;
      Peaks: array[0..UIni.IMaxPlayerCount - 1] of TPeakInfo;
      CountSelect, ProfilesButton, ExitButton: integer; //interactions
      MicrophoneSelects: array[0..UIni.IMaxPlayerCount - 1] of integer; //the interaction is the next one, after the number of players
      StatusTexts: array[0..UIni.IMaxPlayerCount - 1] of integer;
      ReturnScreen: PMenu;
      PreviewStarted: boolean;
      procedure ChangeMicrophone(Player: integer);
      procedure Close();
      function FindProfile(const Choice: TMicrophoneChoice): integer;
      function GetProfile(const Choice: TMicrophoneChoice): integer;
      procedure LoadChoices();
      procedure LoadPlayers();
      procedure Save();
      procedure StartPreview();
      procedure StopPreview();
      procedure UpdateTexts();
    public
      constructor Create; override;
      destructor Destroy; override;
      function Draw: boolean; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure OnHide; override;
      procedure SetInteraction(Num: integer); override;
      { Show this screen from another different than the options to return to it on close }
      procedure ShowFrom(Screen: PMenu);
      { Check if the active players can sing, all need a microphone unless there are no devices.
        The number of the first player without microphone is returned or 0 if all are correct }
      class function GetPlayerWithoutMicrophone(): integer; static;
      class function GetPlayerName(Player: integer): UTF8String; static;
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
  UNote,
  UThemes,
  UUnicodeUtils;

const
  METER_HEIGHT = 8;
  METER_SPACING = 2; //between a slide and its meter

class function TScreenOptionsPlayers.GetPlayerWithoutMicrophone(): integer;
begin
  Result := 0;
  if Length(URecord.AudioInputProcessor.DeviceList) > 0 then
  begin
    UIni.Ini.ApplyMicrophones();
    Result := URecord.AudioInputProcessor.CheckPlayersConfig(StrToInt(UIni.IPlayers[UIni.Ini.Players]));
  end;
end;

class function TScreenOptionsPlayers.GetPlayerName(Player: integer): UTF8String;
begin
  Result := UIni.Ini.Name[Player];
  if (Trim(Result) = '') or (Result = 'Player' + IntToStr(Player + 1)) then //players never saved have the translated name
    Result := ULanguage.Language.Translate('OPTION_PLAYER_' + IntToStr(Player + 1));
end;

constructor TScreenOptionsPlayers.Create;
var
  I: integer;
begin
  inherited Create;

  Self.LoadFromTheme(UThemes.Theme.OptionsPlayers);
  Self.AddSelectSlide(UThemes.Theme.OptionsPlayers.SelectCount, Self.CountIndex, UIni.IPlayers);
  Self.CountSelect := High(Self.Interactions);
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.MicrophoneSelects[I] := Self.AddSelectSlide(UThemes.Theme.OptionsPlayers.SelectMicrophones[I], Self.PlayersChoices[I], ['']); //filled on show
    Self.StatusTexts[I] := Self.AddText(UThemes.Theme.OptionsPlayers.StatusTexts[I]);
    Self.Buffers[I] := TCaptureBuffer.Create();
  end;
  Self.AddButton(UThemes.Theme.OptionsPlayers.ButtonProfiles);
  Self.ProfilesButton := High(Self.Interactions);
  Self.AddButton(UThemes.Theme.OptionsPlayers.ButtonExit);
  Self.ExitButton := High(Self.Interactions);
  Self.ReturnScreen := @UGraphic.ScreenOptions;
end;

destructor TScreenOptionsPlayers.Destroy;
var
  I: integer;
begin
  for I := 0 to High(Self.Buffers) do
    FreeAndNil(Self.Buffers[I]);

  inherited;
end;

procedure TScreenOptionsPlayers.ShowFrom(Screen: PMenu);
begin
  Self.ReturnScreen := Screen;
  Screen^.FadeTo(@UGraphic.ScreenOptionsPlayers);
end;

function TScreenOptionsPlayers.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  OldOption: integer;
begin
  Result := true;
  if not PressedDown then
    Exit;

  case PressedKey of
    SDLK_ESCAPE, SDLK_BACKSPACE:
      Self.Close();
    SDLK_RETURN:
      if Self.Interaction = Self.ExitButton then
        Self.Close()
      else if Self.Interaction = Self.ProfilesButton then
      begin
        Self.Save();
        if not Assigned(UGraphic.ScreenOptionsMicrophones) then //load the screens only the first time
          UGraphic.ScreenOptionsMicrophones := TScreenOptionsMicrophones.Create();

        Self.FadeTo(@UGraphic.ScreenOptionsMicrophones, UMusic.SoundLib.Start);
      end;
    SDLK_DOWN:
      Self.InteractNext();
    SDLK_UP:
      Self.InteractPrev();
    SDLK_RIGHT, SDLK_LEFT:
      if Self.Interaction < Self.ProfilesButton then
      begin
        OldOption := Self.SelectsS[Self.Interaction].SelectedOption;
        if PressedKey = SDLK_RIGHT then
          Self.InteractInc()
        else
          Self.InteractDec();

        if Self.SelectsS[Self.Interaction].SelectedOption = OldOption then
          Exit;

        UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Option);
        if Self.Interaction = Self.CountSelect then
          Self.LoadPlayers()
        else
          Self.ChangeMicrophone(Self.Interaction - Self.CountSelect - 1);

        Self.UpdateTexts();
        Self.StartPreview();
      end;
  end;
end;

{ Remember the microphones before changing the ones of the new selected player }
procedure TScreenOptionsPlayers.SetInteraction(Num: integer);
begin
  if Num <> Self.Interaction then
    Self.PreviousChoices := Self.PlayersChoices;

  inherited SetInteraction(Num);
end;

{ If the new microphone of a player was used by another one they swap it. All starts from the microphones that
  the players had when the slide was selected, so the ones skipped while looking for the desired one don't matter }
procedure TScreenOptionsPlayers.ChangeMicrophone(Player: integer);
var
  I, Choice: integer;
begin
  Choice := Self.PlayersChoices[Player];
  for I := 0 to Self.ActivePlayers - 1 do
    if I <> Player then
    begin
      if (Choice > 0) and (Self.PreviousChoices[I] = Choice) then
        Self.PlayersChoices[I] := Self.PreviousChoices[Player]
      else
        Self.PlayersChoices[I] := Self.PreviousChoices[I];

      Self.SelectsS[Self.MicrophoneSelects[I]].SetSelectOpt(Self.PlayersChoices[I]);
    end;
end;

{ Fill the options with all channels of the connected devices and with the assigned ones that are not connected }
procedure TScreenOptionsPlayers.LoadChoices();
var
  I, J, Microphone: integer;
  Device: TAudioInputDevice;
  Options: array of UTF8String;

  procedure AddChoice(const Name: string; Channel, DeviceIndex: integer; const Caption: UTF8String);
  begin
    SetLength(Self.Choices, Length(Self.Choices) + 1);
    Self.Choices[High(Self.Choices)].Device := Name;
    Self.Choices[High(Self.Choices)].Channel := Channel;
    Self.Choices[High(Self.Choices)].DeviceIndex := DeviceIndex;
    SetLength(Options, Length(Options) + 1);
    Options[High(Options)] := Caption;
  end;

  function ChannelCaption(const Name: UTF8String; Channel: integer): UTF8String;
  begin
    Result := Format('%s · %s %d', [Name, ULanguage.Language.Translate('SING_OPTIONS_MICROPHONES_CHANNEL'), Channel + 1]);
  end;

  function FindChoice(Microphone: integer): integer;
  begin
    for Result := High(Self.Choices) downto 1 do
      if
        (Self.Choices[Result].Device = UIni.Ini.MicrophonesDevices[Microphone])
        and (Self.Choices[Result].Channel = UIni.Ini.MicrophonesChannels[Microphone])
      then
        Exit;

    Result := 0;
  end;

begin
  SetLength(Self.Choices, 0);
  AddChoice('', 0, -1, ULanguage.Language.Translate('SING_OPTIONS_PLAYERS_NO_MICROPHONE'));
  for I := 0 to High(URecord.AudioInputProcessor.DeviceList) do
  begin
    Device := URecord.AudioInputProcessor.DeviceList[I];
    if Assigned(Device) then
      for J := 0 to High(Device.CaptureChannel) do
        if Length(Device.CaptureChannel) = 1 then
          AddChoice(UIni.Ini.InputDeviceConfig[Device.CfgIndex].Name, J, I, Device.Name)
        else
          AddChoice(UIni.Ini.InputDeviceConfig[Device.CfgIndex].Name, J, I, ChannelCaption(Device.Name, J));
  end;

  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.PlayersChoices[I] := 0;
    Microphone := UIni.Ini.PlayersMicrophones[I] - 1;
    if (Microphone >= 0) and (UIni.Ini.MicrophonesDevices[Microphone] <> '') then
    begin
      if FindChoice(Microphone) = 0 then
        AddChoice(
          UIni.Ini.MicrophonesDevices[Microphone],
          UIni.Ini.MicrophonesChannels[Microphone],
          -1,
          ChannelCaption(UIni.Ini.MicrophonesDevices[Microphone], UIni.Ini.MicrophonesChannels[Microphone])
        );
      Self.PlayersChoices[I] := FindChoice(Microphone);
    end;
  end;

  for I := 0 to UIni.IMaxPlayerCount - 1 do
    Self.UpdateSelectSlideOptions(UThemes.Theme.OptionsPlayers.SelectMicrophones[I], Self.MicrophoneSelects[I], Options, Self.PlayersChoices[I]);
end;

{ Show the selected number of players. The last ones lose their microphone if it is already used by another }
procedure TScreenOptionsPlayers.LoadPlayers();
var
  I, J: integer;
begin
  Self.ActivePlayers := StrToInt(UIni.IPlayers[Self.CountIndex]);
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    if I < Self.ActivePlayers then
      for J := 0 to I - 1 do
        if Self.PlayersChoices[I] = Self.PlayersChoices[J] then
          Self.PlayersChoices[I] := 0;

    Self.SelectsS[Self.MicrophoneSelects[I]].Visible := I < Self.ActivePlayers;
    Self.SelectsS[Self.MicrophoneSelects[I]].SetSelectOpt(Self.PlayersChoices[I]);
    Self.SelectsS[Self.MicrophoneSelects[I]].Text.Text := GetPlayerName(I);
  end;
end;

{ Warn about the players that can't sing }
procedure TScreenOptionsPlayers.UpdateTexts();
var
  I: integer;
begin
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Self.Text[Self.StatusTexts[I]].Visible := (I < Self.ActivePlayers) and (Self.Choices[Self.PlayersChoices[I]].DeviceIndex = -1);
    if Self.PlayersChoices[I] = 0 then
      Self.Text[Self.StatusTexts[I]].Text := ULanguage.Language.Translate('SING_OPTIONS_PLAYERS_ASSIGN')
    else
      Self.Text[Self.StatusTexts[I]].Text := ULanguage.Language.Translate('SING_OPTIONS_MICROPHONES_UNPLUGGED');
  end;
end;

procedure TScreenOptionsPlayers.OnShow;
var
  I: integer;
begin
  inherited;

  UMusic.SoundLib.PauseBgMusic(); //it could be heard by the microphones
  Self.CountIndex := UIni.Ini.Players;
  Self.SelectsS[Self.CountSelect].SetSelectOpt(Self.CountIndex);
  Self.LoadChoices();
  Self.LoadPlayers();
  Self.UpdateTexts();
  Self.Interaction := Self.CountSelect;
  for I := Self.ActivePlayers - 1 downto 0 do //go to the first player that can't sing
    if Self.Text[Self.StatusTexts[I]].Visible then
      Self.Interaction := Self.CountSelect + I + 1;

  Self.PreviousChoices := Self.PlayersChoices;
  Self.StartPreview();
end;

procedure TScreenOptionsPlayers.OnHide;
begin
  Self.StopPreview();
  inherited;
end;

{ Number of the microphone profile with this device and channel or 0 if it doesn't exist }
function TScreenOptionsPlayers.FindProfile(const Choice: TMicrophoneChoice): integer;
begin
  if Choice.Device <> '' then
    for Result := 1 to UIni.MaxProfiles + 1 do
      if
        (UIni.Ini.MicrophonesDevices[Result - 1] = Choice.Device)
        and (UIni.Ini.MicrophonesChannels[Result - 1] = Choice.Channel)
      then
        Exit;

  Result := 0;
end;

{ Same as above but the profile is created if necessary, using the values of other channel of the device if there is one }
function TScreenOptionsPlayers.GetProfile(const Choice: TMicrophoneChoice): integer;
var
  I, FreeProfile: integer;
begin
  Result := Self.FindProfile(Choice);
  if (Result > 0) or (Choice.Device = '') then
    Exit;

  FreeProfile := -1;
  for I := UIni.MaxProfiles downto 0 do
    if UIni.Ini.MicrophonesDevices[I] = '' then
      FreeProfile := I;

  if FreeProfile = -1 then
    Exit;

  UIni.Ini.MicrophonesInputs[FreeProfile] := 0;
  UIni.Ini.MicrophonesBoosts[FreeProfile] := UIni.MIC_BOOST_DEFAULT;
  UIni.Ini.MicrophonesThresholds[FreeProfile] := UIni.THRESHOLD_DEFAULT;
  for I := UIni.MaxProfiles downto 0 do
    if UIni.Ini.MicrophonesDevices[I] = Choice.Device then
    begin
      UIni.Ini.MicrophonesInputs[FreeProfile] := UIni.Ini.MicrophonesInputs[I];
      UIni.Ini.MicrophonesBoosts[FreeProfile] := UIni.Ini.MicrophonesBoosts[I];
      UIni.Ini.MicrophonesThresholds[FreeProfile] := UIni.Ini.MicrophonesThresholds[I];
    end;

  UIni.Ini.MicrophonesDevices[FreeProfile] := Choice.Device;
  UIni.Ini.MicrophonesChannels[FreeProfile] := Choice.Channel;
  Result := FreeProfile + 1;
end;

{ Save the changes and release the devices, because next screen is shown before hide this one and can need them }
procedure TScreenOptionsPlayers.Save();
var
  I, J: integer;
begin
  Self.StopPreview();
  for I := 0 to Self.ActivePlayers - 1 do //the other players keep their microphones for the next time
  begin
    UIni.Ini.PlayersMicrophones[I] := Self.GetProfile(Self.Choices[Self.PlayersChoices[I]]);
    for J := 0 to I - 1 do //a device only can record from one input at the same time
      if
        (UIni.Ini.PlayersMicrophones[I] > 0)
        and (UIni.Ini.PlayersMicrophones[J] > 0)
        and (Self.Choices[Self.PlayersChoices[I]].Device = Self.Choices[Self.PlayersChoices[J]].Device)
      then
        UIni.Ini.MicrophonesInputs[UIni.Ini.PlayersMicrophones[I] - 1] := UIni.Ini.MicrophonesInputs[UIni.Ini.PlayersMicrophones[J] - 1];
  end;

  if UIni.Ini.Players <> Self.CountIndex then
  begin
    UIni.Ini.Players := Self.CountIndex;
    UNote.PlayersPlay := Self.ActivePlayers;
    UAvatars.GetAvatarsList().LoadConfig(); //scores screen depends on the number of players
  end;
  UIni.Ini.ApplyMicrophones();
  UIni.Ini.Save();
end;

procedure TScreenOptionsPlayers.Close();
begin
  Self.Save();
  Self.FadeTo(Self.ReturnScreen, UMusic.SoundLib.Back);
  Self.ReturnScreen := @UGraphic.ScreenOptions;
end;

{ Capture the microphones of all active players at the same time }
procedure TScreenOptionsPlayers.StartPreview();
var
  I, J, Profile: integer;
  Device: TAudioInputDevice;
  Used: boolean;
begin
  Self.StopPreview();
  for I := 0 to High(URecord.AudioInputProcessor.DeviceList) do
  begin
    Device := URecord.AudioInputProcessor.DeviceList[I];
    Used := false;
    for J := 0 to Self.ActivePlayers - 1 do
      if (Self.PlayersChoices[J] > 0) and (Self.Choices[Self.PlayersChoices[J]].DeviceIndex = I) then
      begin
        Profile := Self.FindProfile(Self.Choices[Self.PlayersChoices[J]]) - 1;
        if Profile = -1 then //it is not created until the changes are saved
        begin
          Self.Buffers[J].Boost := UIni.MIC_BOOST_DEFAULT;
          Self.Buffers[J].ThresholdIndex := UIni.THRESHOLD_DEFAULT;
        end
        else
        begin
          Self.Buffers[J].Boost := UIni.Ini.MicrophonesBoosts[Profile];
          Self.Buffers[J].ThresholdIndex := UIni.Ini.MicrophonesThresholds[Profile];
        end;
        if not Used then //the device reads its input from here when it starts
          UIni.Ini.InputDeviceConfig[Device.CfgIndex].Input := IfThen(Profile = -1, 0, UIni.Ini.MicrophonesInputs[Max(Profile, 0)]);

        Self.Buffers[J].Clear();
        FillChar(Self.Peaks[J], SizeOf(TPeakInfo), 0);
        Device.LinkCaptureBuffer(Self.Choices[Self.PlayersChoices[J]].Channel, Self.Buffers[J]);
        Used := true;
      end;

    if Used then
      Device.Start();
  end;
  Self.PreviewStarted := true;
end;

procedure TScreenOptionsPlayers.StopPreview();
var
  I, J: integer;
  Device: TAudioInputDevice;
  Used: boolean;
begin
  if not Self.PreviewStarted then
    Exit;

  Self.PreviewStarted := false;
  for I := 0 to High(URecord.AudioInputProcessor.DeviceList) do
  begin
    Device := URecord.AudioInputProcessor.DeviceList[I];
    Used := false;
    for J := 0 to High(Device.CaptureChannel) do
      Used := Used or Assigned(Device.CaptureChannel[J]);

    if Used then
    begin
      Device.Stop();
      for J := 0 to High(Device.CaptureChannel) do
        Device.LinkCaptureBuffer(J, nil);
    end;
  end;
end;

function TScreenOptionsPlayers.Draw: boolean;
var
  I: integer;
  Color: TRGB;
  State: TDrawState;
begin
  Result := inherited Draw();
  for I := 0 to Self.ActivePlayers - 1 do
    if Self.Choices[Self.PlayersChoices[I]].DeviceIndex >= 0 then
    begin
      Color := UThemes.GetPlayerColor(UIni.Ini.PlayerColor[I]);
      State.R := Color.R;
      State.G := Color.G;
      State.B := Color.B;
      State.RD := 0.2 * Color.R;
      State.GD := 0.2 * Color.G;
      State.BD := 0.2 * Color.B;
      with Self.SelectsS[Self.MicrophoneSelects[I]].TextureSBG do
        UScreenOptionsMicrophones.DrawVUMeter(Self.Buffers[I], Self.Peaks[I], State, X, Y + H + METER_SPACING, W, METER_HEIGHT);
    end;
end;

end.
