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
unit UScreenRandomSong;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  Classes,
  UCommon,
  UIni,
  UMenu,
  UMusic,
  USong,
  UTexture;

type
  { Suggest a random song to sing it or to roll the dice again }
  TScreenRandomSong = class(TMenu)
    private
      SongList: array of integer; //songs of CatSongs in random order and not suggested yet, to not repeat any until all have been shown
      SongListTotal: integer; //number of songs of CatSongs when the list was filled
      Song: TSong; //the suggested song or the last one shown while the dice is rolling
      RollStep: integer; //0 when the dice has stopped
      NextStepTime: cardinal;
      PreviewPending: boolean;
      CurrentVideo: IVideo;
      VideoTime: real; //for the fade between cover and video
      DefaultCover: TTexture;
      OwnLanguages, OwnLanguagesEnglish: TUTF8StringDynArray; //names of the language of the game in the songs, the second one also with English
      SungSongs: TStringList; //only filled if its filter is enabled
      FittingSongs: integer; //number of songs that fit the filters
      CoverStatic, ArtistText, TitleText, DetailsText, CountText: integer;
      FilterButtons, FilterOnStatics, FilterOffStatics: array[TRandomSongFilter] of integer;
      SingButton, RollButton, ExitButton: integer; //interactions
      procedure ChangeFilter(Filter: TRandomSongFilter);
      procedure FillSongList();
      function FitsFilters(CheckedSong: TSong): boolean;
      function NextSong(): TSong;
      procedure Roll();
      procedure ShowSong(NewSong: TSong);
      procedure Sing();
      procedure StartPreview();
      procedure StopPreview();
      procedure UnloadCover();
      procedure UpdateFilters();
    public
      constructor Create; override;
      destructor Destroy; override;
      function Draw: boolean; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure OnHide; override;
  end;

implementation

uses
  dglOpenGL,
  Math,
  sdl2,
  StrUtils,
  SysUtils,
  UDataBase,
  UDisplay,
  UGraphic,
  ULanguage,
  USkins,
  USongs,
  UThemes,
  UTime,
  UUnicodeUtils;

const
  ROLL_STEPS = 9; //songs shown before the suggested one
  ROLL_FIRST_STEP = 45; //milliseconds, each step is slower than the previous one
  ROLL_STEP_INCREMENT = 14;
  VIDEO_FADE = 0.8; //seconds
  FILTERS_PER_ROW = 3;

constructor TScreenRandomSong.Create;
var
  Filter: TRandomSongFilter;

  function AddFilterStatic(Static: TThemeStatic; const Button: TThemeButton): integer;
  begin
    Static.X := Static.X + Button.X;
    Static.Y := Static.Y + Button.Y;
    Result := Self.AddStatic(Static);
  end;

begin
  inherited Create;

  Self.DefaultCover := UTexture.Texture.LoadTexture(USkins.Skin.GetTextureFileName('SongCover'));
  Self.DefaultCover.Shared := true; //used by all songs without cover

  Self.LoadFromTheme(UThemes.Theme.RandomSong);
  Self.CoverStatic := Self.AddStatic(UThemes.Theme.RandomSong.Cover);
  Self.ArtistText := Self.AddText(UThemes.Theme.RandomSong.TextArtist);
  Self.TitleText := Self.AddText(UThemes.Theme.RandomSong.TextTitle);
  Self.DetailsText := Self.AddText(UThemes.Theme.RandomSong.TextDetails);
  Self.AddButton(UThemes.Theme.RandomSong.ButtonSing);
  Self.SingButton := High(Self.Interactions);
  Self.AddButton(UThemes.Theme.RandomSong.ButtonRoll);
  Self.RollButton := High(Self.Interactions);
  Self.AddButton(UThemes.Theme.RandomSong.ButtonExit);
  Self.ExitButton := High(Self.Interactions);
  Self.CountText := Self.AddText(UThemes.Theme.RandomSong.TextCount);
  for Filter in TRandomSongFilter do
  begin
    Self.AddButton(UThemes.Theme.RandomSong.ButtonsFilters[Filter]);
    Self.FilterButtons[Filter] := High(Self.Interactions);
    Self.FilterOffStatics[Filter] := AddFilterStatic(UThemes.Theme.RandomSong.StaticFilterOff, UThemes.Theme.RandomSong.ButtonsFilters[Filter]);
    Self.FilterOnStatics[Filter] := AddFilterStatic(UThemes.Theme.RandomSong.StaticFilterOn, UThemes.Theme.RandomSong.ButtonsFilters[Filter]);
  end;
  Self.SungSongs := TStringList.Create();
  Self.SungSongs.Sorted := true; //to find them faster
  Self.SungSongs.Duplicates := dupIgnore;
  Randomize();
