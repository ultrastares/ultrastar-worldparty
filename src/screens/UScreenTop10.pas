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


unit UScreenTop10;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  SysUtils,
  sdl2,
  UDisplay,
  ULanguage,
  ULog,
  UMenu,
  UMusic,
  USongs;

type
  TScreenTop10 = class(TMenu)
    public
      Fadeout:         boolean;

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      function Draw: boolean; override;
  end;

implementation

uses
  Math,
  UDataBase,
  UGraphic,
  UMain,
  UIni,
  UNote,
  UUnicodeUtils;

function TScreenTop10.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if PressedDown then
  begin
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE,
      SDLK_RETURN:
        begin
          if (not Fadeout) then
          begin
            FadeTo(@ScreenSong);
            Fadeout := true;
          end;
        end;
      SDLK_SYSREQ:
        begin
          Display.SaveScreenShot;
        end;
    end;
  end;
end;

constructor TScreenTop10.Create;
begin
  inherited Create;
  Self.LoadScreen('Top10');
end;

procedure TScreenTop10.OnShow;
var
  I, J:		integer;
  Line: string;
  HasScore: boolean;
  data:   boolean;
  PMax:		integer;
  sung:		boolean; //score added? otherwise in wasn't sung!
  Report:	string;
begin
  inherited;

  sung := false;
  data := false;
  Fadeout := false;

  PMax := Ini.Players;
  if PMax = 4 then
    PMax := 5;
  for I := 0 to PMax do
  begin
    if (Round(Player[I].ScoreTotalInt) > 0) and (ScreenSing.SungToEnd) then
    begin
      DataBase.AddScore(CurrentSong, Ini.PlayerLevel[I], Ini.Name[I], Round(Player[I].ScoreTotalInt));
      sung:=true;
    end;
  end;

  try
    if sung then
    begin
       DataBase.WriteScore(CurrentSong);
    end;
    DataBase.ReadScore(CurrentSong);
  except
    on E : Exception do
    begin
      Report := 'Writing or reading songscore failed in Top-10-creen. Faulty database file?' + LineEnding +
      'Stacktrace:' + LineEnding;
      if E <> nil then
      begin
	      Report := Report + 'Exception class: ' + E.ClassName + LineEnding +
	      'Message: ' + E.Message + LineEnding;
      end;
      Report := Report + BackTraceStrFunc(ExceptAddr);
      for I := 0 to ExceptFrameCount - 1 do
      begin
	      Report := Report + LineEnding + BackTraceStrFunc(ExceptFrames[I]);
      end;
      Log.LogWarn(Report, 'UScreenTop10.OnShow');
    end;
  end;

  Self.TextByName('TextArtistTitle').Text := CurrentSong.Artist + ' - ' + CurrentSong.Title;

  for J := 0 to 2 do //10 lines for each difficulty level
  begin
    for I := 1 to 10 do
    begin
      Line := IntToStr(J * 10 + I);
      HasScore := I <= Length(CurrentSong.Score[J]);
      Self.TextByName('TextDate'+Line).Visible := HasScore;
      Self.TextByName('TextName'+Line).Visible := HasScore;
      Self.TextByName('TextScore'+Line).Visible := HasScore;
      if HasScore then
      begin
        data := true;
        Self.TextByName('TextDate'+Line).Text := CurrentSong.Score[J, I-1].Date;
        Self.TextByName('TextName'+Line).Text := CurrentSong.Score[J, I-1].Name;
        Self.TextByName('TextScore'+Line).Text := IntToStr(CurrentSong.Score[J, I-1].Score);
      end;
    end;
  end;
  // If there are no scores to show, go to next screen
  If (not data) then
  begin
    FadeTo(@ScreenSong);
    ScreenSong.OnShow(); //to restart background video
  end;
end;

function TScreenTop10.Draw: boolean;
begin
  Result := inherited Draw;
end;

end.
