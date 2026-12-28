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


unit UScreenJukebox;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  SysUtils,
  sdl2,
  TextGL,
  dglOpenGL,
  UCommon,
  UDataBase,
  UFiles,
  UGraphicClasses,
  UIni,
  ULog,
  ULyrics,
  UMenu,
  UMusic,
  UPlaylist,
  USingScores,
  USongs,
  UTexture,
  UThemes,
  UPath,
  UTime,
  UHookableEvent,
  UVideo,
  UWebcam;

type
  TSongJukebox = class
  public
    Id: integer;

    // sorting methods
    Genre:      UTF8String;
    Edition:    UTF8String;
    Language:   UTF8String;
    Year:       Integer;

    Title:      UTF8String;
    Artist:     UTF8String;

  end;

  THandler = record
    changed:  boolean;
    change_time:  real;
  end;

  TLyricsSyncSource = class(TSyncSource)
    function GetClock(): real; override;
  end;

  TMusicSyncSource = class(TSyncSource)
    function GetClock(): real; override;
  end;

  TTimebarMode = (
    tbmCurrent,   // current song position
    tbmRemaining, // remaining time
    tbmTotal      // total time
  );

  TJukeboxFilter = (jfAll, jfPlaylist, jfEdition, jfGenre, jfLanguage, jfFolder, jfYear, jfDecade); //same order as options in SelectFilterType
  TJukeboxFocus = (jfoSongs, jfoFilterType, jfoFilterValue, jfoFind, jfoOrder); //parts of the song list reachable with up and down keys

type
  TScreenJukebox = class(TMenu)
  private
    // move song
    MoveX, MoveY: real;
    MoveInicial, MoveFinal: integer;
    MoveSong: boolean;

    // items
    JukeboxStaticTimeProgress:       integer;
    JukeboxStaticTimeBackground:     integer;
    JukeboxStaticSongBackground:     integer;
    JukeboxStaticSongListBackground: integer;
    SongDescription:  array[0..9] of integer;
    SongDescriptionClone: integer;

    JukeboxStaticActualSongStatic: array of integer;
    JukeboxStaticActualSongCover:           integer;
    JukeboxTextActualSongArtist:            integer;
    JukeboxTextActualSongTitle:             integer;
    JukeboxTextActualSongDescription:       integer;

    JukeboxSongListUp:   integer;
    JukeboxSongListDown: integer;

    // Jukebox SongMenu items
    JukeboxSongMenuPlayPause:            integer;
    JukeboxSongMenuPlaylist:             integer;
    JukeboxSongMenuOptions:              integer;
    JukeboxSongMenuNext:                 integer;
    JukeboxSongMenuPrevious:             integer;
    JukeboxStaticSongMenuTimeProgress:   integer;
    JukeboxStaticSongMenuTimeBackground: integer;
    JukeboxTextSongMenuTimeText:         integer;
    JukeboxStaticSongMenuBackground:     integer;
    JukeboxSongMenuVolumeUp: integer;
    JukeboxSongMenuVolumeDown: integer;
//    JukeboxSongMenuSpeaker: integer;

    SelectColR: real;
    SelectColG: real;
    SelectColB: real;

    JukeboxTextTimeText: integer;
    //JukeboxTextSongText: integer;

    //tmp_mouse: integer;

    JukeboxFindSong:       integer;
    JukeboxRepeatSongList: integer;
    JukeboxRandomSongList: integer;
    JukeboxListText:       integer;
    SelectFilterType:      integer;
    SelectFilterValue:     integer;
    SelectOrder:           integer;
    JukeboxCountText:      integer;
    JukeboxLyric:          integer;
    JukeboxOptions:        integer;
    JukeboxSongListClose:  integer;
    JukeboxSongListFixPin: integer;
    JukeboxPlayPause:      integer;

    AllSongs:         array of integer; //all songs available without filters
    Focus:            TJukeboxFocus; //part of the song list controlled by keyboard
    FilterType:       integer; //selected option in SelectFilterType, a TJukeboxFilter value
    FilterValue:      integer; //selected option in SelectFilterValue
    FilterCategories: array of UTF8String; //category of each option in SelectFilterValue
    FilterPlaylists:  array of integer; //playlist index of each option in SelectFilterValue

    Filter:         UTF8String;

    FindSongList:   boolean;
    RepeatSongList: boolean;
    RandomMode:     boolean;
    OrderMode:      boolean;
    OrderType:      integer;
    OrderOption:    integer; //selected option in SelectOrder, always OrderType - 1
    JukeboxVolume:  integer;

    fShowVisualization: boolean;
    fShowWebcam:        boolean;
    fShowBackground:    boolean;

    fCurrentVideo: IVideo;
    fVideoClip:    IVideo;
    fLyricsSync:   TLyricsSyncSource;
    fMusicSync:    TMusicSyncSource;
    fTimebarMode:  TTimebarMode;

    function GetFilterCategory(ID: integer): UTF8String;
    procedure LoadFilterValues();
    procedure LoadFilteredSongs();
    procedure ApplyFilter();
    procedure ChangeFilterType(Step: integer);
    procedure ChangeFilterValue(Step: integer);
    procedure ChangeOrder(Step: integer);
    procedure ScrollSongs(Step: integer);
    procedure UseWheel(Step: integer; X, Y: integer);
    procedure ChangeFocusedOption(Step: integer);
    procedure SetFocus(NewFocus: TJukeboxFocus);
    function MoveFocus(Step: integer): boolean;
    procedure SetLabelColor(ButtonIndex: integer; Focused: boolean);
    function GetClickStep(SelectSlide: integer; X: integer): integer;

  protected
    eSongLoaded:       THookableEvent; //< event is called after lyrics of a song are loaded on OnShow
    Paused:            boolean; //pause Mod
    NumEmptySentences: integer;

  public
    ShowLyrics:  boolean;
    LyricsStart: boolean;

    CurrentSongList:     integer;
    LastTick:            cardinal;
    LastSongMenuTick:    cardinal;
    LastSongOptionsTick: cardinal;
    DoubleClickTime:     cardinal;
    CloseClickTime:      cardinal;
    SongListVisible:     boolean;
    SongListVisibleFix:  boolean;
    SongMenuVisible:     boolean;
    LastTickChangeSong:  cardinal;
    MouseDownList:       cardinal;
    MoveDown:            boolean;
    MouseUpList:         cardinal;
    MoveUp:              boolean;

    JukeboxSongsList:     array of integer;
    JukeboxVisibleSongs:  array of integer;

    ActualInteraction:   integer;
    ListMin:             integer;
    CurrentSongID:       integer;

    //VideoAspect
    VideoAspectText:     integer;
    VideoAspectStatic:   integer;
    AspectHandler:       THandler;
    AspectCorrection:    TAspectCorrection;

    Tex_Background: TTexture;
    FadeOut: boolean;
    Lyrics:  TLyricEngine;
    LyricsAlpha : real;
    StaticCover: integer;
    LyricHelper: TRGB;

    constructor Create; override;
    procedure OnShow; override;
    procedure OnShowFinish; override;
    procedure OnHide; override;

    function ParseInput(PressedKey: cardinal; CharCode: UCS4Char;
      PressedDown: boolean): boolean; override;
    function ParseMouse(MouseButton: Integer; BtnDown: Boolean; X, Y: integer): boolean; override;

    function Draw: boolean; override;
    procedure DrawBlackBars();

    procedure PlayMusic(ID: integer; ShowList: boolean);
    procedure Play;
    procedure Finish;
    procedure Pause; // toggle pause

    procedure OnSentenceChange(SentenceIndex: cardinal);  // for golden notes

    procedure DeleteSong(Id: integer);
    procedure FilterSongList(FilterSong: UTF8String);
    procedure SongListSort(Order: integer);
    procedure Sort(Order: integer);
    procedure Reset;

    function LoadSongs(): boolean;
    function FinishedMusic: boolean;

    procedure RefreshCover;
    procedure DrawPlaylist;
    procedure DrawMoveLine;
    procedure DrawSongInfo;
    procedure DrawSongMenu;
    procedure DrawLine(X, Y, W, H: real);

    procedure ChangeTime(Time: real);
    procedure ChangeSongPosition(Start, Final: integer);
    procedure ChangeOrderList();
    procedure RandomList();

    procedure PageDown(N: integer);
    procedure PageUp(N: integer);
  end;

implementation

uses
  Classes,
  DateUtils,
  Math,
  UDraw,
  UGraphic,
  ULanguage,
  UNote,
  URecord,
  USkins,
  USong,
  UDisplay,
  UParty,
  UScreenJukeboxOptions,
  UMenuInteract,
  UUnicodeUtils, UBeatTimer, UMenuButton;

const
  MAX_TIME_PLAYLIST = 4000; // msec

  MAX_TIME_SONGDESC = 2000; // msec
  MAX_TIME_FADESONGDESC = 2000; // msec

  MAX_TIME_MOUSE_CHANGELIST = 300; // msec

  MAX_TIME_MOUSE_CLOSE = 500; // msec

  MAX_TIME_SONGMENU = 3000; // msec

  MAX_TIME_SONGOPTIONS = 3000; // msec

  MAX_ORDER_TYPE = 8; // 1:Artist, 2:Title, 3:Edition, 4:Genre, 5:Language, 6:Year, 7:Recents, 8:DownloadDate

procedure TScreenJukebox.DrawLine(X, Y, W, H: real);
begin
  glEnable(GL_BLEND);
  glColor4f(0.3, 0.3, 0.3, 0.4);
  glbegin(gl_quads);
   glVertex2f(X, Y);
   glVertex2f(X, Y + H);
   glVertex2f(X + W, Y + H);
   glVertex2f(X + W, Y);
  glEnd;
end;

procedure TScreenJukebox.DrawMoveLine();
begin
  glColor4f(SelectColR, SelectColG, SelectColB, 1);
  glbegin(gl_quads);
    glVertex2f(MoveX, MoveY);
    glVertex2f(MoveX, MoveY + 2);
    glVertex2f(MoveX + Button[SongDescription[0]].Texture.W, MoveY + 2);
    glVertex2f(MoveX + Button[SongDescription[0]].Texture.W, MoveY);
  glEnd;
end;

procedure TScreenJukebox.DrawBlackBars();
var
  X, X1, Y, Y1, Z, H, W: double;
begin
  fCurrentVideo.GetScreenPosition(X, Y, Z);

  // Upper
  X1 := 0;
  Y1 := 0;
  H := Y + 1;
  W := 800;

  glColor4f(0, 0, 0, 1);
  glbegin(gl_quads);
    glVertex2f(X1, Y1);
    glVertex2f(X1, Y1 + H);
    glVertex2f(X1 + W, Y1 + H);
    glVertex2f(X1 + W, Y1);
  glEnd;

  // Bottom
  X1 := 0;
  Y1 := 600;
  H := Y + 1;
  W := 800;

  glColor4f(0, 0, 0, 1);
  glbegin(gl_quads);
    glVertex2f(X1, Y1);
    glVertex2f(X1, Y1 - H);
    glVertex2f(X1 + W, Y1 - H);
    glVertex2f(X1 + W, Y1);
  glEnd;

  // Left
  X1 := 0;
  Y1 := 0;
  H := 600;
  W := X + 1;

  glColor4f(0, 0, 0, 1);
  glbegin(gl_quads);
    glVertex2f(X1, Y1);
    glVertex2f(X1, Y1 + H);
    glVertex2f(X1 + W, Y1 + H);
    glVertex2f(X1 + W, Y1);
  glEnd;

  // Right
  X1 := 800;
  Y1 := 0;
  H := 600;
  W := X + 1;

  glColor4f(0, 0, 0, 1);
  glbegin(gl_quads);
    glVertex2f(X1, Y1);
    glVertex2f(X1, Y1 + H);
    glVertex2f(X1 - W, Y1 + H);
    glVertex2f(X1 - W, Y1);
  glEnd;

end;

procedure TScreenJukebox.SongListSort(Order: integer);
begin
  Self.SelectsS[Self.SelectOrder].SelectedOption := Order - 1;
  case Order of
    1 : begin
          Sort(2);
          Sort(1);
        end;
    2 : begin
          Sort(1);
          Sort(2);
        end;
    3 : begin
          Sort(2);
          Sort(1);
          Sort(3);
        end;
    4 : begin
          Sort(2);
          Sort(1);
          Sort(4);
        end;
    5 : begin
          Sort(2);
          Sort(1);
          Sort(5);
        end;
    6 : begin
          Sort(2);
          Sort(1);
          Sort(6);
        end;
    7 : begin
          Sort(2);
          Sort(1);
          Sort(7);
        end;
    8 : begin
          Sort(2);
          Sort(1);
          Sort(8);
        end;
  end;

end;

procedure TScreenJukebox.Sort(Order: integer);
var
  I, J, X, Comp: integer;
  NotEnd: boolean;
