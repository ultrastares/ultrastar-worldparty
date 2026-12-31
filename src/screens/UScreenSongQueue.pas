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

unit UScreenSongQueue;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  UMenu;

type
  { Summary of the next song of the queue, with buttons or with a countdown if the queue is already started }
  TScreenSongQueue = class(UMenu.TMenu)
    private
      BarWidth: real; //width of the countdown bar when it's full
      Scores: integer; //value of the select: 0 to skip the scores and 1 to show them
      Time: real; //seconds left to start the song
      function IsPopupVisible(): boolean;
      procedure SetCountdown(const Enable: boolean);
      procedure ShowCover();
      procedure ShowFollowingSongs();
      procedure ShowPlayers();
      procedure ChangeScores(const Increase: boolean);
      procedure ShowSong();
      procedure StartSong();
      procedure SelectPlayers();
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure OnHide; override;
      function Draw: boolean; override;
  end;

implementation

uses
  Math,
  sdl2,
  SysUtils,
  UAvatars,
  UCommon,
  UDisplay,
  UGraphic,
  UIni,
  ULanguage,
  UMenuStatic,
  UMusic,
  UNote,
  UScreenPlayerSelector,
  USong,
  USongQueue,
  UTexture,
  UThemes,
  UTime;

const
  COUNTDOWN_TIME = 5;
  FOLLOWING_SONGS = 8; //lines in the theme, until the end of the cover
  PLAYLIST_WIDTH = 520; //maximum width of the name of the playlist
  SONG_WIDTH = 350; //maximum width of the artist and title of each song
  PLAYER_WIDTH = 84; //maximum width of the names of the players

{ Remove all songs of the queue and return to the song selection if it's confirmed in the popup }
procedure ConfirmExit(Value: boolean; Data: Pointer);
begin
  if Value then
  begin
    USongQueue.SongQueue.Clear();
    UGraphic.ScreenSongQueue.FadeTo(@UGraphic.ScreenSong);
  end;
end;

constructor TScreenSongQueue.Create;
begin
  inherited Create;

  Self.LoadScreen('Queue');
  Self.BarWidth := Self.StaticByName('StaticCountdown').Texture.W;
end;

function TScreenSongQueue.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if not PressedDown then
    Exit;

  case PressedKey of
    SDLK_ESCAPE, SDLK_BACKSPACE:
    begin
      UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Back);
      if USongQueue.SongQueue.Active then //stop the countdown to be able to choose what to do
      begin
        USongQueue.SongQueue.Active := false;
        Self.SetCountdown(false);
      end
      else
        UGraphic.ScreenPopupCheck.ShowPopup('MSG_QUIT_USWP', @ConfirmExit, nil);
    end;
    SDLK_RETURN:
      if USongQueue.SongQueue.Active then
        Self.StartSong()
      else
        case Self.InteractionName of
          'ButtonStart':
            Self.StartSong();
          'SelectScores':
            Self.ChangeScores(Self.Scores = 0);
          'ButtonPlayers':
            Self.SelectPlayers();
          'ButtonSkip':
          begin
            USongQueue.SongQueue.RemoveFirst();
            if Assigned(USongQueue.SongQueue.GetSong()) then
              Self.ShowSong()
            else
              Self.FadeTo(@UGraphic.ScreenSong);
          end;
          'ButtonCancel':
            UGraphic.ScreenPopupCheck.ShowPopup('MSG_QUIT_USWP', @ConfirmExit, nil);
        end;
    SDLK_LEFT, SDLK_RIGHT:
      if not USongQueue.SongQueue.Active then
        Self.ChangeScores(PressedKey = SDLK_RIGHT);
    SDLK_DOWN:
      if not USongQueue.SongQueue.Active then
        Self.InteractNext();
    SDLK_UP:
      if not USongQueue.SongQueue.Active then
        Self.InteractPrev();
  end;
end;

procedure TScreenSongQueue.OnShow;
var
  Prefix: UTF8String;
