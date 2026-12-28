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
  SysUtils,
  UIni,
  UMenu,
  UMusic,
  USong,
  UTexture;

type
  TRandomSongOption = record
    Value: UTF8String; //to save it in the options
    Text: UTF8String;
    Songs: integer; //number of songs that fit it and the other filters
  end;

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
      SungSongs: TStringList;
      FittingSongs: integer; //number of songs that fit the filters
      CoverStatic, ArtistText, TitleText, DetailsText, CountText: integer;
      FilterButtons, FilterOnStatics, FilterOffStatics: array[TRandomSongFilter] of integer;
      SingButton, RollButton, ExitButton: integer; //interactions
      ListVisible: boolean; //list with the options of a filter
      ListFilter: TRandomSongFilter;
      ListTop: integer; //first option shown
      ListSearch: UTF8String;
      Options: array of TRandomSongOption; //all options of the filter
      FoundOptions: array of integer; //options that fit the search
      OptionButton: integer; //interaction of the first option, the others are the next ones
      SearchText, PositionText: integer;
      procedure AddOption(const Songs: array of TSong; const Value: UTF8String; OnlyWithSongs: boolean = false);
      procedure AddSortedOptions(const Songs: array of TSong; Values: TStrings);
      procedure ChooseOption(Index: integer);
      procedure CloseList();
      procedure FillSongList();
      function FitsFilter(CheckedSong: TSong; Filter: TRandomSongFilter; const Value: UTF8String): boolean;
      function FitsFilters(CheckedSong: TSong): boolean;
      function GetFilterText(Filter: TRandomSongFilter; const Value: UTF8String): UTF8String;
      function GetLanguages(const Name: string): TStringArray;
      procedure GetYears(const Value: string; out First, Last: integer);
      function NextSong(): TSong;
      procedure OpenList(Filter: TRandomSongFilter);
      procedure ParseListInput(PressedKey: cardinal; CharCode: UCS4Char);
      procedure Roll();
      procedure SearchOptions(const Search: UTF8String);
      procedure SelectOption(Index: integer);
      procedure SetListVisible(Visible: boolean);
      procedure ShowOptions();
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
      function ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean; override;
      procedure OnShow; override;
      procedure OnHide; override;
  end;

implementation

uses
  dglOpenGL,
  Math,
  sdl2,
  StrUtils,
  TextGL,
  UCommon,
  UDataBase,
  UDisplay,
  UGraphic,
  ULanguage,
  UMenuText,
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
  LIST_ROWS = 9;
  LIST_ROW_SPACING = 4;
  HELP_TEXT = 1; //index of the theme text with the help of the space bar

{ Cut a text if it is too long for the space }
procedure SetShortText(TextControl: TText; Value: UTF8String; Width: real);
var
  I: integer;
begin
  TextGL.SetFontStyle(TextControl.Style);
  TextGL.SetFontSize(TextControl.Size);
  if TextGL.glTextWidth(Value) > Width then
  begin
    I := LengthUTF8(Value);
    while (I > 0) and (TextGL.glTextWidth(UTF8Copy(Value, 1, I) + '...') > Width) do
      Dec(I);
    Value := UTF8Copy(Value, 1, I) + '...';
  end;
  TextControl.Text := Value;
end;

constructor TScreenRandomSong.Create;
var
  Filter: TRandomSongFilter;
  I: integer;
  OptionTheme: TThemeButton;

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
  Self.SearchText := Self.AddText(UThemes.Theme.RandomSong.TextSearch);
  Self.PositionText := Self.AddText(UThemes.Theme.RandomSong.TextPosition);
  OptionTheme := UThemes.Theme.RandomSong.ButtonOption;
  for I := 1 to LIST_ROWS do
  begin
    Self.AddButton(OptionTheme);
    OptionTheme.Y := OptionTheme.Y + OptionTheme.H + LIST_ROW_SPACING;
  end;
  Self.OptionButton := Length(Self.Interactions) - LIST_ROWS;
  Self.SetListVisible(false);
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

  if Self.ListVisible then
  begin
    Self.ParseListInput(PressedKey, CharCode);
    Exit;
  end;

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
        Self.OpenList(TRandomSongFilter(Self.Interaction - FirstFilter));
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