begin

  for I:= 0 to High(JukeboxVisibleSongs) do
  begin
    J := I;
    X := JukeboxVisibleSongs[I];
    NotEnd := true;
    while (J > 0) and (NotEnd) do
    begin

      case Order of
        1 : Comp := UTF8CompareText(CatSongs.Song[X].Artist, CatSongs.Song[JukeboxVisibleSongs[J - 1]].Artist);
        2 : Comp := UTF8CompareText(CatSongs.Song[X].Title, CatSongs.Song[JukeboxVisibleSongs[J - 1]].Title);
        3 : Comp := UTF8CompareText(CatSongs.Song[X].Edition, CatSongs.Song[JukeboxVisibleSongs[J - 1]].Edition);
        4 : Comp := UTF8CompareText(CatSongs.Song[X].Genre, CatSongs.Song[JukeboxVisibleSongs[J - 1]].Genre);
        5 : Comp := UTF8CompareText(CatSongs.Song[X].Language, CatSongs.Song[JukeboxVisibleSongs[J - 1]].Language);
        6 : Comp := UTF8CompareText(IntToStr(CatSongs.Song[X].Year), IntToStr(CatSongs.Song[JukeboxVisibleSongs[J - 1]].Year));
        7 : Comp := UTF8CompareText(IntToStr(CatSongs.Song[JukeboxVisibleSongs[J - 1]].Year), IntToStr(CatSongs.Song[X].Year));
        8 : Comp := CompareDateTime(CatSongs.Song[JukeboxVisibleSongs[J - 1]].FileDate, CatSongs.Song[X].FileDate);
        else Comp := 0;
      end;

      if (Comp < 0) then
      begin
        JukeboxVisibleSongs[J] := JukeboxVisibleSongs[J - 1];
        J := J - 1;
      end
      else
        NotEnd := false;
    end;

    JukeboxVisibleSongs[J] := X;
  end;
end;

procedure TScreenJukebox.FilterSongList(FilterSong: UTF8String);
var
  I: integer;
  SongD: UTF8String;
begin

  if (FilterSong <> '') then
  begin
    FilterSong := UCommon.RemoveSpecialChars(FilterSong);

    SetLength(JukeboxVisibleSongs, 0);
    for I := 0 to High(JukeboxSongsList) do
    begin
      SongD := CatSongs.Song[JukeboxSongsList[I]].ArtistNoAccent + ' - ' + CatSongs.Song[JukeboxSongsList[I]].TitleNoAccent;

      if (UTF8ContainsStr(SongD, FilterSong)) then
      begin
        SetLength(JukeboxVisibleSongs, Length(JukeboxVisibleSongs) + 1);
        JukeboxVisibleSongs[High(JukeboxVisibleSongs)] := JukeboxSongsList[I];
      end;
    end;
  end
  else
  begin
    SetLength(JukeboxVisibleSongs, 0);

    for I := 0 to High(JukeboxSongsList) do
    begin
      SetLength(JukeboxVisibleSongs, Length(JukeboxVisibleSongs) + 1);
      JukeboxVisibleSongs[High(JukeboxVisibleSongs)] := JukeboxSongsList[I];
    end;
  end;

  ActualInteraction := 0;
  Interaction := 0;
  ListMin := 0;

  Button[SongDescription[0]].SetSelect(false);
end;


procedure TScreenJukebox.DeleteSong(Id: integer);
var
  ALength: Cardinal;
  TailElements: Cardinal;
  IndexVisibleSongs, IndexSongList, I: integer;
begin
  IndexSongList := 0;
  IndexVisibleSongs := Id;

  for I := 0 to High(JukeboxSongsList) do
  begin
    if (JukeboxVisibleSongs[IndexVisibleSongs] = JukeboxSongsList[I]) then
    begin
      IndexSongList := I;
      break;
    end;
  end;

  // visible songs
  ALength := Length(JukeboxVisibleSongs);
  Assert(ALength > 0);
  Assert(IndexVisibleSongs < ALength);
  Finalize(JukeboxVisibleSongs[IndexVisibleSongs]);
  TailElements := ALength - IndexVisibleSongs;
  if TailElements > 0 then
    Move(JukeboxVisibleSongs[IndexVisibleSongs + 1], JukeboxVisibleSongs[IndexVisibleSongs], SizeOf(integer) * TailElements);
  Initialize(JukeboxVisibleSongs[ALength - 1]);
  SetLength(JukeboxVisibleSongs, ALength - 1);

  // all playlist
  ALength := Length(JukeboxSongsList);
  Assert(ALength > 0);
  Assert(IndexSongList < ALength);
  Finalize(JukeboxSongsList[IndexSongList]);
  TailElements := ALength - IndexSongList;
  if TailElements > 0 then
    Move(JukeboxSongsList[IndexSongList + 1], JukeboxSongsList[IndexSongList], SizeOf(integer) * TailElements);
  Initialize(JukeboxSongsList[ALength - 1]);
  SetLength(JukeboxSongsList, ALength - 1);

end;

procedure TScreenJukebox.Reset;
begin
  CurrentSongList := 0;

  Interaction       := 0;
  ActualInteraction := 0;
  ListMin           := 0;
  RepeatSongList    := (Ini.JukeboxRepeatSongList = 1); //false;
  RandomMode        := (Ini.JukeboxRandomMode = 1); //false;
  OrderMode         := true;
  FindSongList      := false;
  Filter            := '';
  ShowLyrics        := (Ini.JukeboxShowLyrics = 1); //true;


  case (Ini.JukeboxOrderMode) of
    5: begin
         OrderType := 1;
       end;
    4: begin
         OrderType := 2;
       end;
    0: begin
         OrderType := 3;
       end;
    1: begin
         OrderType := 4;
       end;
    2: begin
         OrderType := 5;
       end;
    6: begin
         OrderType := 6;
       end;
    7: begin
         OrderType := 7;
       end;
    8: begin
         OrderType := 8;
       end;
    else
    begin
      OrderType := 1;
      OrderMode := false;
    end;
  end;

  Self.SelectsS[Self.SelectOrder].SelectedOption := OrderType - 1;

  if (RandomMode) then
    RandomList();

  if (OrderMode) then
    SongListSort(OrderType);

  Button[JukeboxFindSong].Text[0].Text := '';

  Button[JukeboxLyric].SetSelect(ShowLyrics);
  Button[JukeboxRandomSongList].SetSelect(RandomMode);
  Button[JukeboxRepeatSongList].SetSelect(RepeatSongList);
  Button[JukeboxFindSong].SetSelect(false);
  Button[JukeboxPlayPause].SetSelect(false);
  Button[JukeboxFindSong].Text[0].Selected := false;
end;

procedure OnDeleteSong(Value: boolean; Data: Pointer);
begin
  Display.CheckOK := Value;

  if (Value) then
  begin
    Display.CheckOK := false;

    ScreenJukebox.DeleteSong(ScreenJukebox.ActualInteraction);
  end;
end;

procedure OnEscapeJukebox(Value: boolean; Data: Pointer);
begin
  Display.CheckOK := Value;
  if (Value) then
  begin
    Display.CheckOK := false;

    ScreenJukebox.RepeatSongList := false;

    ScreenJukebox.CurrentSongList := High(ScreenJukebox.JukeboxVisibleSongs);

    ScreenJukebox.Finish;
    ScreenJukebox.FadeOut := true;

    AudioPlayback.PlaySound(SoundLib.Back);

  end;
end;

function TScreenJukebox.ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean;
var
  I, Max: integer;
  Time: real;
