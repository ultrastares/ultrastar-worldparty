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


unit UScreenOptionsMicrophones;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  UThemes,
  UMusic,
  URecord,
  UMenu;

type
  TDrawState = record
    R, G, B: real;    // mapped player color (normal)
    RD, GD, BD: real; // mapped player color (dark)
  end;

  TPeakInfo = record
    Volume: single;
    Time: cardinal;
  end;

  TScreenOptionsMicrophones = class(TMenu)
    private
      // selected options of the select-slides
      ProfileIndex: integer;
      DeviceIndex: integer; // 0 is disabled, DeviceList starts at 1
      InputIndex: integer;
      ChannelIndex: integer;
      BoostIndex: integer;
      ThresholdIndex: integer;
      PreviewDeviceIndex: integer;
      MissingDevice: string; // device of current profile when it is unplugged

      // indices for widget-updates
      Profile: integer;
      Card: integer;
      Input: integer;
      Channel: integer;
      Boost: integer;
      Threshold: integer;
      ExitInteraction: integer;

      // preview of the selected channel
      PreviewBuffer: TCaptureBuffer;
      ChannelPeak: TPeakInfo;

      // Device source volume
      SourceVolume: single;
      NextVolumePollTime: cardinal;
      function GetSelectedDevice: TAudioInputDevice;
      procedure LoadProfile;
      procedure SaveProfile;
      procedure UpdateInputDevice;
      procedure ChangeOption(Increase: boolean);
      procedure Close;
      procedure StartPreview;
      procedure StopPreview;
      function ValidateSettings: boolean;
      procedure DrawVolume(x, y, Width, Height: single);
      procedure DrawPitch(const State: TDrawState; x, y, Width, Height: single);
    public
      constructor Create; override;
      destructor  Destroy; override;
      function    Draw: boolean; override;
      function    ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure   OnShow; override;
      procedure   OnHide; override;
  end;

var //slider translation
  MicBoost: array[0..6] of UTF8String = ('-18dB', '-12dB', '-6dB', 'Off', '+6dB', '+12dB', '+18dB');

const
  PeakDecay = 0.2; // strength of peak-decay (reduction after one sec)
  BarHeight  = 11; // height of each bar (volume/vu-meter/pitch)
  BarUpperSpacing = 1;  // spacing between a bar-area and the previous widget
  BarLowerSpacing = 3;  // spacing between a bar-area and the next widget
  SourceBarsTotalHeight = BarHeight + BarUpperSpacing + BarLowerSpacing;
  ChannelBarsTotalHeight = 2*BarHeight + BarUpperSpacing + BarLowerSpacing;

{ Draw the volume, its peak and the threshold of a capture buffer }
procedure DrawVUMeter(Buffer: TCaptureBuffer; var Peak: TPeakInfo; const State: TDrawState; x, y, Width, Height: single);

implementation

uses
  SysUtils,
  Math,
  sdl2,
  dglOpenGL,
  TextGL,
  UGraphic,
  UDraw,
  ULanguage,
  UMain,
  UMenuSelectSlide,
  UMenuText,
  UFiles,
  UDisplay,
  UIni,
  UScreenOptionsPlayers,
  UUnicodeUtils,
  ULog;

function TScreenOptionsMicrophones.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if PressedDown then
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE:
        Self.Close();
      SDLK_RETURN:
        if Self.SelInteraction = Self.ExitInteraction then
          Self.Close();
      SDLK_DOWN:
        Self.InteractNext();
      SDLK_UP:
        Self.InteractPrev();
      SDLK_RIGHT:
        Self.ChangeOption(true);
      SDLK_LEFT:
        Self.ChangeOption(false);
    end;
end;

{ Change the value of the selected option and update everything that depends on it }
procedure TScreenOptionsMicrophones.ChangeOption(Increase: boolean);
var
  OldOption: integer;
