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


unit UScreenPlayerSelectorBase;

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
  UMenuButton,
  UMenuSelectSlide,
  UIni,
  UMusic,
  UNote,
  UScreenScore,
  UScreenSingController,
  ULog,
  UTexture,
  UThemes;

type
  TScreenPlayerSelectorBase = class(TMenu)
    public
      constructor Create; override;
      procedure OnShow; override;
      function Draw: boolean; override;
    protected
      AvatarTheme: TThemeButton;
      PlayerIndex: integer;
      ColorIndex: integer;
      LevelIndex: integer;
      AvatarCurrent: real;
      AvatarTarget: integer;
      IsScrolling: boolean;   // true if avatar flow is about to move
      Num: array[0..UIni.IMaxPlayerCount-1] of integer;
      PlayerAvatarButton: array of integer;
      PlayerAvatarButtonMD5: array of string;
      PlayerAvatars: array [0..UIni.IMaxPlayerCount-1] of integer;
      Names: array [0..UIni.MaxProfiles] of UTF8String;
      Colors: array [0..UIni.MaxProfiles] of integer;
      Levels: array [0..UIni.MaxProfiles] of integer;
      Avatars: array [0..UIni.MaxProfiles] of string; //MD5
      SingButtonPressed: boolean; //only change the screen with click on sing button
      procedure GenerateAvatars();
      function GetAvatarIndex(const MD5: string): integer;
      procedure PlayerColorButton(K: integer);
      procedure SetPlayerColor(Element: TButton; K: integer); overload;
      procedure SetPlayerColor(Element: TSelectSlide; K: integer); overload;
      function ParseAvatarMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer; out AvatarClicked: boolean): boolean;
      procedure MoveAvatar(Forward: boolean);
      procedure SkipTo(Target: cardinal); virtual;
  end;

implementation

uses
  Classes,
  Math,
  UAvatars,
  UCommon,
  UGraphic,
  ULanguage,
  UPath,
  USkins,
  USongs,
  UTime,
  UUnicodeUtils;

constructor TScreenPlayerSelectorBase.Create();
begin
  inherited;
  Self.AvatarTheme := UThemes.Theme.AvatarList.Avatar;
end;

procedure TScreenPlayerSelectorBase.OnShow();
begin
  inherited;
  Self.IsScrolling := false;
  Self.Interaction := 0;
end;

function TScreenPlayerSelectorBase.Draw(): boolean;
var
  Angle: real;
  B, I: integer;
  Factor: real;
  Padding: real;
  Pos: real;
  VS: integer;
  X: real;
begin
  if Self.IsScrolling then
  begin
    Self.AvatarCurrent := Self.AvatarCurrent + (Self.AvatarTarget - Self.AvatarCurrent) * Min(UTime.TimeSkip * 7, 1);
    if SameValue(Self.AvatarCurrent, Self.AvatarTarget, 0.002) then
    begin
      Self.IsScrolling := false;
      Self.AvatarCurrent := Self.AvatarTarget;
    end;
  end;
  VS := Length(Self.PlayerAvatarButton);
  Factor := 0.25 * UThemes.Theme.AvatarList.Count + 0.25;

  // Update positions of all avatars
  for I := 0 to High(Self.PlayerAvatarButton) do
  begin
    B := Self.PlayerAvatarButton[I];
    Self.Button[B].Visible := true;

    // Pos is the distance to the centered avatar in the range [-VS/2..+VS/2]
    Pos := I - Self.AvatarCurrent;
    if (Pos < -VS / 2) then
      Pos := Pos + VS
    else if (Pos > VS / 2) then
      Pos := Pos - VS;

    // Avoid overlapping of the front avatars.
    // Use an alternate position for the others.
    if (Abs(Pos) < (UThemes.Theme.AvatarList.Count / 2)) then
    begin
      if (UThemes.Theme.AvatarList.Count > 1) then
      begin
        Angle := Pi * (Pos / Min(VS, UThemes.Theme.AvatarList.Count)); // Range: (-1/4*Pi .. +1/4*Pi)
        Self.Button[B].H := Abs(Self.AvatarTheme.H * cos(Angle * 0.8));
        Self.Button[B].W := Abs(Self.AvatarTheme.W * cos(Angle * 0.8));
        Padding := (Self.Button[B].W - Self.AvatarTheme.W) / 2;
        X := Sin(Angle * 1.3) * 0.9;
        Self.Button[B].X := Self.AvatarTheme.X + (Self.AvatarTheme.W * Factor + UThemes.Theme.AvatarList.Distance) * X - Padding;
        Self.Button[B].Y := Self.AvatarTheme.Y + (Self.AvatarTheme.H - Abs(Self.AvatarTheme.H * cos(Angle))) * 0.5;
        Self.Button[B].Z := 0.95 - Abs(Pos) * 0.01;
        // Self.Button[B].Texture.Int := IfThen(B <> Self.PlayerAvatarButton[PlayerAvatars[PlayerIndex]], 0.7, 1);
      end
      else
      begin
        Self.Button[B].X := Self.AvatarTheme.X;
        Self.Button[B].Y := Self.AvatarTheme.Y;
        Self.AvatarCurrent := Self.AvatarTarget;
        Self.IsScrolling := false;
      end
    end
    else
      Self.Button[B].Visible := false;
  end;
  Result := inherited;