{ Keys while the list of a filter is open }
procedure TScreenRandomSong.ParseListInput(PressedKey: cardinal; CharCode: UCS4Char);
var
  Index: integer;
begin
  Index := -1;
  if Self.Interaction >= Self.OptionButton then //the mouse could be over a filter
    Index := Self.ListTop + Self.Interaction - Self.OptionButton;

  case PressedKey of
    SDLK_ESCAPE:
      Self.CloseList();
    SDLK_BACKSPACE:
      if Self.ListSearch = '' then
        Self.CloseList()
      else
        Self.SearchOptions(UTF8Copy(Self.ListSearch, 1, LengthUTF8(Self.ListSearch) - 1));
    SDLK_RETURN:
      if Index > -1 then
        Self.ChooseOption(Index)
      else if Self.Interaction = Self.FilterButtons[Self.ListFilter] then
        Self.CloseList()
      else
        Self.OpenList(TRandomSongFilter(Self.Interaction - Self.FilterButtons[Low(TRandomSongFilter)]));
    SDLK_DOWN:
      Self.SelectOption(IfThen(Index < High(Self.FoundOptions), Index + 1));
    SDLK_UP:
      Self.SelectOption(IfThen(Index > 0, Index - 1, High(Self.FoundOptions)));
    SDLK_PAGEDOWN:
      Self.SelectOption(Index + LIST_ROWS);
    SDLK_PAGEUP:
      Self.SelectOption(Max(0, Index - LIST_ROWS));
    SDLK_HOME:
      Self.SelectOption(0);
    SDLK_END:
      Self.SelectOption(High(Self.FoundOptions));
    else
      if UUnicodeUtils.IsPrintableChar(CharCode) and ((CharCode <> Ord(' ')) or (Self.ListSearch <> '')) and (LengthUTF8(Self.ListSearch) < 25) then
        Self.SearchOptions(Self.ListSearch + UUnicodeUtils.UCS4ToUTF8String(CharCode));
  end;
end;

{ Scroll the list with the wheel }
function TScreenRandomSong.ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean;
begin
  if Self.ListVisible and BtnDown and ((MouseButton = SDL_BUTTON_WHEELDOWN) or (MouseButton = SDL_BUTTON_WHEELUP)) then
  begin
    Self.ListTop := Max(0, Min(Self.ListTop + IfThen(MouseButton = SDL_BUTTON_WHEELDOWN, 3, -3), Length(Self.FoundOptions) - LIST_ROWS));
    Self.ShowOptions();
    Result := true;
  end
  else
    Result := inherited ParseMouse(MouseButton, BtnDown, X, Y);
end;

procedure TScreenRandomSong.OnShow;
begin
  inherited;
  UMusic.SoundLib.PauseBgMusic();
  UGraphic.ScreenSong.PrepareSing();
  UGraphic.ScreenSong.RefreshSongs();
  Self.CurrentVideo := nil;
  Self.SetListVisible(false);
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

{ Open the list with the options of a filter. The number of songs of each one considers the other filters }
procedure TScreenRandomSong.OpenList(Filter: TRandomSongFilter);
var
  CheckedSong: TSong;
  I, J, Decade, FirstYear, LastYear: integer;
  Key, Own, Part, SavedValue: string;
  Keys: array of string;
  Names: TStringList;
  Songs: array of TSong;