begin
  Result := true;

  //Jukebox Screen Extensions (Options)
  if (ScreenJukeboxOptions.Visible) then
  begin
    Result := ScreenJukeboxOptions.ParseMouse(MouseButton, BtnDown, X, Y);
    Exit;
  end;

  LastTick := SDL_GetTicks();

  Max := 9;
  if (High(JukeboxVisibleSongs) < 9) then
    Max := High(JukeboxVisibleSongs);

  // transfer mousecords to the 800x600 raster we use to draw
  X := Round((X / (ScreenW / Screens)) * RenderW);
  if (X > RenderW) then
    X := X - RenderW;
  Y := Round((Y / ScreenH) * RenderH);

  if (SongListVisible) then
  begin

    if (BtnDown) then //and (MouseButton = SDL_BUTTON_LEFT) then
    begin

      // move song
      if (Button[SongDescriptionClone].Visible) then
      begin
        Button[SongDescriptionClone].X := X;
        Button[SongDescriptionClone].Y := Y;
        Button[SongDescriptionClone].Text[0].X := X + Button[SongDescription[0]].Text[0].X - Button[SongDescription[0]].X;
        Button[SongDescriptionClone].Text[0].Y := Y + Button[SongDescription[0]].Text[0].Y - Button[SongDescription[0]].Y;

        //line position
        MoveSong := false;

        for I := 0 to Max do
        begin
          if InRegionX(X, Button[SongDescription[I]].GetMouseOverArea) then
            MoveSong := true;

          if InRegion(X, Y + Button[SongDescription[I]].Texture.H/2, Button[SongDescription[I]].GetMouseOverArea) then
          begin
            MoveX := Button[SongDescription[I]].Texture.X;
            MoveY := Button[SongDescription[I]].Texture.Y;
            MoveFinal := I + ListMin;
          end;
        end;

        if (MoveSong) and (Y >= Button[SongDescription[Max]].Texture.Y + Button[SongDescription[Max]].Texture.H/2) then
        begin
          MoveX := Button[SongDescription[Max]].Texture.X;
          MoveY := Button[SongDescription[Max]].Texture.Y + Button[SongDescription[Max]].Texture.H;
          MoveFinal := Max + ListMin + 1;
        end;

        if (MoveSong) and (Y >= Button[SongDescription[Max]].Texture.Y + Button[SongDescription[Max]].Texture.H) then
        begin
          MoveX := Button[SongDescription[Max]].Texture.X;
          MoveY := Button[SongDescription[Max]].Texture.Y + Button[SongDescription[Max]].Texture.H;
          MoveFinal := Max + ListMin + 1;

          if (MouseDownList = 0) then
            MouseDownList := SDL_GetTicks()
          else
          begin
            MoveDown := true;
          end;
        end
        else
        begin
          MouseDownList := 0;
          MoveDown := false;
        end;

        if (MoveSong) and (Y <= Button[SongDescription[0]].Texture.Y - Button[SongDescription[0]].Texture.H) then
        begin
          if (MouseUpList = 0) then
            MouseUpList := SDL_GetTicks()
          else
          begin
            MoveUp := true;
          end;
        end
        else
        begin
          MouseUpList := 0;
          MoveUp := false;
        end;
      end
      else
      begin
        //song scrolling with mousewheel
        if (MouseButton = SDL_BUTTON_WHEELDOWN) then
          Self.UseWheel(1, X, Y)

        else if (MouseButton = SDL_BUTTON_WHEELUP) then
          Self.UseWheel(-1, X, Y)

        else
        begin
          // up/down songlist
          if InRegion(X, Y, Button[JukeboxSongListUp].GetMouseOverArea) then
          begin
            PageUp(10);
          end;

          if InRegion(X, Y, Button[JukeboxSongListDown].GetMouseOverArea) then
          begin
            PageDown(10);
          end;

          // change time
          if InRegion(X, Y, Text[JukeboxTextTimeText].GetMouseOverArea) then
          begin
            if (fTimebarMode = High(TTimebarMode)) then
              fTimebarMode := Low(TTimebarMode)
            else
              Inc(fTimebarMode);

            Ini.JukeboxTimebarMode := Ord(fTimebarMode);
            Ini.SaveJukeboxTimebarMode();
          end;

          // play or move song
          for I := 0 to Max do
          begin
            if InRegion(X, Y, Button[SongDescription[I]].GetMouseOverArea) then
            begin

              // start move song
              if not InRegion(X, Y, Button[SongDescription[Interaction]].GetMouseOverArea) then
              begin
                Button[SongDescriptionClone].X := X;
                Button[SongDescriptionClone].Y := Y;
                Button[SongDescriptionClone].Text[0].X := X + Button[SongDescription[I]].Text[0].X - Button[SongDescription[I]].X;
                Button[SongDescriptionClone].Text[0].Y := Y + Button[SongDescription[I]].Text[0].Y - Button[SongDescription[I]].Y;
                Button[SongDescriptionClone].Text[0].Text := CatSongs.Song[JukeboxVisibleSongs[Interaction + ListMin]].Artist + ' - ' + CatSongs.Song[JukeboxVisibleSongs[Interaction + ListMin]].Title;

                MoveX := Button[SongDescription[I]].Texture.X;
                MoveY := Button[SongDescription[I]].Texture.Y;
                MoveInicial := ListMin + Interaction;

                Button[SongDescriptionClone].Visible := true;
                Button[SongDescription[Interaction]].SetSelect(false);
              end
              else
              begin

                if (MouseButton = SDL_BUTTON_LEFT) then
                begin
                  if (SDL_GetTicks() - DoubleClickTime <= 500) then
                    Result := ParseInput(SDLK_RETURN, 0, true);

                  DoubleClickTime := SDL_GetTicks();
                end;

              end;
            end;
          end;

          // close songlist
          if InRegion(X, Y, Button[JukeboxSongListClose].GetMouseOverArea)then
          begin
            Result := ParseInput(SDLK_ESCAPE, 0, true);
            CloseClickTime := SDL_GetTicks();
            Button[JukeboxSongListClose].SetSelect(false);
          end;

          // fix songlist
          if InRegion(X, Y, Button[JukeboxSongListFixPin].GetMouseOverArea)then
          begin
            SongListVisibleFix := not SongListVisibleFix;

            if (SongListVisibleFix) then
              Ini.JukeboxSongMenu := 1
            else
              Ini.JukeboxSongMenu := 0;

            Ini.SaveJukeboxSongMenu;

            Button[JukeboxSongListFixPin].SetSelect(SongListVisibleFix);
          end;

          // Change time
          if InRegion(X, Y, Statics[JukeboxStaticTimeProgress].GetMouseOverArea) then
          begin
            Time := ((X - Statics[JukeboxStaticTimeProgress].Texture.X) * LyricsState.TotalTime)/(Statics[JukeboxStaticTimeProgress].Texture.W);

            ChangeTime(Time);
          end;

          // Repeat song list
          if InRegion(X, Y, Button[JukeboxRepeatSongList].GetMouseOverArea) then
          begin
            RepeatSongList := not RepeatSongList;
            Button[JukeboxRepeatSongList].SetSelect(RepeatSongList);
            if (RepeatSongList) then
              Ini.JukeboxRepeatSongList := 1
            else
              Ini.JukeboxRepeatSongList := 0;

            Ini.SaveJukeboxRepeatSongList();
          end;

          // Random function
          if InRegion(X, Y, Button[JukeboxRandomSongList].GetMouseOverArea) then
          begin
            RandomList();
          end;

          // Show lyrics
          if InRegion(X, Y, Button[JukeboxLyric].GetMouseOverArea) then
          begin
            ShowLyrics := not ShowLyrics;
            Button[JukeboxLyric].SetSelect(ShowLyrics);
            if (ShowLyrics) then
              Ini.JukeboxShowLyrics := 1
            else
              Ini.JukeboxShowLyrics := 0;

            Ini.SaveJukeboxShowLyrics();
          end;

          // Pause
          if InRegion(X, Y, Button[JukeboxPlayPause].GetMouseOverArea) then
          begin
            Pause;
            Button[JukeboxPlayPause].SetSelect(Paused);
          end;

          // Find area
          if InRegion(X, Y, Button[JukeboxFindSong].GetMouseOverArea) then
          begin
            FindSongList := not FindSongList;

            if (Filter = '') then
            begin
              if (FindSongList) then
                Button[JukeboxFindSong].Text[0].Text := ''
            end;

            Button[JukeboxFindSong].SetSelect(FindSongList);

            if not (FindSongList) and (Length(JukeboxSongsList) <> Length(JukeboxVisibleSongs)) then
            begin
              FilterSongList('');
            end
            else
            begin
              if (Filter <> '') then
                FilterSongList(Filter);
            end;

            if (FindSongList) then
              Button[JukeboxFindSong].Text[0].Selected := true
            else
              Button[JukeboxFindSong].Text[0].Selected := false;

          end;

          if InRegion(X, Y, Button[JukeboxOptions].GetMouseOverArea) then
          begin
            SongMenuVisible := false;
            SongListVisible := false;

            Button[JukeboxOptions].SetSelect(false);
            ScreenJukeboxOptions.Visible := true;

            LastSongOptionsTick := SDL_GetTicks();
          end;

          // change song filter or order
          if InRegion(X, Y, Self.SelectsS[Self.SelectFilterType].GetMouseOverArea) then
            Self.ChangeFilterType(Self.GetClickStep(Self.SelectFilterType, X))
          else if InRegion(X, Y, Self.SelectsS[Self.SelectFilterValue].GetMouseOverArea) then
            Self.ChangeFilterValue(Self.GetClickStep(Self.SelectFilterValue, X))
          else if InRegion(X, Y, Self.SelectsS[Self.SelectOrder].GetMouseOverArea) then
            Self.ChangeOrder(Self.GetClickStep(Self.SelectOrder, X));

        end;
      end;
    end
    else
    begin

      // change music position
      if (MoveSong) and (ListMin = 0) and (Y <= Button[SongDescription[0]].Texture.Y - Button[SongDescription[0]].Texture.H) then
      begin
        Interaction := 0;
        ActualInteraction := 0;
        Button[SongDescription[0]].SetSelect(true);

        MoveFinal := 0;
      end;

      if (Button[SongDescriptionClone].Visible) and (MoveSong) then
      begin
        if (MoveInicial > MoveFinal) then
          MoveInicial := MoveInicial + 1;

        ChangeSongPosition(MoveInicial, MoveFinal);

        DoubleClickTime := 0;
      end;

      Button[SongDescriptionClone].Visible := false;

      for I := 0 to Max do
      begin
        if InRegion(X, Y, Button[SongDescription[I]].GetMouseOverArea) then
        begin
          Interaction := I;
          ActualInteraction := ListMin + I;
          SetFocus(jfoSongs);
        end
        else
        begin
          Button[SongDescription[I]].SetSelect(false);
        end;
      end;

      // hover
      if (High(JukeboxVisibleSongs) > 9) then
      begin
        if InRegion(X, Y, Button[JukeboxSongListUp].GetMouseOverArea) then
            Button[JukeboxSongListUp].SetSelect(true)
        else
            Button[JukeboxSongListUp].SetSelect(false);

        if InRegion(X, Y, Button[JukeboxSongListDown].GetMouseOverArea) then
            Button[JukeboxSongListDown].SetSelect(true)
        else
            Button[JukeboxSongListDown].SetSelect(false);
      end;

      if InRegion(X, Y, Button[JukeboxSongListClose].GetMouseOverArea) then
        Button[JukeboxSongListClose].SetSelect(true)
      else
        Button[JukeboxSongListClose].SetSelect(false);

      //hover fix pin
      if (not SongListVisibleFix) then
      begin
        if InRegion(X, Y, Button[JukeboxSongListFixPin].GetMouseOverArea) then
          Button[JukeboxSongListFixPin].SetSelect(true)
        else
          Button[JukeboxSongListFixPin].SetSelect(false);
      end;

      if InRegion(X, Y, Button[JukeboxRandomSongList].GetMouseOverArea) then
        Button[JukeboxRandomSongList].SetSelect(true)
      else
        Button[JukeboxRandomSongList].SetSelect(RandomMode);

      if InRegion(X, Y, Button[JukeboxRepeatSongList].GetMouseOverArea) then
        Button[JukeboxRepeatSongList].SetSelect(true)
      else
        Button[JukeboxRepeatSongList].SetSelect(RepeatSongList);

      if InRegion(X, Y, Button[JukeboxPlayPause].GetMouseOverArea) then
        Button[JukeboxPlayPause].SetSelect(true)
      else
        Button[JukeboxPlayPause].SetSelect(Paused);

      if InRegion(X, Y, Button[JukeboxLyric].GetMouseOverArea) then
        Button[JukeboxLyric].SetSelect(true)
      else
        Button[JukeboxLyric].SetSelect(ShowLyrics);

      if InRegion(X, Y, Button[JukeboxOptions].GetMouseOverArea) then
        Button[JukeboxOptions].SetSelect(true)
      else
        Button[JukeboxOptions].SetSelect(false);

      if InRegion(X, Y, Button[JukeboxFindSong].GetMouseOverArea) then
        Button[JukeboxFindSong].SetSelect(true)
      else
        Button[JukeboxFindSong].SetSelect(FindSongList);

      if InRegion(X, Y, Self.SelectsS[Self.SelectFilterType].GetMouseOverArea) then
        Self.SetFocus(jfoFilterType)
      else if Self.SelectsS[Self.SelectFilterValue].Visible and InRegion(X, Y, Self.SelectsS[Self.SelectFilterValue].GetMouseOverArea) then
        Self.SetFocus(jfoFilterValue)
      else if InRegion(X, Y, Self.SelectsS[Self.SelectOrder].GetMouseOverArea) then
        Self.SetFocus(jfoOrder);

    end;
  end;

  if (SongMenuVisible) then
  begin
    //songmenu visible
    if (BtnDown) and (MouseButton = SDL_BUTTON_LEFT) then
    begin
      if InRegion(X, Y, Button[JukeboxSongMenuPlayPause].GetMouseOverArea) then
        Result := ParseInput(0, UTF8ToUCS4String('P')[0], true);

      if InRegion(X, Y, Button[JukeboxSongMenuPrevious].GetMouseOverArea) then
        Result := ParseInput(SDLK_LEFT, 0, true);

      if InRegion(X, Y, Button[JukeboxSongMenuNext].GetMouseOverArea) then
        Result := ParseInput(SDLK_RIGHT, 0, true);

      if InRegion(X, Y, Button[JukeboxSongMenuPlaylist].GetMouseOverArea) then
      begin
        SongMenuVisible := false;
        SongListVisible := true;

        LastTick := SDL_GetTicks();
      end;

      if InRegion(X, Y, Statics[JukeboxStaticSongMenuTimeProgress].GetMouseOverArea) then
      begin
        Time := ((X - Statics[JukeboxStaticSongMenuTimeProgress].Texture.X) * LyricsState.TotalTime)/(Statics[JukeboxStaticSongMenuTimeProgress].Texture.W);

        ChangeTime(Time);
      end;

      // change time
      if InRegion(X, Y, Text[JukeboxTextSongMenuTimeText].GetMouseOverArea) then
      begin
        if (fTimebarMode = High(TTimebarMode)) then
          fTimebarMode := Low(TTimebarMode)
        else
          Inc(fTimebarMode);

        Ini.JukeboxTimebarMode := Ord(fTimebarMode);
        Ini.SaveJukeboxTimebarMode();
      end;

      if InRegion(X, Y, Button[JukeboxSongMenuOptions].GetMouseOverArea) then
      begin
        SongMenuVisible := false;
        SongListVisible := false;

        Button[JukeboxSongMenuOptions].SetSelect(false);

        ScreenJukeboxOptions.Visible := true;

        LastSongOptionsTick := SDL_GetTicks();
      end;

      // set up/down volume
      if InRegion(X, Y, Button[JukeboxSongMenuVolumeUp].GetMouseOverArea) then
      begin
        if (Self.JukeboxVolume < 10) then
          Self.JukeboxVolume := Self.JukeboxVolume + 1;
        AudioPlayback.SetVolume(UIni.PercentageValues[Self.JukeboxVolume]);
      end;

      if InRegion(X, Y, Button[JukeboxSongMenuVolumeDown].GetMouseOverArea) then
      begin
        if (Self.JukeboxVolume > 0) then
          Self.JukeboxVolume := Self.JukeboxVolume - 1;
        AudioPlayback.SetVolume(UIni.PercentageValues[Self.JukeboxVolume]);
      end;
    end
    else
    begin
      // hover
      if InRegion(X, Y, Button[JukeboxSongMenuPlayPause].GetMouseOverArea) then
        Button[JukeboxSongMenuPlayPause].SetSelect(true)
      else
        Button[JukeboxSongMenuPlayPause].SetSelect(Paused);

      if InRegion(X, Y, Button[JukeboxSongMenuPrevious].GetMouseOverArea) then
        Button[JukeboxSongMenuPrevious].SetSelect(true)
      else
        Button[JukeboxSongMenuPrevious].SetSelect(false);

      if InRegion(X, Y, Button[JukeboxSongMenuNext].GetMouseOverArea) then
        Button[JukeboxSongMenuNext].SetSelect(true)
      else
        Button[JukeboxSongMenuNext].SetSelect(false);

      if InRegion(X, Y, Button[JukeboxSongMenuPlaylist].GetMouseOverArea) then
        Button[JukeboxSongMenuPlaylist].SetSelect(true)
      else
        Button[JukeboxSongMenuPlaylist].SetSelect(false);

      if InRegion(X, Y, Button[JukeboxSongMenuOptions].GetMouseOverArea) then
        Button[JukeboxSongMenuOptions].SetSelect(true)
      else
        Button[JukeboxSongMenuOptions].SetSelect(false);

      if InRegion(X, Y, Button[JukeboxSongMenuVolumeUp].GetMouseOverArea) then
        Button[JukeboxSongMenuVolumeUp].SetSelect(true)
      else
        Button[JukeboxSongMenuVolumeUp].SetSelect(false);

      if InRegion(X, Y, Button[JukeboxSongMenuVolumeDown].GetMouseOverArea) then
        Button[JukeboxSongMenuVolumeDown].SetSelect(true)
      else
        Button[JukeboxSongMenuVolumeDown].SetSelect(false);
    end
  end;

  if (not(SongListVisible) and not(ScreenJukeboxOptions.Visible) and (SDL_GetTicks - CloseClickTime > MAX_TIME_MOUSE_CLOSE))
    or (not(SongListVisible) and not(ScreenJukeboxOptions.Visible) and (Y <= 5)) then
  begin
    if (SongListVisibleFix) then
    begin
      SongListVisible := true;
    end
    else
    begin
      SongMenuVisible := true;
      LastSongMenuTick := SDL_GetTicks();
    end;
	if (MouseButton = SDL_BUTTON_RIGHT) then
    begin
		ScreenPopupCheck.ShowPopup('MSG_END_JUKEBOX', @OnEscapeJukebox, nil, false)
	end;
  end;


end;

procedure TScreenJukebox.RandomList();
var
  I, RValueI, RValueE: integer;
  tmp: integer;
begin
  Randomize();
  LastTick := SDL_GetTicks();

  Button[JukeboxRandomSongList].SetSelect(true);

  RandomMode := true;
  OrderMode := false;

  Ini.JukeboxRandomMode := 1;
  Ini.SaveJukeboxRandomMode();

  for I := 0 to High(JukeboxVisibleSongs) * 2 do
  begin
    RValueI := RandomRange(0, High(JukeboxVisibleSongs) + 1);
    RValueE := RandomRange(0, High(JukeboxVisibleSongs) + 1);

    tmp := JukeboxVisibleSongs[RValueI];
    JukeboxVisibleSongs[RValueI] := JukeboxVisibleSongs[RValueE];
    JukeboxVisibleSongs[RValueE] := tmp;

    if (RValueI = CurrentSongList) then
      CurrentSongList := RValueE
    else
    begin
      if (RValueE = CurrentSongList) then
        CurrentSongList := RValueI;
    end;
  end;
end;

procedure TScreenJukebox.ChangeOrderList();
begin
  LastTick := SDL_GetTicks();

  Button[JukeboxRandomSongList].SetSelect(false);

  if (OrderMode) then
  begin
    if (OrderType < MAX_ORDER_TYPE) then
    begin
      OrderType := OrderType + 1;
    end
    else
      OrderType := 1;
  end;

  RandomMode := false;

  Ini.JukeboxRandomMode := 0;
  Ini.SaveJukeboxRandomMode();

  case OrderType of
    1 : Ini.JukeboxOrderMode := 5; //Artist
    2 : Ini.JukeboxOrderMode := 4; //Title
    3 : Ini.JukeboxOrderMode := 0; //Edition
    4 : Ini.JukeboxOrderMode := 1; //Genre
    5 : Ini.JukeboxOrderMode := 2; //Language
    6 : Ini.JukeboxOrderMode := 6; //Year
    7 : Ini.JukeboxOrderMode := 7; //Recents (Year Desc)
    8 : Ini.JukeboxOrderMode := 8; //Date (Download)
    else Ini.JukeboxOrderMode := 5;
  end;

  Ini.SaveJukeboxOrderMode();

  SongListSort(OrderType);