end;

{ Add the avatars inside of the frame ButtonAvatar of the screen }
procedure TScreenPlayerSelectorBase.GenerateAvatars();
var
  I: integer;
  Avatar: UAvatars.TAvatar;
  AvatarsTFPList: TFPList;
  AvatarsList: UAvatars.TAvatarList;
begin
  Self.AvatarTheme.X := Self.AvatarTheme.X + Round(Self.ButtonByName('ButtonAvatar').X);
  Self.AvatarTheme.Y := Self.AvatarTheme.Y + Round(Self.ButtonByName('ButtonAvatar').Y);
  AvatarsList := UAvatars.GetAvatarsList();
  AvatarsTFPList := AvatarsList.GetAvatars();
  SetLength(Self.PlayerAvatarButton, AvatarsTFPList.Count + 1);
  SetLength(Self.PlayerAvatarButtonMD5, AvatarsTFPList.Count + 1);
  Self.PlayerAvatarButton[0] := Self.AddButton(Self.AvatarTheme);
  Self.Button[Self.PlayerAvatarButton[0]].Texture := AvatarsList.GetPlayersNo()[1];
  Self.Button[Self.PlayerAvatarButton[0]].Selectable := false;
  Self.Button[Self.PlayerAvatarButton[0]].Selected := false;
  Self.Button[Self.PlayerAvatarButton[0]].Visible := false;
  for I := 1 to AvatarsTFPList.Count do
  begin
    Avatar := UAvatars.TAvatar(AvatarsTFPList[I - 1]);
    Self.PlayerAvatarButton[I] := Self.AddButton(Self.AvatarTheme);
    Self.PlayerAvatarButtonMD5[I] := Avatar.MD5;
    Self.Button[Self.PlayerAvatarButton[I]].Texture := Avatar.Texture;
    Self.Button[Self.PlayerAvatarButton[I]].Selectable := false;
    Self.Button[Self.PlayerAvatarButton[I]].Selected := false;
    Self.Button[Self.PlayerAvatarButton[I]].Visible := false;
  end;
end;