begin
  inherited;

  if not Assigned(USongQueue.SongQueue.GetSong()) then //it happens when the last song has an error and returns here
  begin
    USongQueue.SongQueue.Active := false;
    Self.FadeTo(@UGraphic.ScreenSong);
    UGraphic.ScreenSong.OnShow();
    Exit;
  end;

  Self.TextByName('TextPlaylist').Text := Format(ULanguage.Language.Translate('SONG_QUEUE_FOLLOWING'), [USongQueue.SongQueue.Name]);
  Self.TextByName('TextPlaylist').CutWidth(PLAYLIST_WIDTH);
  Self.ShowPlayers();
  Self.ShowSong();
  Self.Scores := Ord(USongQueue.SongQueue.ShowScores);
  Prefix := ULanguage.Language.Translate('SONG_SCORE_WHEREAMI')+': ';
  Self.BindSelect(
    'SelectScores',
    Self.Scores,
    [Prefix+ULanguage.Language.Translate('SONG_MENU_NO'), Prefix+ULanguage.Language.Translate('SONG_MENU_YES')]
  );
  Self.SetCountdown(USongQueue.SongQueue.Active);
end;

procedure TScreenSongQueue.OnHide;
begin
  inherited;
  UTexture.Texture.UnLoadTexture(Self.StaticByName('StaticCover').Texture);
end;

function TScreenSongQueue.Draw: boolean;
begin
  if USongQueue.SongQueue.Active then
  begin
    Self.TextByName('TextCountdown').Text := IntToStr(Ceil(Self.Time));
    Self.StaticByName('StaticCountdown').Texture.W := Self.BarWidth * (1 - Self.Time / COUNTDOWN_TIME);
  end;
  Result := inherited Draw();

  if
    USongQueue.SongQueue.Active
    and Self.ShowFinish
    and (UGraphic.ScreenAct = UGraphic.Screens) //a change of screen before draw the last one would be incomplete
    and (not Assigned(UDisplay.Display.NextScreen))
    and (not Self.IsPopupVisible())
  then
  begin
    Self.Time := Max(0, Self.Time - UTime.TimeSkip);
    if Self.Time = 0 then
      Self.StartSong();
  end;
end;

function TScreenSongQueue.IsPopupVisible(): boolean;
begin
  Result := UGraphic.ScreenPopupError.Visible or UGraphic.ScreenPopupInfo.Visible or UGraphic.ScreenPopupCheck.Visible;
end;

{ Show the countdown or the buttons, both use the same place }
procedure TScreenSongQueue.SetCountdown(const Enable: boolean);
var
  I: integer;
begin
  Self.Time := COUNTDOWN_TIME;
  Self.TextByName('TextCountdown').Visible := Enable;
  Self.StaticByName('StaticCountdown').Visible := Enable;
  for I := 0 to High(Self.Button) do
    Self.Button[I].Visible := not Enable;

  Self.SelectByName('SelectScores').Visible := not Enable;
  Self.InteractionName := 'ButtonStart';
end;

{ Change if the scores are shown after each song, only when its select is the current interaction }
procedure TScreenSongQueue.ChangeScores(const Increase: boolean);
begin
  if Self.ChangeSelect(Increase) then
    USongQueue.SongQueue.ShowScores := Self.Scores = 1;
end;

procedure TScreenSongQueue.ShowSong();
var
  Song: USong.TSong;
begin
  Song := USongQueue.SongQueue.GetSong();
  Self.TextByName('TextSong').Text := Song.Artist+' - '+Song.Title;
  Self.TextByName('TextSong').CutWidth(SONG_WIDTH);
  Self.ShowCover();
  Self.ShowFollowingSongs();
end;

{ Show the songs that go after this one. If there are too many, the last line is the number of the rest }
procedure TScreenSongQueue.ShowFollowingSongs();
var
  I: integer;
  Line: string;
  Songs: USongQueue.TSongArray;
