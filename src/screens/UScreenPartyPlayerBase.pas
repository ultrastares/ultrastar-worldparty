{*
    UltraStar WorldParty - Karaoke Game

	UltraStar WorldParty is the legal property of its developers,
	whose names	are too numerous to list here. Please refer to the
	COPYRIGHT file distributed with this source distribution.

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the FreeMicrophones Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program. Check "LICENSE" file. If not, see
	<http://www.gnu.org/licenses/>.
 *}


unit UScreenPartyPlayerBase;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UMenu,
  UThemes;

type
  { Common part of the party screens to choose the microphone of each team or singer }
  TScreenPartyPlayerBase = class(TMenu)
    private
      MicrophoneOptions: array[0..2] of integer; //selected option of each slide
      MicrophoneTexts: array[0..2] of integer; //channel and device of each microphone
      Microphones: array[0..2] of integer; //selected microphones, 0 is without microphone
      MicrophoneThemes: array[0..2] of TThemeSelectSlide;
      MicrophonesCount: integer;
      procedure UpdateMicrophones();
    protected
      MicrophoneSelects: array[0..2] of integer;
      procedure AddMicrophone(Position: integer; ThemeSelect: TThemeSelectSlide; ThemeText: TThemeText);
      { Show the microphones of the given number of singers and select a free one for those that don't have any }
      procedure AssignMicrophones(Count: integer);
      { Update the microphones if the current interaction is one of them }
      procedure ChangeMicrophone();
      { Set the microphones to use in the party or show an error if some is missing }
      function SaveMicrophones(): boolean;
  end;

implementation

uses
  SysUtils,
  UCommon,
  UGraphic,
  ULanguage,
  UParty,
  URecord;

procedure TScreenPartyPlayerBase.AddMicrophone(Position: integer; ThemeSelect: TThemeSelectSlide; ThemeText: TThemeText);
begin
  Self.MicrophoneThemes[Position] := ThemeSelect;
  Self.MicrophoneSelects[Position] := Self.AddSelectSlide(ThemeSelect, Self.MicrophoneOptions[Position], ['']);
  Self.MicrophoneTexts[Position] := Self.AddText(ThemeText);
end;

procedure TScreenPartyPlayerBase.AssignMicrophones(Count: integer);
var
  I, J: integer;
  FreeMicrophones: TIntegerDynArray;
  Found: boolean;
begin
  Self.MicrophonesCount := Count;
  for I := Count to High(Self.Microphones) do
    Self.Microphones[I] := 0;

  for I := 0 to Count - 1 do
  begin
    FreeMicrophones := URecord.AudioInputProcessor.GetFreeMicrophones(Self.Microphones, I);
    Found := false;
    for J := 0 to High(FreeMicrophones) do
      Found := Found or (FreeMicrophones[J] = Self.Microphones[I]);

    if not Found then
    begin
      Self.Microphones[I] := 0;
      if Length(FreeMicrophones) > 0 then
        Self.Microphones[I] := FreeMicrophones[0];
    end;
  end;
  Self.UpdateMicrophones();
end;

{ Fill the options of each slide with its free microphones }
procedure TScreenPartyPlayerBase.UpdateMicrophones();
var
  I, J: integer;
  FreeMicrophones: TIntegerDynArray;
  Options: array of UTF8String;
begin
  for I := 0 to Self.MicrophonesCount - 1 do
  begin
    FreeMicrophones := URecord.AudioInputProcessor.GetFreeMicrophones(Self.Microphones, I);
    SetLength(Options, Length(FreeMicrophones) + 1);
    Options[0] := '-';
    Self.MicrophoneOptions[I] := 0;
    for J := 0 to High(FreeMicrophones) do
    begin
      Options[J + 1] := IntToStr(FreeMicrophones[J]);
      if FreeMicrophones[J] = Self.Microphones[I] then
        Self.MicrophoneOptions[I] := J + 1;
    end;
    Self.UpdateSelectSlideOptions(Self.MicrophoneThemes[I], Self.MicrophoneSelects[I], Options, Self.MicrophoneOptions[I]);
    Self.SelectsS[Self.MicrophoneSelects[I]].SetSelect(
      (Self.Interactions[Self.Interaction].Typ = iSelectS)
      and (Self.Interactions[Self.Interaction].Num = Self.MicrophoneSelects[I])
    );
    Self.Text[Self.MicrophoneTexts[I]].Text := URecord.AudioInputProcessor.GetMicrophoneDescription(Self.Microphones[I]);
  end;

  for I := 0 to High(Self.MicrophoneSelects) do
    if Self.MicrophoneSelects[I] > 0 then //0 is always other slide, so this one was not added
    begin
      Self.SelectsS[Self.MicrophoneSelects[I]].Visible := I < Self.MicrophonesCount;
      Self.Text[Self.MicrophoneTexts[I]].Visible := I < Self.MicrophonesCount;
    end;
end;

procedure TScreenPartyPlayerBase.ChangeMicrophone();
var
  I: integer;
  FreeMicrophones: TIntegerDynArray;
begin
  if Self.Interactions[Self.Interaction].Typ <> iSelectS then
    Exit;

  for I := 0 to Self.MicrophonesCount - 1 do
    if Self.Interactions[Self.Interaction].Num = Self.MicrophoneSelects[I] then
    begin
      FreeMicrophones := URecord.AudioInputProcessor.GetFreeMicrophones(Self.Microphones, I);
      if Self.MicrophoneOptions[I] = 0 then
        Self.Microphones[I] := 0
      else
        Self.Microphones[I] := FreeMicrophones[Self.MicrophoneOptions[I] - 1];
      Self.UpdateMicrophones();
      Exit;
    end;
end;

function TScreenPartyPlayerBase.SaveMicrophones(): boolean;
var
  I: integer;
begin
  Result := true;
  for I := 0 to Self.MicrophonesCount - 1 do
    Result := Result and (Self.Microphones[I] > 0);

  if not Result then
  begin
    UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('ERROR_MICROPHONE_MISSING'));
    Exit;
  end;

  SetLength(UParty.Party.Microphones, Self.MicrophonesCount);
  for I := 0 to Self.MicrophonesCount - 1 do
    UParty.Party.Microphones[I] := Self.Microphones[I];
end;

end.