{ Position of the avatar in the list or 0 (no avatar) if it's not found }
function TScreenPlayerSelectorBase.GetAvatarIndex(const MD5: string): integer;
begin
  Result := High(Self.PlayerAvatarButtonMD5);
  while (Result > 0) and (Self.PlayerAvatarButtonMD5[Result] <> MD5) do
    Dec(Result);
end;

{ Set the player color in the frame of the avatars and in the picture of the player without avatar, and in the fields if the theme wants it }
procedure TScreenPlayerSelectorBase.PlayerColorButton(K: integer);
var
  Col: TRGB;
begin
  Col := GetPlayerColor(K);
  Self.Button[Self.PlayerAvatarButton[0]].Texture.ColR := Col.R;
  Self.Button[Self.PlayerAvatarButton[0]].Texture.ColG := Col.G;
  Self.Button[Self.PlayerAvatarButton[0]].Texture.ColB := Col.B;
  Self.SetPlayerColor(Self.ButtonByName('ButtonAvatar'), K);
  if UThemes.Theme.PlayerColorFields then
  begin
    Self.SetPlayerColor(Self.ButtonByName('ButtonName'), K);
    Self.SetPlayerColor(Self.SelectByName('SelectColor'), K);
    Self.SetPlayerColor(Self.SelectByName('SelectLevel'), K);
  end;
end;

procedure TScreenPlayerSelectorBase.SetPlayerColor(Element: TButton; K: integer);
var
  Col: TRGB;
begin
  Col := GetPlayerLightColor(K);
  Element.SelectColR := Col.R;
  Element.SelectColG := Col.G;
  Element.SelectColB := Col.B;
  Col := GetPlayerColor(K);
  Element.DeselectColR := Col.R;
  Element.DeselectColG := Col.G;
  Element.DeselectColB := Col.B;
  Element.SetSelect(Element.Selected); //to apply the new colors
end;

procedure TScreenPlayerSelectorBase.SetPlayerColor(Element: TSelectSlide; K: integer);
var
  Col: TRGB;
begin
  Col := GetPlayerLightColor(K);
  Element.SBGColR := Col.R;
  Element.SBGColG := Col.G;
  Element.SBGColB := Col.B;
  Col := GetPlayerColor(K);
  Element.SBGDColR := Col.R;
  Element.SBGDColG := Col.G;
  Element.SBGDColB := Col.B;
  Element.SetSelect(Element.Selected); //to apply the new colors
end;

function TScreenPlayerSelectorBase.ParseAvatarMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer; out AvatarClicked: boolean): boolean;
var
  I: integer;
begin
  AvatarClicked := false;
  for I := 0 to High(Self.PlayerAvatarButton) do
    if Self.Button[Self.PlayerAvatarButton[I]].Visible and
       InRegion(X, Y, Self.Button[Self.PlayerAvatarButton[I]].GetMouseOverArea()) and
       (MouseButton <> SDL_BUTTON_RIGHT) then
    begin
      Self.InteractionName := 'ButtonAvatar';
      if BtnDown then
        case MouseButton of
          SDL_BUTTON_LEFT:
            begin
              Self.SkipTo(I);
              AvatarClicked := true;
            end;
          SDL_BUTTON_WHEELDOWN, SDL_BUTTON_WHEELUP:
            Self.ParseInput(IfThen(MouseButton = SDL_BUTTON_WHEELDOWN, SDLK_RIGHT, SDLK_LEFT), 0, true);
        end;
      Exit(true);
    end;
  Result := false;
end;

procedure TScreenPlayerSelectorBase.MoveAvatar(Forward: boolean);
begin
  if Forward then
    Self.SkipTo(IfThen(Self.AvatarTarget + 1 >= Length(Self.PlayerAvatarButton), 0, Self.AvatarTarget + 1))
  else
    Self.SkipTo(IfThen(Self.AvatarTarget = 0, High(Self.PlayerAvatarButton), Self.AvatarTarget - 1));
end;

procedure TScreenPlayerSelectorBase.SkipTo(Target: cardinal);
begin
  if Target = Self.AvatarTarget then
    Exit;
  Self.IsScrolling := true;
  if (Target = 0) and (Self.AvatarTarget = Length(Self.PlayerAvatarButton) - 1) then //go to initial avatar if reach the end of subselection list
    Self.AvatarCurrent := -1
  else if (Target = Length(Self.PlayerAvatarButton) - 1) and (Self.AvatarTarget = 0) then //go to final avatar if reach the start of subselection list
    Self.AvatarCurrent := Length(Self.PlayerAvatarButton);

  Self.AvatarTarget := Target;
  Self.PlayerAvatars[Self.PlayerIndex] := Self.AvatarTarget;
end;

end.
