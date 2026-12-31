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

unit USongQueue;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UMenu,
  USong;

type
  TSongArray = array of USong.TSong;

  { Songs to sing one after another without going through the song selection }
  TSongQueue = class
    private
      Songs: array of string; //MD5 of the songs, because the objects are created again on reload
      function FindSong(const MD5: string): USong.TSong;
    public
      Active: boolean; //the next song starts alone after a countdown, otherwise it waits for a confirmation
      ShowScores: boolean; //show the scores after each song instead of go to the next one
      Name: UTF8String; //name of the playlist
      procedure LoadPlaylist(const Index: integer);
      procedure RemoveFirst();
      procedure Clear();
      function GetSong(): USong.TSong;
      function GetFollowingSongs(): TSongArray;
      function IsAvailable(): boolean;
      function GetNextScreen(): PMenu;
      function GetScreenAfterSing(): PMenu;
      procedure ShowNotification();
  end;

var
  SongQueue: TSongQueue;

implementation

uses
  SysUtils,
  UGraphic,
  UIni,
  ULanguage,
  UNote,
  UParty,
  UPlaylist,
  UScreenSongQueue,
  UScreenTop10,
  USongs;

{ Replace the queue with the songs of a playlist }
procedure TSongQueue.LoadPlaylist(const Index: integer);
var
  Item: UPlaylist.TPlaylistItem;
  MD5: string;
begin
  Self.Clear();
  Self.Name := UPlaylist.PlayListMan.Playlists[Index].Name;
  for Item in UPlaylist.PlayListMan.Playlists[Index].Items do
  begin
    MD5 := USongs.CatSongs.Song[Item.SongID].MD5;
    if (MD5 <> '') and (MD5 <> 'unknown') then //the second one is set when it can't be calculated
    begin
      SetLength(Self.Songs, Length(Self.Songs) + 1);
      Self.Songs[High(Self.Songs)] := MD5;
    end;
  end;
end;

procedure TSongQueue.RemoveFirst();
var
  I: integer;
begin
  if Length(Self.Songs) = 0 then
    Exit;

  for I := 1 to High(Self.Songs) do
    Self.Songs[I - 1] := Self.Songs[I];

  SetLength(Self.Songs, High(Self.Songs));
end;

procedure TSongQueue.Clear();
begin
  SetLength(Self.Songs, 0);
  Self.Active := false;
end;

{ Search first the songs that can be selected and then all, because duets can be hidden }
function TSongQueue.FindSong(const MD5: string): USong.TSong;
var
  I: integer;
begin
  for I := 0 to High(USongs.CatSongs.Song) do
    if USongs.CatSongs.Song[I].MD5 = MD5 then
      Exit(USongs.CatSongs.Song[I]);

  for I := 0 to USongs.Songs.SongList.Count - 1 do
    if USong.TSong(USongs.Songs.SongList[I]).MD5 = MD5 then
      Exit(USong.TSong(USongs.Songs.SongList[I]));

  Result := nil;
end;

{ Next song or nil if there are none. The ones that no longer exist are removed }
function TSongQueue.GetSong(): USong.TSong;
begin
  Result := nil;
  if not USongs.Songs.GetLoadProgress().Finished then
    Exit;

  while (Result = nil) and (Length(Self.Songs) > 0) do
  begin
    Result := Self.FindSong(Self.Songs[0]);
    if Result = nil then
      Self.RemoveFirst();
  end;
end;

{ Songs that go after the next one, without the ones that no longer exist }
function TSongQueue.GetFollowingSongs(): TSongArray;
var
  I: integer;
  Song: USong.TSong;
begin
  SetLength(Result, 0);
  for I := 1 to High(Self.Songs) do
  begin
    Song := Self.FindSong(Self.Songs[I]);
    if Assigned(Song) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Song;
    end;
  end;
end;

{ The queue is only used when singing normal songs, not in party modes or medleys }
function TSongQueue.IsAvailable(): boolean;
begin
  Result := (UGraphic.ScreenSong.Mode = smNormal) and (not UParty.Party.bPartyGame) and Assigned(Self.GetSong());
end;

{ Screen to go after a song: the summary of the next one or the song selection if there are no more }
function TSongQueue.GetNextScreen(): PMenu;
begin
  if Self.IsAvailable() then
  begin
    if not Assigned(UGraphic.ScreenSongQueue) then //load the screens only the first time
      UGraphic.ScreenSongQueue := UScreenSongQueue.TScreenSongQueue.Create();

    Result := @UGraphic.ScreenSongQueue;
  end
  else
  begin
    Self.Active := false;
    Result := @UGraphic.ScreenSong;
  end;
end;

{ Screen to go when a song ends: the scores or, if they are skipped, the summary of the next song }
function TSongQueue.GetScreenAfterSing(): PMenu;
begin
  if Self.Active and (not Self.ShowScores) and (UGraphic.ScreenSong.Mode = smNormal) then
  begin
    if not UNote.CurrentSong.isDuet then //the scores of duets are never saved
      UScreenTop10.TScreenTop10.SaveScores();

    Result := Self.GetNextScreen();
  end
  else
    Result := @UGraphic.ScreenScore;
end;

{ Show which song is the next one and who is going to sing it }
procedure TSongQueue.ShowNotification();
var
  I: integer;
  Song: USong.TSong;
  Players: UTF8String;
begin
  if not Self.IsAvailable() then
    Exit;

  Song := Self.GetSong();
  Players := UIni.Ini.Name[0];
  for I := 1 to UNote.PlayersPlay - 1 do
    Players := Players + ', ' + UIni.Ini.Name[I];

  UGraphic.ScreenNotification.ShowMessage(
    ULanguage.Language.Translate('SONG_QUEUE_NEXT') + ': ' + Song.Artist + ' - ' + Song.Title + ' (' + Players + ')',
    5
  );
end;

end.