end;

procedure TScreenJukebox.ChangeSongPosition(Start, Final: integer);
var
  I_Index, F_Index: integer;
  ALength: Cardinal;
  TailElements: Cardinal;
begin
  LastTick := SDL_GetTicks();

  I_Index := Start;
  F_Index := Final;
  ALength := Length(JukeboxVisibleSongs);

  //insert
  Assert(F_Index <= ALength);
  SetLength(JukeboxVisibleSongs, ALength + 1);
  Finalize(JukeboxVisibleSongs[ALength]);
  TailElements := ALength - F_Index;
  if TailElements > 0 then
    Move(JukeboxVisibleSongs[F_Index], JukeboxVisibleSongs[F_Index + 1], SizeOf(I_Index) * TailElements);
  Initialize(JukeboxVisibleSongs[F_Index]);
  JukeboxVisibleSongs[F_Index] := JukeboxVisibleSongs[I_Index];

  ALength := Length(JukeboxVisibleSongs);

  //delete
  Assert(ALength > 0);
  Assert(I_Index < ALength);
  Finalize(JukeboxVisibleSongs[I_Index]);
  TailElements := ALength - I_Index;
  if TailElements > 0 then
    Move(JukeboxVisibleSongs[I_Index + 1], JukeboxVisibleSongs[I_Index], SizeOf(F_Index) * TailElements);
  Initialize(JukeboxVisibleSongs[ALength - 1]);
  SetLength(JukeboxVisibleSongs, ALength - 1);
end;

procedure TScreenJukebox.ChangeTime(Time: real);
begin
  LastTick := SDL_GetTicks();

  AudioPlayback.Position := Time;

  if (Assigned(fCurrentVideo)) then
    fCurrentVideo.Position := CurrentSong.VideoGAP + CurrentSong.Start + Time;

  // correct lyric timer
  LyricsState.StartTime := CurrentSong.GAP + Time;
  LyricsState.SetCurrentTime(Time);

  // main text
  Lyrics.Clear();

end;


// method for input parsing. if false is returned, getnextwindow
// should be checked to know the next window to load;

function TScreenJukebox.ParseInput(PressedKey: Cardinal; CharCode: UCS4Char;
  PressedDown: boolean): boolean;
var
  SDL_ModState: word;
  tmp: integer;
begin
  Result := true;

  //Jukebox Screen Extensions (Options)
  if (ScreenJukeboxOptions.Visible) then
  begin
    Result := ScreenJukeboxOptions.ParseInput(PressedKey, CharCode, PressedDown);
    Exit;
  end;

  SDL_ModState := SDL_GetModState and (KMOD_LSHIFT + KMOD_RSHIFT +
    KMOD_LCTRL + KMOD_RCTRL + KMOD_LALT + KMOD_RALT);

  if (PressedDown) then
  begin // key down
    // check normal keys

    if (FindSongList) and (SongListVisible) then
    begin
      if (IsPrintableChar(CharCode)) then
      begin

        {if not (FindSongList) then
        begin
          UpperLetter := UCS4UpperCase(CharCode);

          GoToSongList(UpperLetter);
        end
        else
        begin}

        LastTick := SDL_GetTicks();

        Button[JukeboxFindSong].Text[0].Text := Button[JukeboxFindSong].Text[0].Text +
                                          UCS4ToUTF8String(CharCode);

        Filter := Button[JukeboxFindSong].Text[0].Text;
        FilterSongList(Filter);
        Exit;
        {end;}
      end
    end
    else
    begin
      case UCS4UpperCase(CharCode) of
        // show visualization
        Ord('V'):
        begin
          if fShowWebcam then
          begin
            Webcam.Release;
            fShowWebCam:=false;
          end;
          if ((fShowBackground = true) and (Ini.VideoEnabled = 1) and CurrentSong.Video.IsSet())
                               or (fShowVisualization and not CurrentSong.Background.IsSet()) then //switch to video
          begin
            Log.LogStatus('decided to switch to video', 'UScreenSing.ParseInput');
            fShowBackground := false;
            fShowWebCam := false;
            fCurrentVideo := nil;
            fShowVisualization := false;
            fCurrentVideo := fVideoClip;
            if (Assigned(fCurrentVideo)) then
               fCurrentVideo.Position := CurrentSong.VideoGAP + CurrentSong.Start + AudioPlayback.Position;
            Log.LogStatus('finished switching to video', 'UScreenSing.ParseInput');
          end
          else
          begin
            if fShowVisualization and CurrentSong.Background.IsSet() then
            begin //switch to Background only
              Log.LogStatus('decided to switch to background', 'UScreenSing.ParseInput');
              fShowBackground := true;
              fShowWebCam := false;
              fCurrentVideo := nil;
              fShowVisualization := false;
              Log.LogStatus('finished switching to background', 'UScreenSing.ParseInput');
            end
            else
            begin //Video is currently visible, change to visualization
              Log.LogStatus('decided to switch to visualization', 'UScreenSing.ParseInput');
              fShowVisualization := true;
              fShowWebCam := false;
              fCurrentVideo := Visualization.Open(PATH_NONE);
              fCurrentVideo.play;
              Log.LogStatus('finished switching to visualization', 'UScreenSing.ParseInput');
            end;
          end;
          Exit;
        end;

        // show Webcam
        Ord('W'):
        begin
          if (fShowWebCam = false) then
          begin
            fCurrentVideo := nil;
            fShowVisualization := false;
            fShowBackground := false;
            Webcam.Restart;
            if (Webcam.Capture = nil) then
            begin
              fShowWebCam := false;
              fShowBackground := true;
              ScreenPopupError.ShowPopup(Language.Translate('SING_OPTIONS_WEBCAM_NO_WEBCAM'))
            end
            else
              fShowWebCam := true;
          //  ChangeEffectLastTick := SDL_GetTicks;
          //  SelectsS[WebcamParamsSlide].Visible := true;
          //  LastTickFrame := SDL_GetTicks;
          end
          else
          begin
            Webcam.Release;
            fShowWebCam:=false;
          end;

          Exit;
        end;

        // allow search for songs
        Ord('J'):
        begin
          if (SongListVisible) then
          begin
            LastTick := SDL_GetTicks();
            FindSongList := not FindSongList;
            if (Filter = '') and (FindSongList) then
                Button[JukeboxFindSong].Text[0].Text := '';
            Button[JukeboxFindSong].SetSelect(FindSongList);
            if FindSongList then
              FilterSongList(Filter)
            else
              FilterSongList('');
            Exit;
          end
          else
          begin
            SongListVisible := true;
            LastTick := SDL_GetTicks();
            FindSongList := true;
            if (Filter = '') then
                Button[JukeboxFindSong].Text[0].Text := '';
            Button[JukeboxFindSong].SetSelect(FindSongList);
            FilterSongList(Filter);
            Exit;
          end;
        end;

        // skip intro
        Ord('S'):
        begin
          if (AudioPlayback.Position < CurrentSong.gap / 1000 - 6) then
          begin
            AudioPlayback.SetPosition(CurrentSong.gap / 1000.0 - 5.0);
              if (Assigned(fCurrentVideo)) then
                 fCurrentVideo.Position := CurrentSong.VideoGAP + CurrentSong.Start + (CurrentSong.gap / 1000.0 - 5.0);
          end;
          Exit;
        end;

        // pause
        Ord('P'), Ord(' '):
        begin
          Pause();
          Exit;
        end;

        Ord('R'):
        begin
          if (SongListVisible) then
          begin
            RandomList();
          end;
        end;

        // toggle time display
        Ord('T'):
        begin
          LastTick := SDL_GetTicks();

          if (fTimebarMode = High(TTimebarMode)) then
            fTimebarMode := Low(TTimebarMode)
          else
            Inc(fTimebarMode);

          Ini.JukeboxTimebarMode := Ord(fTimebarMode);
          Ini.SaveJukeboxTimebarMode();

          Exit;
        end;


        Ord('-'): // decrease jukebox volume
        begin
          begin
            if (Self.JukeboxVolume > 0) then
              Self.JukeboxVolume := Self.JukeboxVolume - 1;
            AudioPlayback.SetVolume(UIni.PercentageValues[Self.JukeboxVolume]);
            Exit;
          end;
        end;

        Ord('+'):// increase jukebox volume
        begin
          begin
            if (Self.JukeboxVolume < 10) then
              Self.JukeboxVolume := Self.JukeboxVolume + 1;
            AudioPlayback.SetVolume(UIni.PercentageValues[Self.JukeboxVolume]);
            Exit;
          end;
        end;

      end;
     end;

      // check special keys
     case PressedKey of
        SDLK_A:
        begin
          // change aspect ratio
          if (SDL_ModState = KMOD_LSHIFT) then
          begin
            if (AspectCorrection = acoCrop) then
              AspectCorrection := acoStretch
            else
            begin
              if (AspectCorrection = acoStretch) then
                AspectCorrection := acoLetterBox
              else
              begin
                if (AspectCorrection = acoLetterBox) then
                  AspectCorrection := acoCrop;
              end;
            end;
          end;
        end;

        SDLK_L:
        begin
          if (SDL_ModState = KMOD_LCTRL) then
          begin
            LastTick := SDL_GetTicks();

            ShowLyrics := not ShowLyrics;
            Button[JukeboxLyric].SetSelect(ShowLyrics);
            if (ShowLyrics) then
              Ini.JukeboxShowLyrics := 1
            else
              Ini.JukeboxShowLyrics := 0;

            Ini.SaveJukeboxShowLyrics();
            Exit;
          end;
        end;

        SDLK_O:
        begin
          if not (FindSongList) or not (SongListVisible) then
          begin
            ScreenJukeboxOptions.Visible := true;
            Button[JukeboxOptions].SetSelect(false);
            Exit;
          end;
        end;

        SDLK_S:
        begin

          if (SongListVisible) and (SDL_ModState = KMOD_LCTRL) then
          begin
            OrderMode := true;
            ChangeOrderList();
            Exit;
          end;

        end;

        // repeat songlist
        SDLK_X:
        begin
          if (SDL_ModState = KMOD_LCTRL) then
          begin
            LastTick := SDL_GetTicks();

            RepeatSongList := not RepeatSongList;
            Button[JukeboxRepeatSongList].SetSelect(RepeatSongList);
            if (RepeatSongList) then
              Ini.JukeboxRepeatSongList := 1
            else
              Ini.JukeboxRepeatSongList := 0;
            Ini.SaveJukeboxRepeatSongList();
            Exit;
          end;
        end;

        SDLK_F:
        begin

          if (SongListVisible) and (SDL_ModState = KMOD_LCTRL) then
          begin
            LastTick := SDL_GetTicks();

            FindSongList := not FindSongList;

            if (Filter = '') then
            begin
              if (FindSongList) then
                Button[JukeboxFindSong].Text[0].Text := ''
            end;

            Button[JukeboxFindSong].SetSelect(FindSongList);

            if not (FindSongList) then
            begin
              Button[JukeboxFindSong].Text[0].Selected := false;
              FilterSongList('');
            end
            else
            begin
              Button[JukeboxFindSong].Text[0].Selected := true;
              FilterSongList(Filter);
            end;

            Exit;
          end;
        end;

        SDLK_R:
        begin

          if (SongListVisible) and (SDL_ModState = KMOD_LCTRL) then
          begin
            RandomList();
          end;
        end;

        SDLK_ESCAPE:
        begin
          if (SongListVisible) then
            SongListVisible := false
          else
            ScreenPopupCheck.ShowPopup('MSG_END_JUKEBOX', @OnEscapeJukebox, nil, false)
        end;

        SDLK_BACKSPACE:
        begin

          if (FindSongList) and (SongListVisible) then
          begin
            LastTick := SDL_GetTicks();
            if (Filter = '') then
            begin
              FindSongList:=false;
              Button[JukeboxFindSong].SetSelect(FindSongList);
              SetFocus(jfoSongs);
              Exit;
            end;
            Button[JukeboxFindSong].Text[0].DeleteLastLetter();
            Filter := Button[JukeboxFindSong].Text[0].Text;
            FilterSongList(Filter);
          end
          else
          begin
            ScreenPopupCheck.ShowPopup('MSG_END_JUKEBOX',  @OnEscapeJukebox, nil, false)
          end;
        end;

        SDLK_TAB: // change visualization preset
        begin
          if fShowVisualization then
            fCurrentVideo.Position := now; // move to a random position

          if (fShowWebcam) then
          begin
            if (Ini.WebCamEffect < 10) then
              Ini.WebCamEffect := Ini.WebCamEffect + 1
            else
              Ini.WebCamEffect := 0;
          end;
        end;

        SDLK_RETURN:
        begin
          if (SongListVisible) then
          begin
            LastTick := SDL_GetTicks();
            if (FindSongList) then
            begin
              FindSongList:=false;
              Button[JukeboxFindSong].SetSelect(FindSongList);
            end;
            if (High(JukeboxVisibleSongs) < 0) then
            begin
              FilterSongList('');
            end;
            SetFocus(jfoSongs);
            CurrentSongList := ActualInteraction - 1;
            Finish;
            PlayMusic(CurrentSongList, True);
          end
          else
          begin
            SongListVisible := true;
            LastTick := SDL_GetTicks();
          end;
        end;

        SDLK_LEFT:
        begin
          if (SongListVisible) then
          begin
            ChangeFocusedOption(-1);
            Exit;
          end;

          if not (SongListVisible) and (CurrentSongList > 0) then
          begin
            CurrentSongList := CurrentSongList - 1;
            PlayMusic(CurrentSongList, false);
          end;

        end;

        SDLK_RIGHT:
        begin
          if (SongListVisible) then
          begin
            ChangeFocusedOption(1);
            Exit;
          end;

          if not (SongListVisible) and (CurrentSongList < High(JukeboxVisibleSongs)) then
          begin
            CurrentSongList := CurrentSongList + 1;
            PlayMusic(CurrentSongList, false);
          end;

        end;

        SDLK_DELETE:
        begin
          if (SongListVisible) and (Focus = jfoSongs) then
          begin
            ScreenPopupCheck.ShowPopup('JUKEBOX_DELETE_SONG', @OnDeleteSong, nil, false)
          end;
        end;

        SDLK_PAGEDOWN:
        begin
          if (SongListVisible) then
            SetFocus(jfoSongs);

          PageDown(10);
        end;

        SDLK_PAGEUP:
        begin
          if (SongListVisible) then
            SetFocus(jfoSongs);

          PageUp(10);
        end;

        // up and down could be done at the same time,
        // but i don't want to declare variables inside
        // functions like this one, called so many times

        SDLK_DOWN:
        begin
          if (SongListVisible) and ((SDL_ModState = 0) or (Focus <> jfoSongs)) and MoveFocus(1) then
            Exit;

          if (SongListVisible) then
          begin
            LastTick := SDL_GetTicks();

            if (SDL_ModState = KMOD_LCTRL) and (ActualInteraction < High(JukeboxVisibleSongs)) then
            begin
              OrderMode := false;

              tmp := JukeboxVisibleSongs[ActualInteraction];
              JukeboxVisibleSongs[ActualInteraction] := JukeboxVisibleSongs[ActualInteraction + 1];
              JukeboxVisibleSongs[ActualInteraction + 1] := tmp;

              if (ActualInteraction + 1 = CurrentSongList) then
                CurrentSongList := CurrentSongList - 1
              else
              begin
                if (ActualInteraction = CurrentSongList) then
                  CurrentSongList := ActualInteraction + 1;
              end;
            end;

            if not(SDL_ModState = KMOD_LSHIFT) and not(SDL_ModState = KMOD_LALT) and (ActualInteraction < High(JukeboxVisibleSongs)) then
            begin
              ActualInteraction := ActualInteraction + 1;

              if (Interaction = 9) then
                ListMin := ListMin + 1
              else
                InteractInc;

            end;
          end;

          if not(SDL_ModState = KMOD_LALT) and not(SDL_ModState = KMOD_LSHIFT) and (not SongListVisible) then
          begin
            SongListVisible := true;
            LastTick := SDL_GetTicks();
          end;

        end;
        SDLK_UP:
        begin
          if (SongListVisible) and ((SDL_ModState = 0) or (Focus <> jfoSongs)) and MoveFocus(-1) then
            Exit;

          if (SongListVisible) and (ActualInteraction > 0) then
          begin
            LastTick := SDL_GetTicks();

            if (SDL_ModState = KMOD_LCTRL) and (ActualInteraction > 0) then
            begin
              OrderMode := false;

              tmp := JukeboxVisibleSongs[ActualInteraction];
              JukeboxVisibleSongs[ActualInteraction] := JukeboxVisibleSongs[ActualInteraction - 1];
              JukeboxVisibleSongs[ActualInteraction - 1] := tmp;

              if (ActualInteraction - 1 = CurrentSongList) then
                CurrentSongList := CurrentSongList + 1
              else
              begin
                if (ActualInteraction = CurrentSongList) then
                  CurrentSongList := ActualInteraction - 1;
              end;
            end;

            if not(SDL_ModState = KMOD_LSHIFT) and not(SDL_ModState = KMOD_LALT) then
            begin
              ActualInteraction := ActualInteraction - 1;

              if (Interaction = 0) then
                ListMin := ListMin - 1
              else
                InteractDec;
            end;
          end;

          if not(SDL_ModState = KMOD_LALT) and not(SDL_ModState = KMOD_LSHIFT) and (not SongListVisible) then
          begin
            SongListVisible := true;
            LastTick := SDL_GetTicks();
          end;

        end;

      end;
    end;