begin
  if (Self.SelInteraction < 0) or (Self.SelInteraction >= Self.ExitInteraction) then
    Exit;

  OldOption := Self.SelectsS[Self.SelInteraction].SelectedOption;
  UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Option);
  if Increase then
    Self.InteractInc()
  else
    Self.InteractDec();

  if Self.SelectsS[Self.SelInteraction].SelectedOption = OldOption then
    Exit;

  if Self.SelInteraction = Self.Profile then
    Self.LoadProfile()
  else if Self.SelInteraction = Self.Card then
  begin
    Self.InputIndex := 0;
    Self.ChannelIndex := 0;
    Self.UpdateInputDevice();
    Self.SaveProfile();
  end
  else if (Self.SelInteraction = Self.Input) or (Self.SelInteraction = Self.Channel) then
    Self.SaveProfile()
  else // boost and threshold don't need to restart the preview
  begin
    Self.SaveProfile();
    Self.PreviewBuffer.Boost := Self.BoostIndex;
    Self.PreviewBuffer.ThresholdIndex := Self.ThresholdIndex;
    Exit;
  end;

  Self.StartPreview();
end;

{ Save all profiles and return to the players options if there are no errors }
procedure TScreenOptionsMicrophones.Close;
begin
  if Self.ValidateSettings() then
  begin
    Self.StopPreview(); // next screen is shown before hide this one and uses the same devices
    UIni.Ini.ApplyMicrophones();
    UIni.Ini.Save();
    UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Back);
    if not Assigned(UGraphic.ScreenOptionsPlayers) then //if the settings were wrong at startup this screen is shown before
      UGraphic.ScreenOptionsPlayers := TScreenOptionsPlayers.Create();

    Self.FadeTo(@UGraphic.ScreenOptionsPlayers);
  end;
end;

function TScreenOptionsMicrophones.ValidateSettings: boolean;
var
  BadMicrophone: integer;
begin
  BadMicrophone := URecord.AudioInputProcessor.ValidateSettings();
  Result := BadMicrophone = 0;
  if not Result then
    UGraphic.ScreenPopupError.ShowPopup(
      Format(ULanguage.Language.Translate('ERROR_MICROPHONE_DUPLICATED'), [BadMicrophone])
    );
end;

constructor TScreenOptionsMicrophones.Create;
var
  I: integer;
  Profiles: array of UTF8String;
begin
  inherited Create;

  Self.LoadFromTheme(UThemes.Theme.OptionsMicrophones);
  Self.PreviewDeviceIndex := -1;
  Self.PreviewBuffer := TCaptureBuffer.Create();

  SetLength(Profiles, UIni.MaxProfiles + 1);
  for I := 0 to High(Profiles) do
    Profiles[I] := IntToStr(I + 1);

  // device, input and channel options are filled when the profile is loaded
  Self.Profile := Self.AddSelectSlide(UThemes.Theme.OptionsMicrophones.SelectSlideProfile, Self.ProfileIndex, Profiles);
  Self.Card := Self.AddSelectSlide(UThemes.Theme.OptionsMicrophones.SelectSlideCard, Self.DeviceIndex, []);
  Self.Input := Self.AddSelectSlide(UThemes.Theme.OptionsMicrophones.SelectSlideInput, Self.InputIndex, []);
  Self.Channel := Self.AddSelectSlide(UThemes.Theme.OptionsMicrophones.SelectSlideChannel, Self.ChannelIndex, []);
  MicBoost[UIni.MIC_BOOST_OFF] := ULanguage.Language.Translate('OPTION_VALUE_OFF');
  Self.Boost := Self.AddSelectSlide(UThemes.Theme.OptionsMicrophones.SelectMicBoost, Self.BoostIndex, MicBoost);
  Self.Threshold := Self.AddSelectSlide(UThemes.Theme.OptionsMicrophones.SelectThreshold, Self.ThresholdIndex, UIni.IThreshold);
  Self.AddButton(UThemes.Theme.OptionsMicrophones.ButtonExit);
  Self.ExitInteraction := High(Self.Interactions);
  Self.AddText(UThemes.Theme.OptionsMicrophones.ProfileDesc);
  Self.AddText(UThemes.Theme.OptionsMicrophones.SoundCardDesc);
  Self.AddText(UThemes.Theme.OptionsMicrophones.InputDesc);
  Self.AddText(UThemes.Theme.OptionsMicrophones.ChannelDesc);
  Self.AddText(UThemes.Theme.OptionsMicrophones.MicBoostDesc);
  Self.AddText(UThemes.Theme.OptionsMicrophones.ThresholdDesc);
end;

destructor TScreenOptionsMicrophones.Destroy;
begin
  FreeAndNil(Self.PreviewBuffer);
  inherited;
end;

