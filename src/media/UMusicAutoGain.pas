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

unit UMusicAutoGain;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  SysUtils,
  UMusic;

type
  {**
   * Normalizes the volume of the songs while they are played.
   * The gain is reduced immediately if a peak exceeds the target level and is
   * increased slowly if the music has been below it for a while.
   *}
  TMusicAutoGain = class(TSoundEffect)
    private
      const
        TARGET = 0.94; //level that peaks should not exceed (0..1)
        QUIET = 0.03; //level below which the gain is not increased (0..1)
        RATE = 0.01; //speed of the gain changes
        DELAY = 0.35; //seconds below target needed to increase the gain
      var
        Gain: single; //current gain
        Peak: single; //highest input level since the last gain change
        Channels: integer;
        RaiseDelay: integer; //DELAY in frames
        RaiseCounter: integer;
    public
      constructor Create(FormatInfo: TAudioFormatInfo);
      procedure Callback(Buffer: PByteArray; BufSize: integer); override;
      class function CanEnable(FormatInfo: TAudioFormatInfo): boolean;
  end;

implementation

uses
  Math,
  UIni;

class function TMusicAutoGain.CanEnable(FormatInfo: TAudioFormatInfo): boolean;
begin
  Result := (UIni.Ini.MusicAutoGain > 0) and (FormatInfo.Format = asfS16);
end;

constructor TMusicAutoGain.Create(FormatInfo: TAudioFormatInfo);
begin
  inherited Create();
  Self.Gain := 1;
  Self.Peak := 0;
  Self.Channels := FormatInfo.Channels;
  Self.RaiseDelay := Round(Self.DELAY * FormatInfo.SampleRate);
  Self.RaiseCounter := 0;
end;

procedure TMusicAutoGain.Callback(Buffer: PByteArray; BufSize: integer);
var
  Sample: PSmallInt;
  FrameIndex, ChannelIndex: integer;
  Level: single;
begin
  Sample := PSmallInt(Buffer);
  for FrameIndex := 1 to BufSize div (Self.Channels * SizeOf(SmallInt)) do
  begin
    //all channels share the same gain to keep the stereo balance
    Level := 0;
    for ChannelIndex := 0 to Self.Channels - 1 do
      Level := Max(Level, Abs(Sample[ChannelIndex] / -Low(SmallInt)));

    Self.Peak := Max(Self.Peak, Level);
    Inc(Self.RaiseCounter);
    if Level * Self.Gain > Self.TARGET then
    begin
      Self.Gain -= 2 * Self.RATE * Level * Self.Gain / Self.TARGET;
      Self.Peak := 0;
      Self.RaiseCounter := 0;
    end
    else if Self.RaiseCounter >= Self.RaiseDelay then
    begin
      if Self.Peak > Self.QUIET then //do not amplify the noise of silences
        Self.Gain += Self.RATE * Self.TARGET / (Self.Peak * Self.Gain);

      Self.Peak := 0;
      Self.RaiseCounter := Self.RaiseDelay div 2; //next increases need only half of the time
    end;

    for ChannelIndex := 0 to Self.Channels - 1 do
      Sample[ChannelIndex] := EnsureRange(Round(Sample[ChannelIndex] * Self.Gain), Low(SmallInt), High(SmallInt));

    Inc(Sample, Self.Channels);
  end;
end;

end.