end;

{ Scroll the songs up (negative) or down (positive) keeping the selection in the same row, under the mouse }
procedure TScreenJukebox.ScrollSongs(Step: integer);
begin
  Self.LastTick := SDL_GetTicks();
  if High(Self.JukeboxVisibleSongs) > High(Self.SongDescription) then
  begin
    Self.ListMin := EnsureRange(Self.ListMin + Step, 0, High(Self.JukeboxVisibleSongs) - High(Self.SongDescription));
    Self.ActualInteraction := Self.ListMin + Self.Interaction;
  end;
end;

{ Mouse wheel up (-1) or down (1): change the option of the slide under the mouse or scroll the songs }
procedure TScreenJukebox.UseWheel(Step: integer; X, Y: integer);
begin
  if InRegion(X, Y, Self.SelectsS[Self.SelectFilterType].GetMouseOverArea) then
    Self.ChangeFilterType(Step)
  else if Self.SelectsS[Self.SelectFilterValue].Visible and InRegion(X, Y, Self.SelectsS[Self.SelectFilterValue].GetMouseOverArea) then
    Self.ChangeFilterValue(Step)
  else if InRegion(X, Y, Self.SelectsS[Self.SelectOrder].GetMouseOverArea) then
    Self.ChangeOrder(Step)
  else
    Self.ScrollSongs(Step * 3);
end;

procedure TScreenJukebox.PageDown(N: integer);
begin
  if (SongListVisible) and (High(JukeboxVisibleSongs) > 9) then
  begin
    LastTick := SDL_GetTicks();

    if (ListMin + N <= High(JukeboxVisibleSongs) - 9) then
    begin
      ListMin := ListMin + N;
      ActualInteraction := ListMin + Interaction;
    end
    else
    begin
      ActualInteraction := High(JukeboxVisibleSongs);
      ListMin := High(JukeboxVisibleSongs) - 9;
      Interaction := 9;
    end;
  end;
end;

procedure TScreenJukebox.PageUp(N: integer);
begin
  if (SongListVisible) and (High(JukeboxVisibleSongs) > 9) then
  begin
    LastTick := SDL_GetTicks();

    if (ListMin - N >= 0) then
    begin
      ListMin := ListMin - N;
      ActualInteraction := ListMin + Interaction;
    end
    else
    begin
      ActualInteraction := 0;
      ListMin := 0;
      Interaction := 0;
    end;
  end;
end;

// pause mod
procedure TScreenJukebox.Pause;
begin

  if (not Paused) then  // enable pause
  begin
    // pause time
    Paused := true;

    LyricsState.Pause();

    // pause music
    AudioPlayback.Pause;

    // pause video
    if fCurrentVideo <> nil then
      fCurrentVideo.Pause;

  end
  else              // disable pause
  begin
    LyricsState.Start();

    // play music
    AudioPlayback.Play;

    // video
    if fCurrentVideo <> nil then
      fCurrentVideo.Pause;

    Paused := false;

    // song info
    LastTickChangeSong := SDL_GetTicks();
    DrawSongInfo();
  end;

  Button[JukeboxSongMenuPlayPause].SetSelect(Paused);
  Button[JukeboxPlayPause].SetSelect(Paused);

end;
// pause mod end

constructor TScreenJukebox.Create;
var
  I, PosY: integer;
begin
  inherited Create;

  SongListVisible := false;
  ListMin := 0;
  ShowLyrics := false;

  RightMbESC := false;

  fShowVisualization := false;
  fShowWebcam := false;
  fShowBackground := false;

  fCurrentVideo := nil;

  LoadFromTheme(Theme.Jukebox);

  Lyrics := TLyricEngine.Create(UThemes.Theme.LyricBarJukebox, 0, true);

  fLyricsSync := TLyricsSyncSource.Create();
  fMusicSync := TMusicSyncSource.Create();

  //Jukebox Items
  JukeboxStaticTimeProgress       := AddStatic(Theme.Jukebox.StaticTimeProgress);
  JukeboxStaticTimeBackground     := AddStatic(Theme.Jukebox.StaticTimeBackground);
  JukeboxStaticSongBackground     := AddStatic(Theme.Jukebox.StaticSongBackground);
  JukeboxStaticSongListBackground := AddStatic(Theme.Jukebox.StaticSongListBackground);

  JukeboxTextTimeText         := AddText(Theme.Jukebox.TextTimeText);

  PosY := Theme.Jukebox.SongDescription.Y;
  for I := 0 to 9 do
  begin
    Theme.Jukebox.SongDescription.Y := PosY + Theme.Jukebox.SongDescription.H * I;
    SongDescription[I] := AddButton(Theme.Jukebox.SongDescription);
  end;

  SongDescriptionClone := AddButton(Theme.Jukebox.SongDescription);

  Button[SongDescriptionClone].DeSelectTexture.ColR := Theme.Jukebox.SongDescription.ColR;
  Button[SongDescriptionClone].DeSelectTexture.ColG := Theme.Jukebox.SongDescription.ColG;
  Button[SongDescriptionClone].DeSelectTexture.ColB := Theme.Jukebox.SongDescription.ColB;
  Button[SongDescriptionClone].Visible := false;

  SelectColR := Theme.Jukebox.SongDescription.ColR;
  SelectColG := Theme.Jukebox.SongDescription.ColG;
  SelectColB := Theme.Jukebox.SongDescription.ColB;

  JukeboxFindSong := AddButton(Theme.Jukebox.FindSong);
  JukeboxRepeatSongList := AddButton(Theme.Jukebox.RepeatSongList);
  JukeboxRandomSongList := AddButton(Theme.Jukebox.RandomSongList);
  JukeboxLyric := AddButton(Theme.Jukebox.Lyric);
  JukeboxOptions := AddButton(Theme.Jukebox.Options);
  JukeboxSongListClose := AddButton(Theme.Jukebox.SongListClose);
  JukeboxSongListFixPin := AddButton(Theme.Jukebox.SongListFixPin);
  JukeboxPlayPause := AddButton(Theme.Jukebox.SongListPlayPause);

  Button[JukeboxFindSong].Selectable := false;
  Button[JukeboxRepeatSongList].Selectable := false;
  Button[JukeboxRandomSongList].Selectable := false;
  Button[JukeboxLyric].Selectable := false;
  Button[JukeboxSongListClose].Selectable := false;
  Button[JukeboxOptions].Selectable := false;
  Button[JukeboxSongListFixPin].Selectable := false;
  Button[JukeboxPlayPause].Selectable := false;

  Button[JukeboxFindSong].Text[0].Writable := true;

  JukeboxListText  := AddText(Theme.Jukebox.TextListText);
  Self.FilterType := Ord(jfAll);
  Self.FilterValue := 0;
  Self.SelectFilterType := Self.AddSelectSlide(UThemes.Theme.Jukebox.SelectFilterType, Self.FilterType, [
    Language.Translate('PARTY_PLAYLIST_ALL'),
    Language.Translate('PARTY_PLAYLIST_PLAYLIST'),
    Language.Translate('OPTION_VALUE_EDITION'),
    Language.Translate('OPTION_VALUE_GENRE'),
    Language.Translate('OPTION_VALUE_LANGUAGE'),
    Language.Translate('OPTION_VALUE_FOLDER'),
    Language.Translate('OPTION_VALUE_YEAR'),
    Language.Translate('OPTION_VALUE_DECADE')
  ]);
  Self.SelectFilterValue := Self.AddSelectSlide(UThemes.Theme.Jukebox.SelectFilterValue, Self.FilterValue, ['-']);
  Self.SelectsS[Self.SelectFilterValue].Visible := false;
  Self.SelectsS[Self.SelectFilterType].Text.Style := Self.Button[Self.JukeboxFindSong].Text[1].Style; //same look as find and sort labels
  Self.SelectsS[Self.SelectFilterValue].Text.Style := Self.Button[Self.JukeboxFindSong].Text[1].Style;

  Self.OrderType := 1;
  Self.OrderOption := 0;
  Self.SelectOrder := Self.AddSelectSlide(UThemes.Theme.Jukebox.SelectOrder, Self.OrderOption, [ //same order as OrderType
    Language.Translate('OPTION_VALUE_ARTIST'),
    Language.Translate('OPTION_VALUE_TITLE'),
    Language.Translate('OPTION_VALUE_EDITION'),
    Language.Translate('OPTION_VALUE_GENRE'),
    Language.Translate('OPTION_VALUE_LANGUAGE'),
    Language.Translate('OPTION_VALUE_YEAR'),
    Language.Translate('OPTION_VALUE_RECENTS'),
    Language.Translate('OPTION_VALUE_LASTADDED')
  ]);
  Self.SelectsS[Self.SelectOrder].Text.Style := Self.Button[Self.JukeboxFindSong].Text[1].Style;

  JukeboxCountText := AddText(Theme.Jukebox.TextCountText);

  StaticCover := AddStatic(Theme.Jukebox.SongCover);

  SetLength(JukeboxStaticActualSongStatic, Length(Theme.Jukebox.StaticActualSongStatics));
  for I := 0 to High(Theme.Jukebox.StaticActualSongStatics) do
  begin
    JukeboxStaticActualSongStatic[I] := AddStatic(Theme.Jukebox.StaticActualSongStatics[i]);
  end;

  JukeboxStaticActualSongCover := AddStatic(Theme.Jukebox.StaticActualSongCover);
  JukeboxTextActualSongArtist := AddText(Theme.Jukebox.TextActualSongArtist);
  JukeboxTextActualSongTitle := AddText(Theme.Jukebox.TextActualSongTitle);
  JukeboxTextActualSongDescription := AddText(Theme.Jukebox.TextActualSongDescription);

  JukeboxSongListUp := AddButton(Theme.Jukebox.SongListUp);
  JukeboxSongListDown := AddButton(Theme.Jukebox.SongListDown);

  // Jukebox SongMenu Items
  JukeboxSongMenuPlayPause := AddButton(Theme.Jukebox.SongMenuPlayPause);
  JukeboxSongMenuNext      := AddButton(Theme.Jukebox.SongMenuNext);
  JukeboxSongMenuPrevious  := AddButton(Theme.Jukebox.SongMenuPrevious);
  JukeboxSongMenuPlaylist  := AddButton(Theme.Jukebox.SongMenuPlaylist);
  JukeboxSongMenuOptions   := AddButton(Theme.Jukebox.SongMenuOptions);
  JukeboxSongMenuVolumeDown := AddButton(Theme.Jukebox.SongMenuVolumeDown);
