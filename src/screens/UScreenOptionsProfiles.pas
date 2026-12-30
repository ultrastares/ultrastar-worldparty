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


unit UScreenOptionsProfiles;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UCommon,
  sdl2,
  UAvatars,
  UMenu,
  UDisplay,
  UMusic,
  UFiles,
  UIni,
  UScreenPlayerSelectorBase,
  UThemes;

type

  TScreenOptionsProfiles = class(UScreenPlayerSelectorBase.TScreenPlayerSelectorBase)
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      function ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean; override;
      procedure OnShow; override;
    private
      ProfileIndex: integer;
      procedure RefreshProfile();
  end;

implementation

uses
  SysUtils,
  UGraphic,
  ULog,
  UUnicodeUtils;

function TScreenOptionsProfiles.ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean;
var
  MouseX, MouseY: integer;
  AvatarClicked: boolean;
begin
  MouseX := X;
  MouseY := Y;
  Self.TransferMouseCords(MouseX, MouseY);
  if Self.ParseAvatarMouse(MouseButton, BtnDown, MouseX, MouseY, AvatarClicked) then
  begin
    if AvatarClicked then
      Self.Avatars[Self.ProfileIndex] := Self.PlayerAvatarButtonMD5[Self.AvatarTarget];
    Exit(true);
  end;
  Result := inherited ParseMouse(MouseButton, BtnDown, X, Y);
end;

function TScreenOptionsProfiles.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if PressedDown then
  begin
    if Self.IsSelected('ButtonName') and UUnicodeUtils.IsPrintableChar(CharCode) then
    begin
      if (CharCode <> Ord('|')) and (Length(Self.ButtonByName('ButtonName').Text[1].Text) < 12) then //| is the separator used to save the profiles
      begin
        Self.ButtonByName('ButtonName').Text[1].Text := Self.ButtonByName('ButtonName').Text[1].Text + UCS4ToUTF8String(CharCode);
        Self.Names[Self.ProfileIndex] := Self.ButtonByName('ButtonName').Text[1].Text;
      end;
      Exit;
    end;

    case PressedKey of
      SDLK_ESCAPE:
        begin
          UIni.Ini.SaveProfiles(Self.Names, Self.Colors, Self.Levels, Self.Avatars);
          UAvatars.GetAvatarsList().LoadConfig();
          Self.FadeTo(@UGraphic.ScreenOptions, UMusic.SoundLib.Back);
        end;
      SDLK_BACKSPACE:
        if Self.IsSelected('ButtonName') then
          Self.ButtonByName('ButtonName').Text[1].DeleteLastLetter()
        else
            Self.ParseInput(SDLK_ESCAPE, CharCode, PressedDown);
      SDLK_RETURN:
        if Self.IsSelected('ButtonExit') then
          Self.ParseInput(SDLK_ESCAPE, 0, true);
      SDLK_UP :
        Self.InteractPrev();
      SDLK_DOWN:
        Self.InteractNext();
      SDLK_LEFT, SDLK_RIGHT:
        if Self.IsSelected('ButtonAvatar') then
        begin
          Self.MoveAvatar(PressedKey = SDLK_RIGHT);
          Self.Avatars[Self.ProfileIndex] := Self.PlayerAvatarButtonMD5[Self.AvatarTarget];
        end
        else if Self.ChangeSelect(PressedKey = SDLK_RIGHT) then
          case Self.InteractionName of
            'SelectProfile': Self.RefreshProfile();
            'SelectColor':
              begin
                Self.Colors[Self.ProfileIndex] := Self.ColorIndex;
                Self.RefreshProfile();
              end;
            'SelectLevel': Self.Levels[Self.ProfileIndex] := Self.LevelIndex;
          end;
    end;
    if Self.IsSelected('ButtonName') then //save name value on write or delete
      Self.Names[Self.ProfileIndex] := Self.ButtonByName('ButtonName').Text[1].Text;
  end;
end;

constructor TScreenOptionsProfiles.Create();
var
  I: integer;
  Profiles: array [0..UIni.MaxProfiles] of UTF8String;
begin
  inherited Create;
  for I := 0 to UIni.MaxProfiles do
    Profiles[I] := IntToStr(I + 1);

  Self.LoadScreen('OptionsProfiles');
  Self.BindSelect('SelectProfile', Self.ProfileIndex, Profiles);
  Self.BindSelect('SelectColor', Self.ColorIndex, PlayerColors, 'C_COLOR_');
  Self.BindSelect('SelectLevel', Self.LevelIndex, UIni.IDifficulty, 'OPTION_VALUE_');
  Self.ButtonByName('ButtonName').Text[1].Writable := true;
  Self.GenerateAvatars();
end;

procedure TScreenOptionsProfiles.OnShow();
var
  I: integer;
begin
  inherited;
  for I := 0 to UIni.MaxProfiles do
  begin
    Self.Names[I] := UIni.Ini.ProfilesNames[I];
    Self.Colors[I] := UIni.Ini.ProfilesColors[I];
    Self.Levels[I] := UIni.Ini.ProfilesLevels[I];
    Self.Avatars[I] := UIni.Ini.ProfilesAvatars[I];
  end;
  Self.RefreshProfile();
  Self.AvatarCurrent := Self.AvatarTarget;
  Self.IsScrolling := false;
end;

procedure TScreenOptionsProfiles.RefreshProfile();
var
  Col: TRGB;
begin
  Self.ButtonByName('ButtonName').Text[1].Text := Self.Names[Self.ProfileIndex];
  Self.SelectByName('SelectColor').SetSelectOpt(Self.Colors[Self.ProfileIndex]);
  Self.SelectByName('SelectLevel').SetSelectOpt(Self.Levels[Self.ProfileIndex]);
  Self.SkipTo(Self.GetAvatarIndex(Self.Avatars[Self.ProfileIndex]));
  if (Self.AvatarTarget = 0) and (Self.Avatars[Self.ProfileIndex] <> '') then
    ULog.Log.LogWarn('Avatar is no longer available for profile ' + IntToStr(Self.ProfileIndex + 1), 'TScreenOptionsProfiles.RefreshProfile');
  Self.PlayerColorButton(Self.Colors[Self.ProfileIndex] + 1);
  Col := UThemes.GetPlayerLightColor(Self.Colors[Self.ProfileIndex] + 1);
  Self.SelectByName('SelectProfile').SBGColR:= Col.R;
  Self.SelectByName('SelectProfile').SBGColG:= Col.G;
  Self.SelectByName('SelectProfile').SBGColB:= Col.B;
  Col := UThemes.GetPlayerColor(Self.Colors[Self.ProfileIndex] + 1);
  Self.SelectByName('SelectProfile').SBGDColR:= Col.R;
  Self.SelectByName('SelectProfile').SBGDColG:= Col.G;
  Self.SelectByName('SelectProfile').SBGDColB:= Col.B;
  Self.SelectByName('SelectProfile').SetSelect(false);
end;

end.