{ Device of the current profile or nil if it is disabled or unplugged }
function TScreenOptionsMicrophones.GetSelectedDevice: TAudioInputDevice;
begin
  Result := nil;
  if (Self.DeviceIndex > 0) and (Self.DeviceIndex <= Length(URecord.AudioInputProcessor.DeviceList)) then
    Result := URecord.AudioInputProcessor.DeviceList[Self.DeviceIndex - 1];
end;

{ Show the options stored in the current profile }
procedure TScreenOptionsMicrophones.LoadProfile;
var
  I, SelectedDevice: integer;
  Devices: array of UTF8String;
begin
  SelectedDevice := 0;
  SetLength(Devices, Length(URecord.AudioInputProcessor.DeviceList) + 1);
  Devices[0] := ULanguage.Language.Translate('C_DISABLED');
  for I := 1 to High(Devices) do
  begin
    Devices[I] := URecord.AudioInputProcessor.DeviceList[I - 1].Name;
    if
      (UIni.Ini.MicrophonesDevices[Self.ProfileIndex] <> '')
      and (UIni.Ini.MicrophonesDevices[Self.ProfileIndex] = UIni.Ini.InputDeviceConfig[URecord.AudioInputProcessor.DeviceList[I - 1].CfgIndex].Name)
    then
      SelectedDevice := I;
  end;

  // keep the configuration of unplugged devices adding them as last option
  Self.MissingDevice := '';
  if (UIni.Ini.MicrophonesDevices[Self.ProfileIndex] <> '') and (SelectedDevice = 0) then
  begin
    Self.MissingDevice := UIni.Ini.MicrophonesDevices[Self.ProfileIndex];
    SelectedDevice := Length(Devices);
    SetLength(Devices, SelectedDevice + 1);
    Devices[SelectedDevice] := ULanguage.Language.Translate('SING_OPTIONS_MICROPHONES_UNPLUGGED') + ': ' + UIni.Ini.MicrophonesDevices[Self.ProfileIndex];
  end;

  Self.DeviceIndex := SelectedDevice;
  Self.InputIndex := UIni.Ini.MicrophonesInputs[Self.ProfileIndex];
  Self.ChannelIndex := UIni.Ini.MicrophonesChannels[Self.ProfileIndex];
  Self.BoostIndex := UIni.Ini.MicrophonesBoosts[Self.ProfileIndex];
  Self.UpdateSelectSlideOptions(UThemes.Theme.OptionsMicrophones.SelectMicBoost, Self.Boost, MicBoost, Self.BoostIndex);
  Self.ThresholdIndex := UIni.Ini.MicrophonesThresholds[Self.ProfileIndex];
  Self.UpdateSelectSlideOptions(UThemes.Theme.OptionsMicrophones.SelectThreshold, Self.Threshold, UIni.IThreshold, Self.ThresholdIndex);
  Self.UpdateSelectSlideOptions(UThemes.Theme.OptionsMicrophones.SelectSlideCard, Self.Card, Devices, Self.DeviceIndex);
  Self.UpdateInputDevice();
end;

{ Store the selected options in the current profile }
procedure TScreenOptionsMicrophones.SaveProfile;
var
  Device: TAudioInputDevice;
begin
  Device := Self.GetSelectedDevice();
  if Assigned(Device) then
    UIni.Ini.MicrophonesDevices[Self.ProfileIndex] := UIni.Ini.InputDeviceConfig[Device.CfgIndex].Name
  else if Self.DeviceIndex = 0 then
    UIni.Ini.MicrophonesDevices[Self.ProfileIndex] := ''
  else
    UIni.Ini.MicrophonesDevices[Self.ProfileIndex] := Self.MissingDevice;

  UIni.Ini.MicrophonesInputs[Self.ProfileIndex] := Self.InputIndex;
  UIni.Ini.MicrophonesChannels[Self.ProfileIndex] := Self.ChannelIndex;
  UIni.Ini.MicrophonesBoosts[Self.ProfileIndex] := Self.BoostIndex;
  UIni.Ini.MicrophonesThresholds[Self.ProfileIndex] := Self.ThresholdIndex;
end;

{ Update inputs and channels with the available ones in the selected device }
procedure TScreenOptionsMicrophones.UpdateInputDevice;
var
  I: integer;
  Device: TAudioInputDevice;
  Inputs, Channels: array of UTF8String;