//  JukeboxSongMenuSpeaker := AddButton(Theme.Jukebox.SongMenuVolume);
  JukeboxSongMenuVolumeUp := AddButton(Theme.Jukebox.SongMenuVolumeUp);

  Button[JukeboxSongMenuPlaylist].Selectable := false;
  Button[JukeboxSongMenuNext].Selectable := false;
  Button[JukeboxSongMenuPrevious].Selectable := false;
  Button[JukeboxSongMenuPlaylist].Selectable := false;
  Button[JukeboxSongMenuOptions].Selectable := false;
  Button[JukeboxSongMenuVolumeDown].Selectable := false;
//  Button[JukeboxSongMenuSpeaker].Selectable := false;
  Button[JukeboxSongMenuVolumeUp].Selectable := false;

  JukeboxStaticSongMenuTimeProgress   := AddStatic(Theme.Jukebox.StaticSongMenuTimeProgress);
  JukeboxStaticSongMenuTimeBackground := AddStatic(Theme.Jukebox.StaticSongMenuTimeBackground);
  JukeboxTextSongMenuTimeText         := AddText(Theme.Jukebox.SongMenuTextTime);
  JukeboxStaticSongMenuBackground     := AddStatic(Theme.Jukebox.StaticSongMenuBackground);

  Self.JukeboxVolume := Ini.SongVolume;
end;

procedure TScreenJukebox.OnShow;
begin
  inherited;
  if not Assigned(UGraphic.ScreenJukeboxOptions) then //load the screen only the first time
    UGraphic.ScreenJukeboxOptions := TScreenJukeboxOptions.Create();

  Log.LogStatus('Begin', 'OnShow');

  // songmenu
  if (Ini.JukeboxSongMenu = 0) then
    SongListVisibleFix := false
  else
    SongListVisibleFix := true;

  Button[JukeboxSongListFixPin].SetSelect(SongListVisibleFix);

  {**
  * Pause background music
  *}
  SoundLib.PauseBgMusic;

  FadeOut := false;

  SongMenuVisible := false;
  SongListVisible := true;

  Log.LogStatus('End', 'OnShow');
end;

procedure TScreenJukebox.OnShowFinish();
begin
  Reset;

  PlayMusic(0, true);
end;

procedure TScreenJukebox.Play();
begin
    AudioPlayback.Open(CurrentSong.Path.Append(CurrentSong.Mp3));
    UMusic.AudioPlayback.SetVolume(UIni.PercentageValues[Self.JukeboxVolume]);

    //AudioPlayback.Position := CurrentSong.Start;
    AudioPlayback.Position := LyricsState.GetCurrentTime();

  // set time
  if (CurrentSong.Finish > 0) then
    LyricsState.TotalTime := CurrentSong.Finish / 1000
  else
  begin
      LyricsState.TotalTime := AudioPlayback.Length;
  end;

  LyricsState.UpdateBeats();

  // synchronize music
    if (Ini.SyncTo = Ord(stLyrics)) then
      AudioPlayback.SetSyncSource(fLyricsSync)
    else
      AudioPlayback.SetSyncSource(nil);

    // synchronize lyrics (do not set this before AudioPlayback is initialized)
    if (Ini.SyncTo = Ord(stMusic)) then
      LyricsState.SetSyncSource(fMusicSync)
    else
      LyricsState.SetSyncSource(nil);

  // start lyrics
  LyricsState.Start(true);

  // start music
  AudioPlayback.Play();

  // start timer
  CountSkipTimeSet;

  LastTick := SDL_GetTicks();
  LastTickChangeSong := SDL_GetTicks();
  LyricsStart := false;

end;

procedure TScreenJukebox.OnHide;
begin
  // background texture
  if Tex_Background.TexNum > 0 then
    UTexture.Texture.UnLoadTexture(Tex_Background);

  if fShowWebcam then
        begin
          Webcam.Release;
          fShowWebCam:=false;
        end;
  Background.OnFinish;
  //Display.SetCursor;
end;

function TScreenJukebox.FinishedMusic: boolean;
begin
    Result := AudioPlayback.Finished;

end;

function TScreenJukebox.Draw: boolean;
var
  DisplayTime:  real;
  DisplayPrefix: string;
  DisplayMin:   integer;
  DisplaySec:   integer;
  CurLyricsTime: real;
  VideoFrameTime: Extended;
begin
  Background.Draw;

  // draw background picture (if any, and if no visualizations)
  // when we don't check for visualizations the visualizations would
  // be overdrawn by the picture when {UNDEFINED UseTexture} in UVisualizer
  if (not fShowVisualization) or (fShowBackground) then
    SingDrawJukeboxBackground;

  if (fShowWebCam) then
    UDraw.SingDrawWebCamFrame(UThemes.Theme.Jukebox.Webcam);


  // retrieve current lyrics time, we have to store the value to avoid
  // that min- and sec-values do not match
  CurLyricsTime := LyricsState.GetCurrentTime();

  // retrieve time for timebar text
  case (fTimebarMode) of
    tbmRemaining: begin
      DisplayTime := LyricsState.TotalTime - CurLyricsTime;
      DisplayPrefix := '-';
    end;
    tbmTotal: begin
      DisplayTime := LyricsState.TotalTime;
      DisplayPrefix := '#';
    end;
    else begin
      DisplayTime := CurLyricsTime;
      DisplayPrefix := '';
    end;
  end;

  DisplayMin := Round(DisplayTime) div 60;
  DisplaySec := Round(DisplayTime) mod 60;
  Text[JukeboxTextTimeText].Text := Format('%s%.2d:%.2d', [DisplayPrefix, DisplayMin, DisplaySec]);
  Text[JukeboxTextSongMenuTimeText].Text := Format('%s%.2d:%.2d', [DisplayPrefix, DisplayMin, DisplaySec]);

  // update and draw movie
  if Assigned(fCurrentVideo) and (not fShowWebcam) then
  begin
    // Just call this once
    // when Screens = 2
    if (ScreenAct = 1) then
    begin
      if (ShowFinish) then
      begin
        // everything is setup, determine the current position
        VideoFrameTime := CurrentSong.VideoGAP + LyricsState.GetCurrentTime();
      end
      else
      begin
        // Important: do not yet start the triggered timer by a call to
        // LyricsState.GetCurrentTime()
        VideoFrameTime := CurrentSong.VideoGAP;
      end;
      try
         fCurrentVideo.GetFrame(VideoFrameTime);
      except
      end;
    end;

    fCurrentVideo.AspectCorrection := acoLetterBox;
    fCurrentVideo.SetScreen(ScreenAct);
    fCurrentVideo.Draw;
    //DrawBlackBars();
  end;

  SingDrawJukebox;

  // check for music finish
  //Log.LogError('Check for music finish: ' + BoolToStr(Music.Finished) + ' ' + FloatToStr(LyricsState.CurrentTime*1000) + ' ' + IntToStr(CurrentSong.Finish));
  if ShowFinish then
  begin
    if (not FinishedMusic) and
       ((CurrentSong.Finish = 0) or
        (LyricsState.GetCurrentTime() * 1000 <= CurrentSong.Finish)) then
    begin
      // analyze song if not paused
      if (not Paused) then
      begin
        SingJukebox(Self);
      end;
    end
    else
    begin
      if (not FadeOut) and (Screens=1) or (ScreenAct=2) then
      begin
        Finish;
      end;
    end;
  end;

  if (ScreenAct = 1) and (SongListVisible) then
    DrawPlaylist;

  if (ScreenAct = 1) and (SongMenuVisible) then
    DrawSongMenu;

  if (ScreenAct = 1) and (ScreenJukeboxOptions.Visible) then
    ScreenJukeboxOptions.Draw;

  // draw time-bar
  if (ScreenAct = 1) and (ScreenJukebox.SongListVisible or ScreenJukebox.SongMenuVisible) then
    SingDrawJukeboxTimeBar();

  DrawSongInfo;

  // for move song
  if (Button[SongDescriptionClone].Visible) then
  begin
    LastTick := SDL_GetTicks();

    if (MoveSong) then
    begin
      DrawMoveLine();

      if (MoveDown) then
      begin
        if (SDL_GetTicks() - MouseDownList >= MAX_TIME_MOUSE_CHANGELIST) then
        begin
          MouseDownList := SDL_GetTicks();

          if (ListMin + 9 < High(JukeboxVisibleSongs)) then
          begin
            ListMin := ListMin + 1;
            ActualInteraction := ActualInteraction + 1;
          end;
        end;
      end;

      if (MoveUp) then
      begin
        if (SDL_GetTicks() - MouseUpList >= MAX_TIME_MOUSE_CHANGELIST) then
        begin
          MouseUpList := SDL_GetTicks();

          if (ListMin > 0) then
          begin
            ListMin := ListMin - 1;
            ActualInteraction := ActualInteraction - 1;
          end;
        end;
      end;

    end;

    Button[SongDescriptionClone].Draw();
  end;
  if Paused = true then
     SDL_Delay(33);
  Result := true;
end;

procedure TScreenJukebox.Finish;
begin
  AudioInput.CaptureStop;
  AudioPlayback.Stop;
  AudioPlayback.SetSyncSource(nil);

  LyricsState.Stop();
  LyricsState.SetSyncSource(nil);

  // close video files
  fVideoClip := nil;
  fCurrentVideo := nil;

  SetFontItalic(false);

  if (CurrentSongList = High(JukeboxVisibleSongs)) then
  begin
    if (RepeatSongList) then
    begin
      // resyart playlist
      CurrentSongList := 0;
      CatSongs.Selected := JukeboxVisibleSongs[CurrentSongList];
      PlayMusic(CurrentSongList, false);
    end
    else
    begin
      FadeTo(@ScreenMain);
    end;
  end
  else
  begin
    CurrentSongList := CurrentSongList + 1;

    CatSongs.Selected := JukeboxVisibleSongs[CurrentSongList];

    PlayMusic(CurrentSongList, false);
  end;
end;

 // Called on sentence change
 // SentenceIndex: index of the new active sentence
procedure TScreenJukebox.OnSentenceChange(SentenceIndex: cardinal);
begin
  // fill lyrics queue and set upper line to the current sentence
  while (Lyrics.GetUpperLineIndex() < SentenceIndex) or
    (not Lyrics.IsQueueFull) do
  begin
    // add the next line to the queue or a dummy if no more lines are available
    if (Lyrics.LineCounter <= High(CurrentSong.Lines[0].Line)) then
      Lyrics.AddLine(@CurrentSong.Lines[0].Line[Lyrics.LineCounter])
    else
      Lyrics.AddLine(nil);
  end;

end;

function TLyricsSyncSource.GetClock(): real;
begin
  Result := LyricsState.GetCurrentTime();
end;

function TMusicSyncSource.GetClock(): real;
begin
    Result := AudioPlayback.Position;
end;

{ Load all songs available for the jukebox without any filter; returns false if there are no songs }
function TScreenJukebox.LoadSongs(): boolean;
var
  I, Count: integer;
  AudioFile, PreviousAudioFile: UTF8String;
begin
  UGraphic.ScreenSong.Refresh(UIni.Ini.Sorting, false);
  SetLength(Self.AllSongs, Length(CatSongs.Song));
  Count := 0;
  PreviousAudioFile := '';
  for I := 0 to High(CatSongs.Song) do
    if not CatSongs.Song[I].Main then
    begin
      AudioFile := CatSongs.Song[I].Path.Append(CatSongs.Song[I].Mp3).ToUTF8();
      if (Count = 0) or (AudioFile <> PreviousAudioFile) then //avoid to load songs with same sound source like duets or duplicated songs
      begin
        Self.AllSongs[Count] := I;
        Inc(Count);
      end;
      PreviousAudioFile := AudioFile;
    end;

  SetLength(Self.AllSongs, Count);
  Result := Count > 0;
  if Result then
  begin
    Self.SelectsS[Self.SelectFilterType].SelectedOption := Ord(jfAll);
    Self.LoadFilterValues();
    Self.LoadFilteredSongs();
    Self.SetFocus(jfoSongs);
    Self.CurrentSongList := 0;
    Self.CurrentSongID := Self.JukeboxVisibleSongs[0];
    CurrentSong := CatSongs.Song[Self.CurrentSongID]; //the song list can be drawn before the first song starts
  end;
end;

{ Get the category of a song in the current filter type }
function TScreenJukebox.GetFilterCategory(ID: integer): UTF8String;
var
  Year: UTF8String;