end;

destructor TScreenRandomSong.Destroy;
begin
  Self.UnloadCover();
  Self.DefaultCover.Shared := false; //only the original is unloaded
  UTexture.Texture.UnLoadTexture(Self.DefaultCover);
  Self.SungSongs.Free();
  inherited;
end;

function TScreenRandomSong.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  FirstFilter, LastFilter: integer;
begin
  Result := true;
  if not PressedDown then
    Exit;

  FirstFilter := Self.FilterButtons[Low(TRandomSongFilter)];
  LastFilter := Self.FilterButtons[High(TRandomSongFilter)];

  case PressedKey of
    SDLK_ESCAPE, SDLK_BACKSPACE:
      Self.FadeTo(@UGraphic.ScreenMain, UMusic.SoundLib.Back);
    SDLK_RETURN:
      if Self.Interaction = Self.SingButton then
        Self.Sing()
      else if Self.Interaction = Self.RollButton then
        Self.Roll()
      else if Self.Interaction = Self.ExitButton then
        Self.FadeTo(@UGraphic.ScreenMain, UMusic.SoundLib.Back)
      else
        Self.ChangeFilter(TRandomSongFilter(Self.Interaction - FirstFilter));
    SDLK_SPACE, SDLK_R, SDLK_F4: //F4 is also the random song of the song selection
      Self.Roll();
    SDLK_RIGHT:
      Self.InteractNext();
    SDLK_LEFT:
      Self.InteractPrev();
    SDLK_DOWN: //rows: exit, sing and roll, two rows of filters
      if Self.Interaction = Self.ExitButton then
        Self.Interaction := Self.RollButton
      else if Self.Interaction < FirstFilter then
        Self.Interaction := FirstFilter + IfThen(Self.Interaction = Self.RollButton, FILTERS_PER_ROW - 1)
      else if Self.Interaction + FILTERS_PER_ROW <= LastFilter then
        Self.Interaction := Self.Interaction + FILTERS_PER_ROW
      else
        Self.Interaction := Self.ExitButton;
    SDLK_UP:
      if Self.Interaction = Self.ExitButton then
        Self.Interaction := LastFilter
      else if Self.Interaction < FirstFilter then
        Self.Interaction := Self.ExitButton
      else if Self.Interaction - FILTERS_PER_ROW >= FirstFilter then
        Self.Interaction := Self.Interaction - FILTERS_PER_ROW
      else
        Self.Interaction := IfThen(Self.Interaction = FirstFilter, Self.SingButton, Self.RollButton);
  end;
end;

procedure TScreenRandomSong.OnShow;
begin
  inherited;
  UMusic.SoundLib.PauseBgMusic();
  UGraphic.ScreenSong.PrepareSing();
  UGraphic.ScreenSong.RefreshSongs();
  Self.CurrentVideo := nil;
  Self.UpdateFilters();
  if //keep the song after choose players or microphones to sing it
    Assigned(Self.Song)
    and (Self.RollStep = 0)
    and ((UDisplay.Display.CurrentScreen = @UGraphic.ScreenOptionsPlayers) or (UDisplay.Display.CurrentScreen = @UGraphic.ScreenPlayerSelector))
  then
    Self.PreviewPending := true
  else
  begin
    Self.Interaction := Self.SingButton;
    Self.Roll();
  end;
end;

procedure TScreenRandomSong.OnHide;
begin
  Self.StopPreview();
  UMusic.AudioPlayback.SetVolume(1.0);
end;

{ Switch a filter and choose another song if the current one doesn't fit now }
procedure TScreenRandomSong.ChangeFilter(Filter: TRandomSongFilter);
begin
  UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Option);
  UIni.Ini.RandomSongFilters[Filter] := (UIni.Ini.RandomSongFilters[Filter] + 1)
    mod IfThen(Filter = rsfNoOld, Length(UIni.IRandomSongYears), 2);
  UIni.Ini.SaveRandomSongFilters();
  Self.UpdateFilters();
  SetLength(Self.SongList, 0);
  if (Self.FittingSongs > 0) and (not Assigned(Self.Song) or not Self.FitsFilters(Self.Song)) then
    Self.Roll();
end;