begin
  Device := Self.GetSelectedDevice();
  Self.SelectsS[Self.Input].Visible := Assigned(Device);
  Self.SelectsS[Self.Channel].Visible := Assigned(Device);
  Self.SelectsS[Self.Boost].Visible := Assigned(Device);
  Self.SelectsS[Self.Threshold].Visible := Assigned(Device);
  if not Assigned(Device) then
    Exit;

  SetLength(Inputs, Length(Device.Source));
  for I := 0 to High(Inputs) do
    Inputs[I] := Device.Source[I].Name;

  Inputs[0] := ULanguage.Language.Translate('C_DEFAULT'); // first source always is the default one

  SetLength(Channels, Length(Device.CaptureChannel));
  for I := 0 to High(Channels) do
    Channels[I] := IntToStr(I + 1);

  Self.InputIndex := EnsureRange(Self.InputIndex, 0, High(Inputs));
  Self.ChannelIndex := EnsureRange(Self.ChannelIndex, 0, High(Channels));
  Self.UpdateSelectSlideOptions(UThemes.Theme.OptionsMicrophones.SelectSlideInput, Self.Input, Inputs, Self.InputIndex);
  Self.UpdateSelectSlideOptions(UThemes.Theme.OptionsMicrophones.SelectSlideChannel, Self.Channel, Channels, Self.ChannelIndex);
end;

procedure TScreenOptionsMicrophones.OnShow;
begin
  inherited;

  // BgMusic distracts too much, pause it
  UMusic.SoundLib.PauseBgMusic();

  Self.Interaction := 0;
  Self.LoadProfile();
  Self.StartPreview();
end;

procedure TScreenOptionsMicrophones.OnHide;
begin
  Self.StopPreview();
end;

{ Capture the channel of the current profile. Any previous preview is stopped }
procedure TScreenOptionsMicrophones.StartPreview;
var
  Device: TAudioInputDevice;
begin
  Self.StopPreview();
  Device := Self.GetSelectedDevice();
  if Assigned(Device) then
  begin
    // the device reads its input source from here when it starts
    UIni.Ini.InputDeviceConfig[Device.CfgIndex].Input := Self.InputIndex;
    Self.PreviewBuffer.Clear();
    Self.PreviewBuffer.Boost := Self.BoostIndex;
    Self.PreviewBuffer.ThresholdIndex := Self.ThresholdIndex;
    FillChar(Self.ChannelPeak, SizeOf(TPeakInfo), 0);
    Device.LinkCaptureBuffer(Self.ChannelIndex, Self.PreviewBuffer);
    Device.Start();
    Self.PreviewDeviceIndex := Self.DeviceIndex - 1;

    // volume must be polled again
    Self.NextVolumePollTime := 0;
  end;
end;

procedure TScreenOptionsMicrophones.StopPreview;
var
  I: integer;
  Device: TAudioInputDevice;
begin
  if (Self.PreviewDeviceIndex >= 0) and (Self.PreviewDeviceIndex <= High(URecord.AudioInputProcessor.DeviceList)) then
  begin
    Device := URecord.AudioInputProcessor.DeviceList[Self.PreviewDeviceIndex];
    Device.Stop();
    for I := 0 to High(Device.CaptureChannel) do
      Device.LinkCaptureBuffer(I, nil);
  end;
  Self.PreviewDeviceIndex := -1;
end;

procedure TScreenOptionsMicrophones.DrawVolume(x, y, Width, Height: single);
var
  x1, y1, x2, y2: single;
  VolBarInnerWidth: integer;
  Volume: single;
const
  VolBarInnerHSpacing = 2;
  VolBarInnerVSpacing = 1;