begin
  UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Option);
  SavedValue := UIni.Ini.RandomSongFilters[Filter];
  UIni.Ini.RandomSongFilters[Filter] := '';
  I := 0;
  SetLength(Songs, Length(USongs.CatSongs.Song));
  for CheckedSong in USongs.CatSongs.Song do
    if not CheckedSong.Main and Self.FitsFilters(CheckedSong) then
    begin
      Songs[I] := CheckedSong;
      Inc(I);
    end;
  SetLength(Songs, I);
  UIni.Ini.RandomSongFilters[Filter] := SavedValue;

  Self.ListFilter := Filter;
  SetLength(Self.Options, 0);
  Self.AddOption(Songs, '');
  Names := TStringList.Create();
  Names.Sorted := true;
  Names.Duplicates := dupIgnore;
  case Filter of
    rsfDuets:
    begin
      Self.AddOption(Songs, '!Duets');
      Self.AddOption(Songs, 'Duets');
    end;
    rsfGenre:
    begin
      Self.AddOption(Songs, '!Rap');
      Self.AddOption(Songs, 'Rap');
      for CheckedSong in Songs do
        for Part in string(CheckedSong.Genre).Split(USong.GENRE_SEPARATORS) do
          if (Trim(Part) <> '') and not AnsiMatchText(Trim(Part), ['Unknown', 'Rap']) then
            Names.Add(Trim(Part));
      Self.AddSortedOptions(Songs, Names);
    end;
    rsfYears:
    begin
      for Part in TStringArray.Create('1980-', '1990-', '2000-', '2010-', '-1979', '-1999') do
        Self.AddOption(Songs, Part);
      FirstYear := MaxInt;
      LastYear := 0;
      for CheckedSong in Songs do
        if CheckedSong.Year > 0 then
        begin
          FirstYear := Min(FirstYear, CheckedSong.Year);
          LastYear := Max(LastYear, CheckedSong.Year);
        end;
      for Decade := FirstYear div 10 to LastYear div 10 do
        Self.AddOption(Songs, Format('%d-%d', [Decade * 10, Decade * 10 + 9]), true);
    end;
    rsfLanguage:
    begin
      Own := Self.GetLanguages('')[0];
      Self.AddOption(Songs, '!' + Own);
      Self.AddOption(Songs, Own);
      if Own <> 'English' then
      begin
        Self.AddOption(Songs, Own + '+English');
        Self.AddOption(Songs, 'English');
        Self.AddOption(Songs, '!English');
      end;
      for CheckedSong in Songs do
        if not CheckedSong.HasLanguage(Concat(Self.GetLanguages(''), TStringArray.Create('English', 'Unknown')), true) then
          for Part in string(CheckedSong.Language).Split([',', ';', '/', '&', '(']) do
            if not AnsiMatchText(Trim(Part), Concat(Self.GetLanguages(''), TStringArray.Create('', 'English', 'Unknown'))) then
              Names.Add(Trim(Part));
      Self.AddSortedOptions(Songs, Names);
    end;
    rsfArtist:
    begin
      SetLength(Keys, Length(Songs)); //there are too many artists to use the filter for each one
      for I := 0 to High(Songs) do
      begin
        Names.Add(Trim(Songs[I].Artist));
        Keys[I] := USong.GetArtistKey(Songs[I].Artist);
      end;
      SetLength(Self.Options, Names.Count + 1);
      for I := 1 to Names.Count do
      begin
        Self.Options[I].Value := Names[I - 1];
        Self.Options[I].Text := Names[I - 1];
        Self.Options[I].Songs := 0;
        Key := USong.GetArtistKey(Names[I - 1]);
        for J := 0 to High(Keys) do
          if Pos(Key, Keys[J]) > 0 then
            Inc(Self.Options[I].Songs);
      end;
    end;
    rsfSung:
    begin
      Self.AddOption(Songs, '!Sung');
      Self.AddOption(Songs, 'Sung');
    end;
  end;
  Names.Free();

  Self.SetListVisible(true);
  Self.SearchOptions('');
  for I := 0 to High(Self.Options) do
    if Self.Options[I].Value = SavedValue then
      Self.SelectOption(I);
end;

procedure TScreenRandomSong.AddOption(const Songs: array of TSong; const Value: UTF8String; OnlyWithSongs: boolean = false);
var
  I, Total: integer;