begin
  Result := '';
  Year := IntToStr(CatSongs.Song[ID].Year);
  case TJukeboxFilter(Self.FilterType) of
    jfEdition:
      Result := CatSongs.Song[ID].Edition;
    jfGenre:
      Result := CatSongs.Song[ID].Genre;
    jfLanguage:
      Result := CatSongs.Song[ID].Language;
    jfFolder:
      Result := CatSongs.Song[ID].Folder;
    jfYear:
      if CatSongs.Song[ID].Year <> 0 then
        Result := Year;
    jfDecade:
      if Length(Year) = 4 then
        Result := Copy(Year, 1, 3) + '0';
  end;
  if Result = '' then
    Result := '-';
end;

{ Fill the slide of filter values with all options of the current filter type and select the first one }
procedure TScreenJukebox.LoadFilterValues();
var
  Options: array of UTF8String;
  Counts: array of integer;
  Category: UTF8String;
  I, J, First, Last, Middle, Comp: integer;
  Found: boolean;
begin
  SetLength(Self.FilterCategories, 0);
  SetLength(Self.FilterPlaylists, 0);
  SetLength(Options, 0);
  SetLength(Counts, 0);
  case TJukeboxFilter(Self.FilterType) of
    jfAll: ;
    jfPlaylist:
      for I := 0 to High(UPlaylist.PlayListMan.Playlists) do
        if Length(UPlaylist.PlayListMan.Playlists[I].Items) > 0 then
        begin
          J := Length(Options);
          SetLength(Options, J + 1);
          SetLength(Self.FilterPlaylists, J + 1);
          Options[J] := UPlaylist.PlayListMan.Playlists[I].Name + ' (' + IntToStr(Length(UPlaylist.PlayListMan.Playlists[I].Items)) + ')';
          Self.FilterPlaylists[J] := I;
        end;
    else
      for I := 0 to High(Self.AllSongs) do
      begin
        //binary search to keep the categories sorted
        Category := Self.GetFilterCategory(Self.AllSongs[I]);
        First := 0;
        Last := High(Self.FilterCategories);
        Found := false;
        while (not Found) and (First <= Last) do
        begin
          Middle := (First + Last) div 2;
          Comp := UTF8CompareText(Category, Self.FilterCategories[Middle]);
          if Comp = 0 then
          begin
            Found := true;
            Inc(Counts[Middle]);
          end
          else if Comp < 0 then
            Last := Middle - 1
          else
            First := Middle + 1;
        end;
        if not Found then
        begin
          SetLength(Self.FilterCategories, Length(Self.FilterCategories) + 1);
          SetLength(Counts, Length(Self.FilterCategories));
          for J := High(Self.FilterCategories) downto First + 1 do
          begin
            Self.FilterCategories[J] := Self.FilterCategories[J - 1];
            Counts[J] := Counts[J - 1];
          end;
          Self.FilterCategories[First] := Category;
          Counts[First] := 1;
        end;
      end;
      SetLength(Options, Length(Self.FilterCategories));
      for I := 0 to High(Options) do
        Options[I] := Self.FilterCategories[I] + ' (' + IntToStr(Counts[I]) + ')';
  end;
  Self.FilterValue := 0;
  Self.SelectsS[Self.SelectFilterValue].Visible := Length(Options) > 0;
  if Length(Options) > 0 then
    Self.UpdateSelectSlideOptions(UThemes.Theme.Jukebox.SelectFilterValue, Self.SelectFilterValue, Options, Self.FilterValue);
end;

{ Fill the song list with the songs of the current filter and clear the search }
procedure TScreenJukebox.LoadFilteredSongs();
var
  I, J, ID, Playlist, Count: integer;
  Found: boolean;
begin
  Count := 0;
  if TJukeboxFilter(Self.FilterType) = jfPlaylist then
  begin
    Playlist := Self.FilterPlaylists[Self.FilterValue];
    SetLength(Self.JukeboxSongsList, Length(UPlaylist.PlayListMan.Playlists[Playlist].Items));
    for I := 0 to High(UPlaylist.PlayListMan.Playlists[Playlist].Items) do
    begin
      ID := UPlaylist.PlayListMan.Playlists[Playlist].Items[I].SongID;
      Found := false;
      for J := 0 to Count - 1 do //a song can be repeated in a playlist
        if Self.JukeboxSongsList[J] = ID then
          Found := true;

      if not Found then
      begin
        Self.JukeboxSongsList[Count] := ID;
        Inc(Count);
      end;
    end;
  end
  else
  begin
    SetLength(Self.JukeboxSongsList, Length(Self.AllSongs));
    for I := 0 to High(Self.AllSongs) do
      if
        (TJukeboxFilter(Self.FilterType) = jfAll)
        or (UTF8CompareText(Self.GetFilterCategory(Self.AllSongs[I]), Self.FilterCategories[Self.FilterValue]) = 0)
      then
      begin
        Self.JukeboxSongsList[Count] := Self.AllSongs[I];
        Inc(Count);
      end;
  end;
  SetLength(Self.JukeboxSongsList, Count);

  Self.FindSongList := false;
  Self.Filter := '';
  Self.Button[Self.JukeboxFindSong].Text[0].Text := '';
  Self.Button[Self.JukeboxFindSong].Text[0].Selected := false;
  Self.Button[Self.JukeboxFindSong].SetSelect(false);
  Self.FilterSongList('');
end;

{ Apply current filter without stopping the current song: the new list starts when it finishes }
procedure TScreenJukebox.ApplyFilter();
begin
  Self.LoadFilteredSongs();
  if Self.RandomMode then
    Self.RandomList()
  else if Self.OrderMode then
    Self.SongListSort(Self.OrderType);

  Self.CurrentSongList := -1; //next song will be the first of the new list
  Self.SetFocus(Self.Focus); //refresh the selection of the first song
  Self.LastTick := SDL_GetTicks();
end;

{ Go to previous (-1) or next (1) filter type }
procedure TScreenJukebox.ChangeFilterType(Step: integer);
var
  NewType: integer;
begin
  Self.LastTick := SDL_GetTicks();
  NewType := Self.FilterType + Step;
  if (Step = 0) or (NewType < Ord(Low(TJukeboxFilter))) or (NewType > Ord(High(TJukeboxFilter))) then
    Exit();

  Self.SelectsS[Self.SelectFilterType].SelectedOption := NewType;
  Self.LoadFilterValues();
  if (TJukeboxFilter(NewType) = jfPlaylist) and (Length(Self.FilterPlaylists) = 0) then //skip playlists if there are none with songs
    Self.ChangeFilterType(Step)
  else
    Self.ApplyFilter();
end;

{ Go to previous (-1) or next (1) value of the current filter type }
procedure TScreenJukebox.ChangeFilterValue(Step: integer);
var
  NewValue: integer;
begin
  Self.LastTick := SDL_GetTicks();
  NewValue := Self.FilterValue + Step;
  if
    (Step = 0)
    or (not Self.SelectsS[Self.SelectFilterValue].Visible)
    or (NewValue < 0)
    or (NewValue > High(Self.SelectsS[Self.SelectFilterValue].TextOptT))
  then
    Exit();

  Self.SelectsS[Self.SelectFilterValue].SelectedOption := NewValue;
  Self.ApplyFilter();
end;

{ Go to previous (-1) or next (1) order type }
procedure TScreenJukebox.ChangeOrder(Step: integer);
var
  NewType: integer;
begin
  Self.LastTick := SDL_GetTicks();
  NewType := Self.OrderType + Step;
  if (Step = 0) or (NewType < 1) or (NewType > MAX_ORDER_TYPE) then
    Exit();

  Self.OrderType := NewType;
  Self.OrderMode := false; //to apply the order type without advancing to the next one
  Self.ChangeOrderList();
  Self.OrderMode := true;
end;

{ Change the option of the focused control with left (-1) or right (1) keys; nothing to change in the songs }
procedure TScreenJukebox.ChangeFocusedOption(Step: integer);
begin
  Self.LastTick := SDL_GetTicks();
  case Self.Focus of
    jfoFilterType:
      Self.ChangeFilterType(Step);
    jfoFilterValue:
      Self.ChangeFilterValue(Step);
    jfoOrder:
      Self.ChangeOrder(Step);
  end;
end;

{ Set the part of the song list controlled by keyboard }
procedure TScreenJukebox.SetFocus(NewFocus: TJukeboxFocus);
begin
  Self.LastTick := SDL_GetTicks();
  if (NewFocus <> Self.Focus) and ((NewFocus = jfoFind) or ((Self.Focus = jfoFind) and (Self.Filter = ''))) then //the search remains active if there is something written
  begin
    Self.FindSongList := NewFocus = jfoFind;
    Self.Button[Self.JukeboxFindSong].SetSelect(Self.FindSongList);
    Self.Button[Self.JukeboxFindSong].Text[0].Selected := Self.FindSongList;
  end;
  Self.Focus := NewFocus;
  Self.SelectsS[Self.SelectFilterType].SetSelect(Self.Focus = jfoFilterType);
  Self.SelectsS[Self.SelectFilterValue].SetSelect(Self.Focus = jfoFilterValue);
  Self.SelectsS[Self.SelectOrder].SetSelect(Self.Focus = jfoOrder);
  if (Self.Interaction >= 0) and (Self.Interaction <= High(Self.SongDescription)) then
    Self.Button[Self.SongDescription[Self.Interaction]].SetSelect(Self.Focus = jfoSongs);
end;

{ Move the focus up (-1) or down (1); returns false if the movement is inside the songs }
function TScreenJukebox.MoveFocus(Step: integer): boolean;
var
  NewFocus: integer;
begin
  Result := (Self.Focus <> jfoSongs)
    or ((Step > 0) and (Self.ActualInteraction >= High(Self.JukeboxVisibleSongs)))
    or ((Step < 0) and (Self.ActualInteraction <= 0));
  if Result then
  begin
    NewFocus := Ord(Self.Focus) + Step;
    if (NewFocus = Ord(jfoFilterValue)) and (not Self.SelectsS[Self.SelectFilterValue].Visible) then
      NewFocus := NewFocus + Step;

    if NewFocus < Ord(Low(TJukeboxFocus)) then
      NewFocus := Ord(High(TJukeboxFocus))
    else if NewFocus > Ord(High(TJukeboxFocus)) then
      NewFocus := Ord(Low(TJukeboxFocus));

    if (NewFocus = Ord(jfoSongs)) and (Length(Self.JukeboxVisibleSongs) > 0) then //going down enters by the first song and going up by the last one
    begin
      if Step > 0 then
        Self.ActualInteraction := 0
      else
        Self.ActualInteraction := High(Self.JukeboxVisibleSongs);

      Self.ListMin := Max(0, Self.ActualInteraction - High(Self.SongDescription));
      Self.Interaction := Self.ActualInteraction - Self.ListMin;
    end;

    Self.SetFocus(TJukeboxFocus(NewFocus));
  end;
end;

{ A click in the left half of a slide goes to the previous option (-1), in the right half to the next one (1) and nothing in its label (0) }
function TScreenJukebox.GetClickStep(SelectSlide: integer; X: integer): integer;
begin
  if X < Self.SelectsS[SelectSlide].TextureSBG.X then
    Result := 0
  else if X < Self.SelectsS[SelectSlide].TextureSBG.X + Self.SelectsS[SelectSlide].TextureSBG.W / 2 then
    Result := -1
  else
    Result := 1;
end;

{ Highlight the label in front of a button when it has the focus }
procedure TScreenJukebox.SetLabelColor(ButtonIndex: integer; Focused: boolean);
begin
  Self.Button[ButtonIndex].Text[1].ColR := IfThen(Focused, Self.SelectColR, 1);
  Self.Button[ButtonIndex].Text[1].ColG := IfThen(Focused, Self.SelectColG, 1);
  Self.Button[ButtonIndex].Text[1].ColB := IfThen(Focused, Self.SelectColB, 1);
end;

procedure TScreenJukebox.DrawSongInfo();
var
  I: integer;
  Alpha: real;
  CurrentTick: integer;
begin

  if (not(SongListVisible) and not(ScreenJukeboxOptions.Visible) and (ScreenAct = 1)) or (ScreenAct = 2) then
  begin
    CurrentTick := SDL_GetTicks() - LastTickChangeSong;
    if (CurrentTick < MAX_TIME_SONGDESC) then
      Alpha := 0
    else
      Alpha := (CurrentTick - MAX_TIME_SONGDESC)/MAX_TIME_FADESONGDESC;

    if (CurrentTick - MAX_TIME_SONGDESC < MAX_TIME_FADESONGDESC) then
    begin
      for I := 0 to High(Theme.Jukebox.StaticActualSongStatics) do
      begin
        Statics[JukeboxStaticActualSongStatic[I]].Texture.Alpha := 1 - Alpha;
        Statics[JukeboxStaticActualSongStatic[I]].Draw;
      end;

      Statics[JukeboxStaticActualSongCover].Texture.Alpha := 1 - Alpha;
      Statics[JukeboxStaticActualSongCover].Draw;

      Text[JukeboxTextActualSongArtist].Alpha := 1 - Alpha;
      Text[JukeboxTextActualSongArtist].Draw;

      Text[JukeboxTextActualSongTitle].Alpha := 1 - Alpha;
      Text[JukeboxTextActualSongTitle].Draw;
    end;
  end;

end;

procedure TScreenJukebox.PlayMusic(ID: integer; ShowList: boolean);
var
  Index:  integer;
  VideoFile, BgFile: IPath;
  Max: integer;
