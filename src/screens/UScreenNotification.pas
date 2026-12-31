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

unit UScreenNotification;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UMenu;

type
  { Message drawn over the current screen for a while. It doesn't receive any input }
  TScreenNotification = class(UMenu.TMenu)
    private
      Time: real; //seconds left
    public
      constructor Create; override;
      function Draw: boolean; override;
      procedure ShowMessage(const Msg: UTF8String; const Duration: real);
      procedure Close();
  end;

implementation

uses
  Math,
  UGraphic,
  UTime;

constructor TScreenNotification.Create;
begin
  inherited Create;

  Self.LoadScreen('Notification');
end;

procedure TScreenNotification.ShowMessage(const Msg: UTF8String; const Duration: real);
begin
  Self.TextByName('TextMessage').Text := Msg;
  Self.TextByName('TextMessage').CutWidth(Self.StaticByName('StaticMessage').Texture.W - 20);
  Self.Time := Duration;
end;

procedure TScreenNotification.Close();
begin
  Self.Time := 0;
end;

function TScreenNotification.Draw: boolean;
var
  Alpha: real;
begin
  Result := true;
  if Self.Time <= 0 then
    Exit;

  Alpha := Min(1, Self.Time / 0.3); //fade at the end
  Self.StaticByName('StaticMessage').Texture.Alpha := Alpha;
  Self.TextByName('TextMessage').Alpha := Alpha;
  Result := Self.DrawFG();
  if UGraphic.ScreenAct = UGraphic.Screens then //only once with two screens
    Self.Time := Self.Time - UTime.TimeSkip;
end;

end.