begin
  Total := 0;
  for I := 0 to High(Songs) do
    if Self.FitsFilter(Songs[I], Self.ListFilter, Value) then
      Inc(Total);

  if OnlyWithSongs and (Total = 0) then
    Exit;

  SetLength(Self.Options, Length(Self.Options) + 1);
  Self.Options[High(Self.Options)].Value := Value;
  Self.Options[High(Self.Options)].Text := Self.GetFilterText(Self.ListFilter, Value);
  Self.Options[High(Self.Options)].Songs := Total;
end;

{ Add only the options with songs, first the ones with more songs }
procedure TScreenRandomSong.AddSortedOptions(const Songs: array of TSong; Values: TStrings);
var
  First, I, J: integer;
  Option: TRandomSongOption;
  Value: string;
begin
  First := Length(Self.Options);
  for Value in Values do
    Self.AddOption(Songs, Value, true);

  for I := First + 1 to High(Self.Options) do
  begin
    Option := Self.Options[I];
    J := I - 1;
    while (J >= First) and (Self.Options[J].Songs < Option.Songs) do
    begin
      Self.Options[J + 1] := Self.Options[J];
      Dec(J);
    end;
    Self.Options[J + 1] := Option;
  end;
end;

{ Show only the options that contain the text, first the ones that start with it }
procedure TScreenRandomSong.SearchOptions(const Search: UTF8String);
var
  I, Step, Total: integer;
  Starts: boolean;
begin
  Self.ListSearch := Search;
  SetLength(Self.FoundOptions, Length(Self.Options));
  Total := 0;
  for Step := 1 to 2 do
    for I := 0 to High(Self.Options) do
    begin
      Starts := (Search = '') or UTF8StartsText(Search, Self.Options[I].Value) or UTF8StartsText(Search, Self.Options[I].Text);
      if ((Step = 1) and Starts) or ((Step = 2) and not Starts and UTF8ContainsText(Self.Options[I].Text, Search)) then
      begin
        Self.FoundOptions[Total] := I;
        Inc(Total);
      end;
    end;
  SetLength(Self.FoundOptions, Total);
  Self.ListTop := 0;
  Self.SelectOption(0);
end;

{ Select an option of the list and scroll to it if it is needed }
procedure TScreenRandomSong.SelectOption(Index: integer);
begin
  Index := Min(Index, High(Self.FoundOptions));
  Self.ListTop := Max(Min(Self.ListTop, Index), Index - LIST_ROWS + 1);
  Self.ListTop := Max(0, Self.ListTop);
  Self.ShowOptions();
  Self.Interaction := IfThen(Index < 0, Self.FilterButtons[Self.ListFilter], Self.OptionButton + Index - Self.ListTop);
end;

{ Refresh the visible part of the list }
procedure TScreenRandomSong.ShowOptions();
var
  I: integer;
begin
  for I := 0 to LIST_ROWS - 1 do
    with Self.Button[Self.OptionButton + I] do
    begin
      Visible := Self.ListTop + I <= High(Self.FoundOptions);
      if Visible then
      begin
        Text[1].Text := IntToStr(Self.Options[Self.FoundOptions[Self.ListTop + I]].Songs);
        SetShortText(Text[0], Self.Options[Self.FoundOptions[Self.ListTop + I]].Text, Text[1].X - Text[0].X - 50);
      end;
    end;

  Self.Text[Self.SearchText].Text := IfThen(Self.ListSearch = '', ULanguage.Language.Translate('SING_RANDOM_SONG_SEARCH'), Self.ListSearch);
  Self.Text[Self.SearchText].Visible := (Self.ListSearch <> '') or (Length(Self.Options) > LIST_ROWS);
  Self.Text[Self.PositionText].Text := Format(
    '%d - %d / %d',
    [Min(Self.ListTop + 1, Length(Self.FoundOptions)), Min(Self.ListTop + LIST_ROWS, Length(Self.FoundOptions)), Length(Self.FoundOptions)]
  );
  Self.Text[Self.PositionText].Visible := Self.Text[Self.SearchText].Visible;
end;

{ Change between the song and the list with the options of a filter, both are in the same place }
procedure TScreenRandomSong.SetListVisible(Visible: boolean);
var
  I: integer;