{ Refresh the buttons of the filters and the number of songs that fit them }
procedure TScreenRandomSong.UpdateFilters();
const
  TEXTS: array[TRandomSongFilter] of string = ('NO_DUETS', 'NO_RAP', 'NO_OLD', 'NO_LANGUAGE', 'LANGUAGE_ENGLISH', 'NOT_SUNG');
var
  Filter: TRandomSongFilter;
  Enabled: boolean;
  I, Total: integer;
  FilterText, LanguageName, Names: UTF8String;
begin
  LanguageName := ULanguage.Language.Translate('LANGUAGE');
  Names := LanguageName + ',' + ULanguage.Language.Translate('LANGUAGE_SONG_NAMES');
  Self.OwnLanguages := UCommon.SplitUTF8String(Names, [',']);
  Self.OwnLanguagesEnglish := UCommon.SplitUTF8String(Names + ',English,Englisch,Unknown', [',']);

  for Filter in TRandomSongFilter do
  begin
    Enabled := UIni.Ini.RandomSongFilters[Filter] > 0;
    Self.Statics[Self.FilterOnStatics[Filter]].Visible := Enabled;
    Self.Statics[Self.FilterOffStatics[Filter]].Visible := not Enabled;
    if Enabled and (Filter = rsfNoOld) then
      FilterText := Format(
        ULanguage.Language.Translate('SING_RANDOM_SONG_MIN_YEAR'),
        [UIni.IRandomSongYears[UIni.Ini.RandomSongFilters[Filter]]]
      )
    else if (Filter = rsfOwnLanguageEnglish) and (ULanguage.Language.Translate('LANGUAGE_ISO_CODE') = 'en') then
      FilterText := ULanguage.Language.Translate('SING_RANDOM_SONG_ONLY_ENGLISH')
    else
      FilterText := ULanguage.Language.Translate('SING_RANDOM_SONG_' + TEXTS[Filter]);

    I := Pos('%s', FilterText);
    if I > 0 then //Format would lose the characters of other alphabets
      FilterText := Copy(FilterText, 1, I - 1) + LanguageName + Copy(FilterText, I + 2, Length(FilterText));
    Self.Button[Self.FilterButtons[Filter]].Text[0].Text := FilterText;
  end;

  if UIni.Ini.RandomSongFilters[rsfNotSung] > 0 then
    UDataBase.DataBase.ReadSungSongs(Self.SungSongs);

  Total := 0;
  Self.FittingSongs := 0;
  for I := 0 to High(USongs.CatSongs.Song) do
    if not USongs.CatSongs.Song[I].Main then
    begin
      Inc(Total);
      if Self.FitsFilters(USongs.CatSongs.Song[I]) then
        Inc(Self.FittingSongs);
    end;
  Self.Text[Self.CountText].Text := Format(ULanguage.Language.Translate('SING_RANDOM_SONG_COUNT'), [Self.FittingSongs, Total]);
end;

{ Songs without year or language always fit their filters }
function TScreenRandomSong.FitsFilters(CheckedSong: TSong): boolean;
var
  Filter: TRandomSongFilter;