begin
  // coordinates for black rect
  x1 := x;
  y1 := y;
  x2 := x1 + Width;
  y2 := y1 + Height;

  // init blend mode
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
  glEnable(GL_BLEND);

  VolBarInnerWidth := Trunc(Width - 2*VolBarInnerHSpacing);

  // TODO: if no volume is available, show some info (a blue bar maybe)
  if (SourceVolume >= 0) then
    Volume := SourceVolume
  else
    Volume := 0;

  // coordinates for first half of the volume bar
  x1 := x + VolBarInnerHSpacing;
  x2 := x1 + VolBarInnerWidth * Volume;
  y1 := y1 + VolBarInnerVSpacing;
  y2 := y2 - VolBarInnerVSpacing;

  // draw volume-bar
  glBegin(GL_QUADS);
    // draw volume bar
    glColor3f(0.4, 0.3, 0.3);
    glVertex2f(x1, y1);
    glVertex2f(x1, y2);
    glColor3f(1, 0.1, 0.1);
    glVertex2f(x2, y2);
    glVertex2f(x2, y1);
  glEnd();

  { not needed anymore
  // coordinates for separator
  x1 := x + VolBarInnerHSpacing;
  x2 := x1 + VolBarInnerWidth;

  // draw separator
  glBegin(GL_LINE_STRIP);
    glColor4f(0.1, 0.1, 0.1, 0.2);
    glVertex2f(x1,        y2);
    glColor4f(0.4, 0.4, 0.4, 0.2);
    glVertex2f((x1+x2)/2, y2);
    glColor4f(0.1, 0.1, 0.1, 0.2);
    glVertex2f(x2,        y2);
  glEnd();
  }

  glDisable(GL_BLEND);
end;

procedure DrawVUMeter(Buffer: TCaptureBuffer; var Peak: TPeakInfo; const State: TDrawState; x, y, Width, Height: single);
var
  x1, y1, x2, y2: single;
  Volume, PeakVolume: single;
  Delta: single;
  VolBarInnerWidth: integer;
const
  VolBarInnerHSpacing = 2;
  VolBarInnerVSpacing = 1;
begin
  // coordinates for black rect
  x1 := x;
  y1 := y;
  x2 := x1 + Width;
  y2 := y1 + Height;

  // init blend mode
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
  glEnable(GL_BLEND);

  // draw black background-rect
  glColor4f(0, 0, 0, 0.8);
  glBegin(GL_QUADS);
    glVertex2f(x1, y1);
    glVertex2f(x2, y1);
    glVertex2f(x2, y2);
    glVertex2f(x1, y2);
  glEnd();

  VolBarInnerWidth := Trunc(Width - 2*VolBarInnerHSpacing);

  // vertical positions
  y1 := y1 + VolBarInnerVSpacing;
  y2 := y2 - VolBarInnerVSpacing;

  // coordinates for bevel
  x1 := x + VolBarInnerHSpacing;
  x2 := x1 + VolBarInnerWidth;

  glBegin(GL_QUADS);
    Volume := Buffer.MaxSampleVolume();

    // coordinates for volume bar
    x1 := x + VolBarInnerHSpacing;
    x2 := x1 + VolBarInnerWidth * Volume;

    // draw volume bar
    glColor3f(State.RD, State.GD, State.BD);
    glVertex2f(x1, y1);
    glVertex2f(x1, y2);
    glColor3f(State.R, State.G, State.B);
    glVertex2f(x2, y2);
    glVertex2f(x2, y1);

    Delta := (SDL_GetTicks() - Peak.Time)/1000;
    PeakVolume := Max(Peak.Volume - Delta*Delta*PeakDecay, 0);

    // determine new peak-volume
    if (Volume > PeakVolume) then
    begin
      PeakVolume := Volume;
      Peak.Volume := Volume;
      Peak.Time := SDL_GetTicks();
    end;

    x1 := x + VolBarInnerHSpacing + VolBarInnerWidth * PeakVolume;
    x2 := x1 + 2;

    // draw peak
    glColor3f(0.8, 0.8, 0.8);
    glVertex2f(x1, y1);
    glVertex2f(x1, y2);
    glVertex2f(x2, y2);
    glVertex2f(x2, y1);

    // draw threshold
    x1 := x + VolBarInnerHSpacing;
    x2 := x1 + VolBarInnerWidth * IThresholdVals[Buffer.ThresholdIndex];

    glColor4f(0.3, 0.3, 0.3, 0.6);
    glVertex2f(x1, y1);
    glVertex2f(x1, y2);
    glVertex2f(x2, y2);
    glVertex2f(x2, y1);
  glEnd();

  glDisable(GL_BLEND);
end;

procedure TScreenOptionsMicrophones.DrawPitch(const State: TDrawState; x, y, Width, Height: single);
var
  x1, y1, x2, y2: single;
  i: integer;
  ToneBoxWidth: real;
  ToneString: string;
  ToneStringWidth, ToneStringHeight: real;
  ToneStringMaxWidth: real;
  ToneStringCenterXOffset: real;