begin
  Self.ListVisible := Visible;
  for I := 0 to LIST_ROWS - 1 do
    Self.Button[Self.OptionButton + I].Visible := Visible;
  Self.Text[Self.SearchText].Visible := Visible;
  Self.Text[Self.PositionText].Visible := Visible;
  Self.Text[HELP_TEXT].Visible := not Visible;
  Self.Text[Self.ArtistText].Visible := not Visible;
  Self.Text[Self.TitleText].Visible := not Visible;
  Self.Text[Self.CountText].Visible := not Visible;
  Self.Button[Self.SingButton].Visible := not Visible;
  Self.Button[Self.RollButton].Visible := not Visible;
  Self.Button[Self.ExitButton].Visible := not Visible;
end;

procedure TScreenRandomSong.CloseList();
begin
  UMusic.AudioPlayback.PlaySound(UMusic.SoundLib.Back);
  Self.SetListVisible(false);
  Self.Interaction := Self.FilterButtons[Self.ListFilter];
end;

{ Save the option of the filter and roll again if the current song doesn't fit it }
procedure TScreenRandomSong.ChooseOption(Index: integer);
begin
  if Self.Options[Self.FoundOptions[Index]].Songs = 0 then
  begin
    UGraphic.ScreenPopupError.ShowPopup(ULanguage.Language.Translate('SING_RANDOM_SONG_NO_MATCH'));
    Exit;
  end;

  UIni.Ini.RandomSongFilters[Self.ListFilter] := Self.Options[Self.FoundOptions[Index]].Value;
  UIni.Ini.SaveRandomSongFilters();
  Self.CloseList();
  Self.UpdateFilters();
  SetLength(Self.SongList, 0);
  if (Self.FittingSongs > 0) and (not Assigned(Self.Song) or not Self.FitsFilters(Self.Song)) then
    Self.Roll();
end;

{ Refresh the buttons of the filters and the number of songs that fit them }
procedure TScreenRandomSong.UpdateFilters();
var
  Filter: TRandomSongFilter;
  I, Total: integer;
begin
  for Filter in TRandomSongFilter do
  begin
    Self.Statics[Self.FilterOnStatics[Filter]].Visible := UIni.Ini.RandomSongFilters[Filter] <> '';
    Self.Statics[Self.FilterOffStatics[Filter]].Visible := UIni.Ini.RandomSongFilters[Filter] = '';
    with Self.Button[Self.FilterButtons[Filter]] do
      SetShortText(Text[0], Self.GetFilterText(Filter, UIni.Ini.RandomSongFilters[Filter]), X + W - Text[0].X - 8);
  end;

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

function TScreenRandomSong.GetFilterText(Filter: TRandomSongFilter; const Value: UTF8String): UTF8String;
const
  ALL_TEXTS: array[TRandomSongFilter] of string = ('ALL_DUETS', 'ALL_GENRE', 'ALL_YEARS', 'ALL_LANGUAGE', 'ALL_ARTIST', 'ALL_SUNG');

  function Translate(const Id: string): string;
  begin
    Result := ULanguage.Language.Translate('SING_RANDOM_SONG_' + Id);
  end;

  function GetLanguageName(const Name: string): string;
  begin
    if Name = Self.GetLanguages('')[0] then
      Result := ULanguage.Language.Translate('LANGUAGE')
    else
      Result := IfThen(Name = 'English', Translate('ENGLISH'), Name);
  end;

var
  First, Last: integer;
  Names, Part: string;
begin
  if Value = '' then
    Exit(Translate(ALL_TEXTS[Filter]));

  Result := '';
  case Filter of
    rsfDuets:
      Result := Translate(IfThen(Value[1] = '!', 'NO_DUETS', 'ONLY_DUETS'));
    rsfGenre:
      if Value = '!Rap' then
        Result := Translate('NO_RAP')
      else
        Result := Format(Translate('ONLY'), [Value]);
    rsfYears:
    begin
      Self.GetYears(Value, First, Last);
      if Last = MaxInt then
        Result := Format(Translate('MIN_YEAR'), [First])
      else if First = 0 then
        Result := Format(Translate('BEFORE_YEAR'), [Last + 1])
      else
        Result := Format(Translate('DECADE'), [First]);
    end;
    rsfLanguage:
      if Value[1] = '!' then
        Result := Format(Translate('NO_LANGUAGE'), [GetLanguageName(Copy(Value, 2, Length(Value)))])
      else
      begin
        Names := '';
        for Part in string(Value).Split(['+']) do
          Names += IfThen(Names <> '', '/') + GetLanguageName(Part);
        Result := Format(Translate('ONLY'), [Names]);
      end;
    rsfArtist:
      Result := Format(Translate('ONLY'), [Value]);
    rsfSung:
      Result := Translate(IfThen(Value[1] = '!', 'NOT_SUNG', 'ONLY_SUNG'));
  end;
end;

{ Return all the names of a language in the songs, without name returns the ones of the language of the game }
function TScreenRandomSong.GetLanguages(const Name: string): TStringArray;
var
  I: integer;
begin
  Result := string(ULanguage.Language.Translate('LANGUAGE_SONG_NAMES') + ',' + ULanguage.Language.Translate('LANGUAGE')).Split([',']);
  for I := 0 to High(Result) do
    Result[I] := Trim(Result[I]);

  if (Name <> '') and (Name <> Result[0]) then
    if Name = 'English' then
      Result := TStringArray.Create(Name, 'Englisch')
    else
      Result := TStringArray.Create(Name);
end;

{ Range of years of a filter, by example 1990-1999, 2000- or -1979 }
procedure TScreenRandomSong.GetYears(const Value: string; out First, Last: integer);
var
  I: integer;
begin
  I := Pos('-', Value);
  First := StrToIntDef(Copy(Value, 1, I - 1), 0);
  Last := StrToIntDef(Copy(Value, I + 1, Length(Value)), MaxInt);
end;

{ Values: !X without songs of X and X only with songs of X. The languages could be joined with + }
function TScreenRandomSong.FitsFilter(CheckedSong: TSong; Filter: TRandomSongFilter; const Value: UTF8String): boolean;
var
  First, Last: integer;
  Languages: TStringArray;
  Part: string;
begin
  Result := true;
  if Value <> '' then
    case Filter of
      rsfDuets:
        Result := CheckedSong.isDuet = (Value[1] <> '!');
      rsfGenre:
        if AnsiMatchStr(Value, ['Rap', '!Rap']) then
          Result := CheckedSong.IsRapSong() = (Value[1] <> '!')
        else
          Result := CheckedSong.HasGenre(Value);
      rsfYears:
      begin
        Self.GetYears(Value, First, Last);
        Result := (CheckedSong.Year >= First) and (CheckedSong.Year <= Last) and (CheckedSong.Year > 0)
          or (CheckedSong.Year = 0) and (Last = MaxInt); //songs without year are not known to be old
      end;
      rsfLanguage:
        if Value[1] = '!' then
          Result := not CheckedSong.HasLanguage(Self.GetLanguages(Copy(Value, 2, Length(Value))), false)
        else
        begin
          Languages := nil;
          for Part in string(Value).Split(['+']) do
            Languages := Concat(Languages, Self.GetLanguages(Part));
          Result := CheckedSong.HasLanguage(Languages, true);
        end;
      rsfArtist:
        Result := CheckedSong.HasArtist(Value);
      rsfSung:
        Result := (Self.SungSongs.IndexOf(CheckedSong.Artist + #9 + CheckedSong.Title) > -1) = (Value[1] <> '!');
    end;
end;

function TScreenRandomSong.FitsFilters(CheckedSong: TSong): boolean;
var
  Filter: TRandomSongFilter;
begin
  Result := true;
  for Filter in TRandomSongFilter do
    Result := Result and Self.FitsFilter(CheckedSong, Filter, UIni.Ini.RandomSongFilters[Filter]);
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
  Self.Text[Self.DetailsText].Visible := (Self.RollStep = 0) and not Self.ListVisible;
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