begin
  Result := true;
  for Filter in TRandomSongFilter do
    if Result and (UIni.Ini.RandomSongFilters[Filter] > 0) then
      case Filter of
        rsfNoDuets: Result := not CheckedSong.isDuet;
        rsfNoRap: Result := not CheckedSong.IsRapSong();
        rsfNoOld: Result := (CheckedSong.Year = 0) or (CheckedSong.Year >= UIni.IRandomSongYears[UIni.Ini.RandomSongFilters[Filter]]);
        rsfNoOwnLanguage: Result := not CheckedSong.HasLanguage(Self.OwnLanguages, false);
        rsfOwnLanguageEnglish: Result := CheckedSong.HasLanguage(Self.OwnLanguagesEnglish, true);
        rsfNotSung: Result := Self.SungSongs.IndexOf(CheckedSong.Artist + #9 + CheckedSong.Title) = -1;
      end;
end;

{ Shuffle all songs that fit the filters }
procedure TScreenRandomSong.FillSongList();
var
  I, J, Current, Total: integer;
begin
  Self.SongListTotal := Length(USongs.CatSongs.Song);
  SetLength(Self.SongList, Self.SongListTotal);
  Total := 0;
  for I := 0 to High(USongs.CatSongs.Song) do
    if not USongs.CatSongs.Song[I].Main and Self.FitsFilters(USongs.CatSongs.Song[I]) then //categories are not songs
    begin
      Self.SongList[Total] := I;
      Inc(Total);
    end;

  SetLength(Self.SongList, Total);
  for I := Total - 1 downto 1 do
  begin
    J := Random(I + 1);
    Current := Self.SongList[I];
    Self.SongList[I] := Self.SongList[J];
    Self.SongList[J] := Current;
  end;
end;

{ Take the next suggestion of the shuffled list, nil if there are no songs }
function TScreenRandomSong.NextSong(): TSong;
var
  Attempts: integer;
begin
  Result := nil;
  if Self.SongListTotal <> Length(USongs.CatSongs.Song) then //the songs are different now
    SetLength(Self.SongList, 0);

  for Attempts := 1 to 2 do //the second one is only needed if the list finishes
  begin
    if Length(Self.SongList) = 0 then
      Self.FillSongList();

    while (Result = nil) and (Length(Self.SongList) > 0) do
    begin
      Result := USongs.CatSongs.Song[Self.SongList[High(Self.SongList)]];
      SetLength(Self.SongList, High(Self.SongList));
      if Result.Main or not Self.FitsFilters(Result) then //possible if the songs were sorted again or it has been sung
        Result := nil;
    end;
    if Assigned(Result) then
      Exit;
  end;
end;

procedure TScreenRandomSong.Roll();
begin
  if Self.RollStep > 0 then
    Exit;

  Self.StopPreview();
  if (Length(Self.SongList) = 0) or (Self.SongListTotal <> Length(USongs.CatSongs.Song)) then
    Self.FillSongList();

  Self.RollStep := ROLL_STEPS;
  Self.NextStepTime := 0;
end;

procedure TScreenRandomSong.UnloadCover();
begin
  with Self.Statics[Self.CoverStatic] do
    if Texture.TexNum <> Self.DefaultCover.TexNum then
      UTexture.Texture.UnLoadTexture(Texture);
end;

{ Show the info of a song and its cover centered in the theme area with its real aspect ratio }
procedure TScreenRandomSong.ShowSong(NewSong: TSong);
var
  Details: UTF8String;
  NewTexture: TTexture;
  Ratio: real;
  TexWidth, TexHeight: GLint;
begin
  Self.Song := NewSong;
  Self.Text[Self.ArtistText].Text := NewSong.Artist;
  Self.Text[Self.TitleText].Text := NewSong.Title;
  Details := '';
  if NewSong.Year <> 0 then
    Details := IntToStr(NewSong.Year);
  if (NewSong.Language <> '') and (NewSong.Language <> 'Unknown') then
    Details += IfThen(Details <> '', ' · ', '') + NewSong.Language;
  if (NewSong.Genre <> '') and (NewSong.Genre <> 'Unknown') then
    Details += IfThen(Details <> '', ' · ', '') + NewSong.Genre;
  Self.Text[Self.DetailsText].Text := Details;

  NewTexture := UTexture.Texture.LoadTexture(NewSong.Path.Append(NewSong.Cover));
  if NewTexture.TexNum = 0 then
    NewTexture := Self.DefaultCover;

  Self.UnloadCover();
  glBindTexture(GL_TEXTURE_2D, NewTexture.TexNum);
  glGetTexLevelParameteriv(GL_TEXTURE_2D, 0, GL_TEXTURE_WIDTH, @TexWidth);
  glGetTexLevelParameteriv(GL_TEXTURE_2D, 0, GL_TEXTURE_HEIGHT, @TexHeight);
  Ratio := ((TexWidth * NewTexture.TexW) / Max(1, TexHeight * NewTexture.TexH)) //image ratio
    * ((4 / 3) / (UGraphic.ScreenW / (UGraphic.Screens * UGraphic.ScreenH))); //4/3 is the ratio of the theme coordinates
  with UThemes.Theme.RandomSong.Cover do
  begin
    NewTexture.W := Min(W, H * Ratio);
    NewTexture.H := NewTexture.W / Ratio;
    NewTexture.X := X + (W - NewTexture.W) / 2;
    NewTexture.Y := Y + (H - NewTexture.H) / 2;
    NewTexture.Z := Z;
    NewTexture.Alpha := 1;
  end;
  Self.Statics[Self.CoverStatic].Texture := NewTexture;
end;

procedure TScreenRandomSong.Sing();
begin
  if (Self.RollStep > 0) or not Assigned(Self.Song) then
    Exit;

  Self.StopPreview();
  if not UGraphic.ScreenSong.SelectSong(Self.Song) then //not available now, by example a duet with only one player
  begin
    Self.Roll();
    Exit;
  end;

  UGraphic.ScreenSong.ReturnScreen := @UGraphic.ScreenRandomSong;
  if UIni.Ini.OnSongClick = 1 then
    UGraphic.ScreenSong.SelectPlayers()
  else
    UGraphic.ScreenSong.StartSong();
end;

procedure TScreenRandomSong.StartPreview();
begin
  Self.PreviewPending := false;
  if (UIni.Ini.SongVolume = 0) or not UGraphic.ScreenSong.PlayPreview(Self.Song) then
    Exit;

  if (UIni.Ini.VideoPreview = 1) and Self.Song.Video.IsSet() then
  begin
    Self.CurrentVideo := UMusic.VideoPlayback.Open(Self.Song.Path.Append(Self.Song.Video));
    if Assigned(Self.CurrentVideo) then
      with UThemes.Theme.RandomSong.Cover do
      begin
        Self.VideoTime := 0;
        Self.CurrentVideo.Height := H;
        Self.CurrentVideo.Width := W;
        Self.CurrentVideo.SetScreenPosition(X, Y, Z);
        Self.CurrentVideo.SetScreen(UGraphic.ScreenAct);
        Self.CurrentVideo.AspectCorrection := UMusic.acoCrop;
        Self.CurrentVideo.Alpha := 0;
        Self.CurrentVideo.Position := Self.Song.VideoGAP + UMusic.AudioPlayback.Position;
        Self.CurrentVideo.Play();
      end;
  end;
end;

procedure TScreenRandomSong.StopPreview();
begin
  Self.PreviewPending := false;
  UMusic.AudioPlayback.Stop();
  if Assigned(Self.CurrentVideo) then
  begin
    Self.CurrentVideo.Stop();
    Self.CurrentVideo := nil;
  end;
  Self.Statics[Self.CoverStatic].Texture.Alpha := 1;
end;

function TScreenRandomSong.Draw: boolean;
var
  NewSong: TSong;
  Visible: boolean;
begin
  if (UDisplay.Display.CurrentScreen = @UGraphic.ScreenRandomSong) and not Assigned(UDisplay.Display.NextScreen) then //wait until the fade ends
    if (Self.RollStep > 0) and (UGraphic.ScreenAct = 1) and (SDL_GetTicks() >= Self.NextStepTime) then
    begin
      Dec(Self.RollStep);
      if Self.FittingSongs = 0 then
        Self.RollStep := 0;

      NewSong := nil;
      if Self.RollStep = 0 then
        NewSong := Self.NextSong()
      else if Length(Self.SongList) > 0 then //any song, without removing it from the list
        NewSong := USongs.CatSongs.Song[Self.SongList[Random(Length(Self.SongList))]]
      else //the filters have been changed while the dice was rolling
        Self.FillSongList();

      if Assigned(NewSong) then
      begin
        if not NewSong.Main then
          Self.ShowSong(NewSong);
      end
      else if (Self.RollStep = 0) and (Length(USongs.CatSongs.Song) > 0) then
        UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_RANDOM_SONG_NO_MATCH'))
      else if Self.RollStep = 0 then //there are no songs with the current options
      begin
        UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('ERROR_NO_SONGS'));
        Self.FadeTo(@UGraphic.ScreenMain);
      end;

      Self.NextStepTime := SDL_GetTicks() + ROLL_FIRST_STEP + (ROLL_STEPS - Self.RollStep) * ROLL_STEP_INCREMENT;
      Self.PreviewPending := (Self.RollStep = 0) and Assigned(NewSong);
    end
    else if Self.PreviewPending and (Self.RollStep = 0) and (SDL_GetTicks() >= Self.NextStepTime) then
      Self.StartPreview();

  Visible := Assigned(Self.Song);
  Self.Statics[Self.CoverStatic].Visible := Visible;
  Self.Text[Self.DetailsText].Visible := Self.RollStep = 0;
  if Assigned(Self.CurrentVideo) then
  begin
    if UGraphic.ScreenAct = 1 then
    begin
      Self.VideoTime += UTime.TimeSkip;
      Self.CurrentVideo.GetFrame(Self.Song.VideoGAP + UMusic.AudioPlayback.Position);
    end;
    Self.CurrentVideo.Alpha := Min(1, Self.VideoTime / VIDEO_FADE);
    Self.Statics[Self.CoverStatic].Texture.Alpha := 1 - Self.CurrentVideo.Alpha;
  end;

  Result := inherited Draw;
  if Assigned(Self.CurrentVideo) then
    Self.CurrentVideo.Draw();
end;

end.