const
  PitchBarInnerHSpacing = 3;
  PitchBarInnerVSpacing = 1;
begin
  // calc tone pitch
  Self.PreviewBuffer.AnalyzeBuffer();

  // coordinates for black rect
  x1 := x;
  y1 := y;
  x2 := x + Width;
  y2 := y + Height;

  // init blend mode
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
  glEnable(GL_BLEND);

  // draw black background-rect
  glColor4f(0, 0, 0, 0.8);
  glBegin(GL_QUADS);
    glVertex2f(x1, y1);
    glVertex2f(x2, y1);
    glVertex2f(x2, y2);
    glVertex2f(x1, y2);
  glEnd();

  // coordinates for tone boxes
  ToneBoxWidth := Width / NumHalftones;
  y1 := y1 + PitchBarInnerVSpacing;
  y2 := y2 - PitchBarInnerVSpacing;

  glBegin(GL_QUADS);
    // draw tone boxes
    for i := 0 to NumHalftones-1 do
    begin
      x1 := x + i * ToneBoxWidth + PitchBarInnerHSpacing;
      x2 := x1 + ToneBoxWidth - 2*PitchBarInnerHSpacing;

      if ((Self.PreviewBuffer.ToneValid) and
          (Self.PreviewBuffer.ToneAbs = i)) then
      begin
        // highlight current tone-pitch
        glColor3f(1, i / (NumHalftones-1), 0)
      end
      else
      begin
        // grey other tone-pitches
        glColor3f(0.3, i / (NumHalftones-1) * 0.3, 0);
      end;

      glVertex2f(x1, y1);
      glVertex2f(x2, y1);
      glVertex2f(x2, y2);
      glVertex2f(x1, y2);
    end;
  glEnd();

  glDisable(GL_BLEND);

  ///
  // draw the name of the tone
  ///////

  ToneString := Self.PreviewBuffer.ToneString;
  ToneStringHeight := ChannelBarsTotalHeight;

  // initialize font
  // TODO: what about reflection, italic etc.?
  SetFontSize(ToneStringHeight/2);

  // center
  // Note: for centering let us assume that G#4 has the max. horizontal extent
  ToneStringWidth := glTextWidth(ToneString);
  ToneStringMaxWidth := glTextWidth('G#4');
  ToneStringCenterXOffset := (ToneStringMaxWidth-ToneStringWidth) / 2;

  // draw

  SetFontPos(x-20, y);
  glColor3f(1, 1, 1);
  glPrint(ToneString);
end;

function TScreenOptionsMicrophones.Draw: boolean;
var
  SelectSlide: TSelectSlide;
  BarYOffset: real;
  State: TDrawState;
begin
  DrawBG;
  DrawFG;

  if (Self.PreviewDeviceIndex >= 0) and (Self.PreviewDeviceIndex <= High(URecord.AudioInputProcessor.DeviceList)) then
  begin
    // update source volume
    if (SDL_GetTicks() >= NextVolumePollTime) then
    begin
      NextVolumePollTime := SDL_GetTicks() + 500; // next poll in 500ms
      SourceVolume := URecord.AudioInputProcessor.DeviceList[Self.PreviewDeviceIndex].GetVolume();
    end;

    SelectSlide := Self.SelectsS[Self.Input];
    BarYOffset := SelectSlide.TextureSBG.Y + SelectSlide.TextureSBG.H + BarUpperSpacing;
    DrawVolume(SelectSlide.TextureSBG.X, BarYOffset, SelectSlide.TextureSBG.W, BarHeight);

    // white because any player can use this microphone
    State.R := 1;
    State.G := 1;
    State.B := 1;
    State.RD := 0.2 * State.R;
    State.GD := 0.2 * State.G;
    State.BD := 0.2 * State.B;

    SelectSlide := Self.SelectsS[Self.Channel];
    BarYOffset := SelectSlide.TextureSBG.Y + SelectSlide.TextureSBG.H + BarUpperSpacing;
    DrawVUMeter(Self.PreviewBuffer, Self.ChannelPeak, State, SelectSlide.TextureSBG.X, BarYOffset, SelectSlide.TextureSBG.W, BarHeight);
    DrawPitch(State, SelectSlide.TextureSBG.X, BarYOffset + BarHeight, SelectSlide.TextureSBG.W, BarHeight);
  end;

  Result := true;
end;

end.