begin

  // background texture (garbage disposal)
  if Tex_Background.TexNum > 0 then
    UTexture.Texture.UnLoadTexture(Tex_Background);

  try
    if high(JukeboxVisibleSongs) < ID then
       ID:=0;
    if high(JukeboxVisibleSongs) < 0 then
       Finish;
    CurrentSong := CatSongs.Song[JukeboxVisibleSongs[ID]];
    Text[JukeboxTextActualSongArtist].Text := CurrentSong.Artist;
    Text[JukeboxTextActualSongTitle].Text := CurrentSong.Title;

  Button[JukeboxSongMenuPlaylist].SetSelect(false);
  Paused := false;

  // Cover
  RefreshCover;

  // reset video playback engine
  fVideoClip := nil;
  fCurrentVideo := nil;

  AspectCorrection := acoLetterBox;

  fTimebarMode := TTimebarMode(Ini.JukeboxTimebarMode);

  if not CurrentSong.Analyse() then
  begin
    // error loading song -> go back to previous screen and show some error message
    Display.AbortScreenChange;
    // select new song in party mode
    if (Length(CurrentSong.LastError) > 0) then
      ScreenPopupError.ShowPopup(Format(Language.Translate(CurrentSong.LastError), [CurrentSong.ErrorLineNo]))
    else
      ScreenPopupError.ShowPopup(Language.Translate('ERROR_CORRUPT_SONG'));
    // FIXME: do we need this?
    CurrentSong.Path := CatSongs.Song[CatSongs.Selected].Path;
    Exit;
  end;

  {*
   * == Background ==
   * We have four types of backgrounds:
   *   + Blank        : Nothing has been set, this is our fallback
   *   + Picture      : Picture has been set, and exists - otherwise we fallback
   *   + Video        : Video has been set, and exists - otherwise we fallback
   *   + Visualization: + Off        : No visualization
   *                    + WhenNoVideo: Overwrites blank and picture
   *                    + On         : Overwrites blank, picture and video
   *}

  {*
   * set background to: video
   *}
  fShowVisualization := false;

  VideoFile := CurrentSong.Path.Append(CurrentSong.Video);

  if (Ini.VideoEnabled = 1) and CurrentSong.Video.IsSet() and VideoFile.IsFile then
  begin
    fVideoClip := VideoPlayback.Open(VideoFile);
    fCurrentVideo := fVideoClip;
    if (fVideoClip <> nil) then
    begin
      fCurrentVideo.Position := CurrentSong.VideoGAP + CurrentSong.Start;
      //fCurrentVideo.Play;
    end;
  end;

  {*
   * set background to: picture
   *}
  //if (CurrentSong.Background.IsSet) and (fVideoClip = nil)
  //  and (TVisualizerOption(Ini.VisualizerOption) = voOff)  then
  if (CurrentSong.Background.IsSet) then
  begin
    BgFile := CurrentSong.Path.Append(CurrentSong.Background);
    try
      Tex_Background := Texture.LoadTexture(BgFile);
    except
      Log.LogError('Background could not be loaded: ' + BgFile.ToNative);
      Tex_Background.TexNum := 0;
    end
  end
  else
  begin
    Tex_Background.TexNum := 0;
  end;

  {*
   * set background to: visualization (Overwrites all)
   *}
  //if (TVisualizerOption(Ini.VisualizerOption) in [voOn]) then
  if (not fShowWebcam) and (TVisualizerOption(Ini.VisualizerOption) in [voOn]) then
  begin
    fShowVisualization := true;
    fShowBackground := false;
    fCurrentVideo := Visualization.Open(PATH_NONE);
    if (fCurrentVideo <> nil) then
      fCurrentVideo.Play;
  end;

  {*
   * set background to: visualization (Videos are still shown)
   *}
  //if ((TVisualizerOption(Ini.VisualizerOption) in [voWhenNoVideo]) and
  //   (fVideoClip = nil)) then
  if (not fShowWebcam) and ((TVisualizerOption(Ini.VisualizerOption) in [voWhenNoVideo]) and
      (fVideoClip = nil)) then
  begin
    fShowVisualization := true;
    fShowBackground := false;
    fCurrentVideo := Visualization.Open(PATH_NONE);
    if (fCurrentVideo <> nil) then
      fCurrentVideo.Play;
  end;

  // prepare lyrics timer
  LyricsState.Reset();

  LyricsState.SetCurrentTime(CurrentSong.Start);
  LyricsState.StartTime := CurrentSong.Gap;
  if (CurrentSong.Finish > 0) then
    LyricsState.TotalTime := CurrentSong.Finish / 1000
  else
  begin
    LyricsState.TotalTime := AudioPlayback.Length;
  end;

  LyricsState.UpdateBeats();

  // main text
  Lyrics.Clear(CurrentSong.BPM);

  // initialize lyrics by filling its queue
  while (not Lyrics.IsQueueFull) and
        (Lyrics.LineCounter <= High(CurrentSong.Lines[0].Line)) do
  begin
    Lyrics.AddLine(@CurrentSong.Lines[0].Line[Lyrics.LineCounter]);
  end;

  Max := 9;

  if (High(JukeboxVisibleSongs) < 9) then
    Max := High(JukeboxVisibleSongs);

  for Index := 0 to 9 do
    Button[SongDescription[Index]].Selectable := false;

  for Index := 0 to Max do
  begin
    Button[SongDescription[Index]].Visible := true;
    Button[SongDescription[Index]].Selectable := true;
  end;

  Button[JukeboxFindSong].Visible := true;
  Button[JukeboxRepeatSongList].Visible := true;
  Button[JukeboxRandomSongList].Visible := true;
  Button[JukeboxLyric].Visible := true;
  Button[JukeboxSongListUp].Visible := true;
  Button[JukeboxSongListDown].Visible := true;
  Button[JukeboxSongListClose].Visible := true;
  Button[JukeboxOptions].Visible := true;
  Button[JukeboxPlayPause].Visible := true;

  CurrentSongID := JukeboxVisibleSongs[CurrentSongList];

  if (not SongListVisibleFix) then
    SongListVisible := ShowList;

  Play();
  except
    ;
  end;
end;

procedure TScreenJukebox.RefreshCover();
var
  CoverPath: IPath;
begin

  CoverPath := CurrentSong.Path.Append(CurrentSong.Cover);

  Statics[StaticCover].Texture := Texture.LoadTexture(CoverPath, TEXTURE_TYPE_PLAIN);

  if (Statics[StaticCover].Texture.TexNum = 0) then
    Statics[StaticCover].Texture := Texture.LoadTexture(Skin.GetTextureFileName('SongCover'), TEXTURE_TYPE_PLAIN);

  Statics[StaticCover].Texture.X := Theme.Jukebox.SongCover.X;
  Statics[StaticCover].Texture.Y := Theme.Jukebox.SongCover.Y;
  Statics[StaticCover].Texture.W := Theme.Jukebox.SongCover.W;
  Statics[StaticCover].Texture.H := Theme.Jukebox.SongCover.H;
  Statics[StaticCover].Texture.Alpha := 0.7;

  Statics[JukeboxStaticActualSongCover].Texture := Statics[StaticCover].Texture;
  Statics[JukeboxStaticActualSongCover].Texture.X := Theme.Jukebox.StaticActualSongCover.X;
  Statics[JukeboxStaticActualSongCover].Texture.Y := Theme.Jukebox.StaticActualSongCover.Y;
  Statics[JukeboxStaticActualSongCover].Texture.W := Theme.Jukebox.StaticActualSongCover.W;
  Statics[JukeboxStaticActualSongCover].Texture.H := Theme.Jukebox.StaticActualSongCover.H;
  Statics[JukeboxStaticActualSongCover].Texture.Alpha := 1;
end;

procedure TScreenJukebox.DrawPlaylist;
var
  I, Max: integer;
  SongDesc, Artist, Title, TimeString: UTF8String;
  CurrentTick: integer;
  // Time: real;
begin
  CurrentTick := SDL_GetTicks() - LastTick;

  if ((SongListVisibleFix) or (CurrentTick < MAX_TIME_PLAYLIST)) then
  begin
    SongMenuVisible := false;

    Statics[JukeboxStaticTimeBackground].Draw;
    Statics[JukeboxStaticTimeProgress].Draw;
    Statics[JukeboxStaticSongListBackground].Draw;

    Statics[StaticCover].Draw;

    Text[JukeboxTextTimeText].Draw;

    Button[JukeboxSongListUp].Draw;
    Button[JukeboxSongListDown].Draw;

    Max := 9;
    if (High(JukeboxVisibleSongs) < 9) then
      Max := High(JukeboxVisibleSongs);

    if (Max < 0) then
      ActualInteraction := -1;

    Text[JukeboxCountText].Text := IntToStr(ActualInteraction + 1) + '/' + IntToStr(length(JukeboxVisibleSongs));

    Text[JukeboxListText].Draw;
    Self.SelectsS[Self.SelectFilterType].Draw();
    Self.SelectsS[Self.SelectFilterValue].Draw();
    Self.SelectsS[Self.SelectOrder].Draw();
    Text[JukeboxCountText].Draw;

    Self.SetLabelColor(Self.JukeboxFindSong, Self.Focus = jfoFind);
    Button[JukeboxFindSong].Draw;
    Button[JukeboxRepeatSongList].Draw;
    Button[JukeboxRandomSongList].Draw;
    Button[JukeboxLyric].Draw;
    Button[JukeboxSongListClose].Draw;
    Button[JukeboxOptions].Draw;
    Button[JukeboxSongListFixPin].Draw;
    Button[JukeboxPlayPause].Draw;

    for I := 0 to 9 do
    begin
      Button[SongDescription[I]].Visible := true;

      if (I <= Max) then
      begin
        Button[SongDescription[I]].Selectable := true;
        Artist := CatSongs.Song[JukeboxVisibleSongs[I + ListMin]].Artist;
        Title := CatSongs.Song[JukeboxVisibleSongs[I + ListMin]].Title;

        if (OrderType = 2) then
          SongDesc := Title + ' - ' + Artist
        else
          SongDesc := Artist + ' - ' + Title;

          {
        if (CatSongs.Song[JukeboxVisibleSongs[I + ListMin]].Finish <> 0) then
          Time := CatSongs.Song[JukeboxVisibleSongs[I + ListMin]].Finish/1000
        else
        begin
          AudioPlayback.Open(CatSongs.Song[JukeboxVisibleSongs[I + ListMin]].Mp3);
          Time := AudioPlayback.Length;
          AudioPlayback.Close();
        //  Time := CatSongs.Song[JukeboxVisibleSongs[I + ListMin]].MP3Length;

        end;

        TimeString := IntToStr(Round(Time) div 60) + ':' + Format('%.*d', [2, Round(Time) mod 60]);
        }
        TimeString := '';
      end
      else
      begin
        Button[SongDescription[I]].Selectable := false;
        SongDesc := '';
        TimeString := '';
      end;

      if (Max > -1) then
      begin
        if (I <= Max) and (JukeboxVisibleSongs[I + ListMin] = CurrentSongID) and (not Button[SongDescription[I]].Selected) then
        begin
          Button[SongDescription[I]].Text[0].ColR := SelectColR;
          Button[SongDescription[I]].Text[0].ColG := SelectColG;
          Button[SongDescription[I]].Text[0].ColB := SelectColB;

          Button[SongDescription[I]].Text[1].ColR := SelectColR;
          Button[SongDescription[I]].Text[1].ColG := SelectColG;
          Button[SongDescription[I]].Text[1].ColB := SelectColB;
        end
        else
        begin
          Button[SongDescription[I]].Text[0].ColR := 1;
          Button[SongDescription[I]].Text[0].ColG := 1;
          Button[SongDescription[I]].Text[0].ColB := 1;

          Button[SongDescription[I]].Text[1].ColR := 1;
          Button[SongDescription[I]].Text[1].ColG := 1;
          Button[SongDescription[I]].Text[1].ColB := 1;
        end;
      end
      else
        Interaction := -1;

      Button[SongDescription[I]].Text[0].Text := SongDesc;
      Button[SongDescription[I]].Text[1].Text := TimeString;
      Button[SongDescription[I]].Draw;
    end;

    if (OrderType = 2) then
      SongDesc := CurrentSong.Title + ' - ' + CurrentSong.Artist
    else
      SongDesc := CurrentSong.Artist + ' - ' + CurrentSong.Title;
    Text[JukeboxTextActualSongDescription].Text := SongDesc;
    Text[JukeboxTextActualSongDescription].Draw;

    {
    DrawLine(Button[JukeboxSongListUp].X,
                    Button[JukeboxSongListUp].Y + Button[JukeboxSongListUp].H - 1,
                    Button[JukeboxSongListUp].W,
                    2);

    DrawLine(Button[JukeboxSongListDown].X,
                    Button[JukeboxSongListDown].Y - 1,
                    Button[JukeboxSongListDown].W,
                    2);
   }
  end
  else
    SongListVisible := false;

end;

procedure TScreenJukebox.DrawSongMenu;
begin
  if (SDL_GetTicks() - LastSongMenuTick < MAX_TIME_SONGMENU) then
  begin
    Statics[JukeboxStaticSongMenuTimeBackground].Draw;
    Statics[JukeboxStaticSongMenuTimeProgress].Draw;
    Statics[JukeboxStaticSongMenuBackground].Draw;
    Text[JukeboxTextSongMenuTimeText].Draw;
    Button[JukeboxSongMenuPlaylist].Draw;
    Button[JukeboxSongMenuOptions].Draw;
    Button[JukeboxSongMenuNext].Draw;
    Button[JukeboxSongMenuPrevious].Draw;
    Button[JukeboxSongMenuPlayPause].Draw;
    Button[JukeboxSongMenuVolumeDown].Draw;
//    Button[JukeboxSongMenuSpeaker].Draw;
    Button[JukeboxSongMenuVolumeUp].Draw;
  end
  else
    SongMenuVisible := false;
end;

end.
