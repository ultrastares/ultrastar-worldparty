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
      Profile: cardinal;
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
  if Self.ParseAvatarMouse(MouseButton, BtnDown, MouseX, MouseY, 4, AvatarClicked) then
  begin
    if AvatarClicked then
      Self.Avatars[Self.ProfileIndex] := Self.AvatarTarget;
    Exit(true);
  end;
  Result := inherited ParseMouse(MouseButton, BtnDown, X, Y);
end;

function TScreenOptionsProfiles.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if PressedDown then
  begin
    if (Self.Interaction = 1) and UUnicodeUtils.IsPrintableChar(CharCode) then
    begin
      if (CharCode <> Ord('|')) and (Length(Self.Button[Self.PlayerName].Text[1].Text) < 12) then //| is the separator used to save the profiles
      begin
        Self.Button[Self.PlayerName].Text[1].Text := Self.Button[Self.PlayerName].Text[1].Text + UCS4ToUTF8String(CharCode);
        Self.Names[Self.ProfileIndex] := Self.Button[Self.PlayerName].Text[1].Text;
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
        if Self.Interaction = 1 then
          Self.Button[Self.PlayerName].Text[1].DeleteLastLetter()
        else
            Self.ParseInput(SDLK_ESCAPE, CharCode, PressedDown);
      SDLK_RETURN:
        if Self.Interaction = 5 then
          Self.ParseInput(SDLK_ESCAPE, 0, true);
      SDLK_UP :
        Self.InteractPrev();
      SDLK_DOWN:
        Self.InteractNext();
      SDLK_LEFT, SDLK_RIGHT:
        case Self.Interaction of
          4:
            begin
              Self.MoveAvatar(PressedKey = SDLK_RIGHT);
              Self.Avatars[Self.ProfileIndex] := Self.AvatarTarget;
            end
          else if Self.Interaction in [0, 2, 3] then
          begin
            UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Option);
            if PressedKey = SDLK_RIGHT then
              Self.InteractInc()
            else
              Self.InteractDec();

            case Self.Interaction of
              0: Self.RefreshProfile();
              2:
                begin
                  Self.Colors[Self.ProfileIndex] := Self.ColorIndex;
                  Self.RefreshProfile();
                end;
              3: Self.Levels[Self.ProfileIndex] := Self.LevelIndex;
            end;
          end;
        end;
    end;
    if Self.Interaction = 1 then //save name value on write or delete
      Self.Names[Self.ProfileIndex] := Self.Button[Self.PlayerName].Text[1].Text;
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

  Self.LoadFromTheme(UThemes.Theme.OptionsProfiles);
  Self.Profile := Self.AddSelectSlide(UThemes.Theme.OptionsProfiles.SelectProfile, Self.ProfileIndex, Profiles);
  Self.PlayerName := Self.AddButton(UThemes.Theme.OptionsProfiles.ButtonName);
  Self.Button[Self.PlayerName].Text[1].Writable := true;
  Self.PlayerColor := Self.AddSelectSlide(UThemes.Theme.OptionsProfiles.SelectColor, Self.ColorIndex, PlayerColors, 'C_COLOR_');
  Self.PlayerSelectLevel := Self.AddSelectSlide(UThemes.Theme.OptionsProfiles.SelectLevel, Self.LevelIndex, UIni.IDifficulty, 'OPTION_VALUE_');
  Self.AddText(UThemes.Theme.OptionsProfiles.TextAvatar);
  Self.PlayerAvatar := Self.AddButton(UThemes.Theme.OptionsProfiles.ButtonAvatar);
  // same position inside of the frame as in the player selector
  Self.AvatarTheme.X := UThemes.Theme.OptionsProfiles.ButtonAvatar.X + UThemes.Theme.PlayerSelector.PlayerAvatar.X - UThemes.Theme.PlayerSelector.PlayerButtonAvatar.X;
  Self.AvatarTheme.Y := UThemes.Theme.OptionsProfiles.ButtonAvatar.Y + UThemes.Theme.PlayerSelector.PlayerAvatar.Y - UThemes.Theme.PlayerSelector.PlayerButtonAvatar.Y;
  Self.AddText(UThemes.Theme.OptionsProfiles.ProfileDesc);
  Self.AddText(UThemes.Theme.OptionsProfiles.NameDesc);
  Self.AddText(UThemes.Theme.OptionsProfiles.ColorDesc);
  Self.AddText(UThemes.Theme.OptionsProfiles.LevelDesc);
  Self.AddButton(UThemes.Theme.OptionsProfiles.ButtonExit);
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
  Self.Button[Self.PlayerName].Text[1].Text := Self.Names[Self.ProfileIndex];
  Self.SelectsS[Self.PlayerColor].SetSelectOpt(Self.Colors[Self.ProfileIndex]);
  Self.SelectsS[Self.PlayerSelectLevel].SetSelectOpt(Self.Levels[Self.ProfileIndex]);
  if (Self.Avatars[Self.ProfileIndex] < 0) or (Self.Avatars[Self.ProfileIndex] >= Length(Self.PlayerAvatarButton)) then
  begin
    ULog.Log.LogWarn('Avatar index is no longer available for profile ' + IntToStr(Self.ProfileIndex + 1), 'TScreenOptionsProfiles.RefreshProfile');
    Self.Avatars[Self.ProfileIndex] := 0;
  end;
  Self.SkipTo(Self.Avatars[Self.ProfileIndex]);
  Self.PlayerColorButton(Self.Colors[Self.ProfileIndex] + 1);
  Col := UThemes.GetPlayerLightColor(Self.Colors[Self.ProfileIndex] + 1);
  Self.SelectsS[Self.Profile].SBGColR:= Col.R;
  Self.SelectsS[Self.Profile].SBGColG:= Col.G;
  Self.SelectsS[Self.Profile].SBGColB:= Col.B;
  Col := UThemes.GetPlayerColor(Self.Colors[Self.ProfileIndex] + 1);
  Self.SelectsS[Self.Profile].SBGDColR:= Col.R;
  Self.SelectsS[Self.Profile].SBGDColG:= Col.G;
  Self.SelectsS[Self.Profile].SBGDColB:= Col.B;
  Self.SelectsS[Self.Profile].SetSelect(false);
end;

end.