begin
  Songs := USongQueue.SongQueue.GetFollowingSongs();
  for I := 0 to FOLLOWING_SONGS - 1 do
  begin
    Line := 'TextFollowing'+IntToStr(I + 1);
    Self.TextByName(Line).Visible := I < Length(Songs);
    if Self.TextByName(Line).Visible then
    begin
      if (I = FOLLOWING_SONGS - 1) and (Length(Songs) > FOLLOWING_SONGS) then
        Self.TextByName(Line).Text := '+'+IntToStr(Length(Songs) - I)
      else
        Self.TextByName(Line).Text := Songs[I].Artist+' - '+Songs[I].Title;

      Self.TextByName(Line).CutWidth(SONG_WIDTH);
    end;
  end;
end;

procedure TScreenSongQueue.ShowCover();
var
  Cover: UMenuStatic.TStatic;
  Previous: UTexture.TTexture;
  Song: USong.TSong;
begin
  Song := USongQueue.SongQueue.GetSong();
  Cover := Self.StaticByName('StaticCover');
  Previous := Cover.Texture; //to keep its position
  UTexture.Texture.UnLoadTexture(Cover.Texture);
  Cover.Texture := UTexture.Texture.LoadTexture(Song.Path.Append(Song.Cover));
  if Cover.Texture.TexNum = 0 then
    Cover.Texture := UTexture.Texture.LoadTexture('SongCover');

  Cover.Texture.X := Previous.X;
  Cover.Texture.Y := Previous.Y;
  Cover.Texture.Z := Previous.Z;
  Cover.Texture.W := Previous.W;
  Cover.Texture.H := Previous.H;
end;

{ Show the current players, the theme has the positions for all of them }
procedure TScreenSongQueue.ShowPlayers();
var
  I: integer;
  Number: string;
  Avatar, Frame: UMenuStatic.TStatic;
  Previous: UTexture.TTexture;
  Color: UCommon.TRGB;
begin
  for I := 0 to UIni.IMaxPlayerCount - 1 do
  begin
    Number := IntToStr(I + 1);
    Avatar := Self.StaticByName('StaticAvatar'+Number);
    Previous := Avatar.Texture; //to keep its position
    UTexture.Texture.UnLoadTexture(Avatar.Texture);
    Avatar.Texture := UAvatars.GetAvatarsList().GetPlayers()[I + 1];
    Avatar.Texture.X := Previous.X;
    Avatar.Texture.Y := Previous.Y;
    Avatar.Texture.Z := Previous.Z;
    Avatar.Texture.W := Previous.W;
    Avatar.Texture.H := Previous.H;
    Avatar.Visible := I < UNote.PlayersPlay;

    Frame := Self.StaticByName('StaticPlayer'+Number);
    Color := UThemes.GetPlayerColor(UIni.Ini.PlayerColor[I]);
    Frame.Texture.ColR := Color.R;
    Frame.Texture.ColG := Color.G;
    Frame.Texture.ColB := Color.B;
    Frame.Visible := Avatar.Visible;

    Self.TextByName('TextPlayer'+Number).Text := UIni.Ini.Name[I];
    Self.TextByName('TextPlayer'+Number).CutWidth(PLAYER_WIDTH);
    Self.TextByName('TextPlayer'+Number).Visible := Avatar.Visible;
  end;
end;

{ Remove the song from the queue and sing it }
procedure TScreenSongQueue.StartSong();
var
  Song: USong.TSong;
begin
  Song := USongQueue.SongQueue.GetSong();
  USongQueue.SongQueue.Active := true;
  USongQueue.SongQueue.RemoveFirst();
  UGraphic.ScreenSong.StartQueuedSong(Song);
end;

{ Change the players of this song and the next ones }
procedure TScreenSongQueue.SelectPlayers();
begin
  if not Assigned(UGraphic.ScreenPlayerSelector) then //load the screens only the first time
    UGraphic.ScreenPlayerSelector := UScreenPlayerSelector.TScreenPlayerSelector.Create();

  UGraphic.ScreenPlayerSelector.ReturnScreen := @UGraphic.ScreenSongQueue;
  Self.FadeTo(@UGraphic.ScreenPlayerSelector);
end;

end.
