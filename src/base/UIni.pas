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

//TODO: lots of parts in this code should be rewritten in a more object oriented way.

unit UIni;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  Classes,
  IniFiles,
  SysUtils,
  UCommon,
  ULog,
  UTextEncoding,
  UFilesystem,
  UPath;

type
  {**
   * TInputDeviceConfig stores the configuration for an input device.
   * Configurations will be stored in the InputDeviceConfig array.
   * Note that not all devices listed in InputDeviceConfig are active devices.
   * Some might be unplugged and hence unavailable.
   * Available devices are held in TAudioInputProcessor.DeviceList. Each
   * TAudioInputDevice listed there has a CfgIndex field which is the index to
   * its configuration in the InputDeviceConfig array.
   *}
  PInputDeviceConfig = ^TInputDeviceConfig;
  TInputDeviceConfig = record
    Name:               string;  //**< Name of the input device
    Input:              integer; //**< Index of the input source to use for recording
    Latency:            integer; //**< Latency in ms, or LATENCY_AUTODETECT for default

    {**
     * Mapping of recording channels to players, e.g. ChannelToPlayerMap[0] = 2
     * maps the channel 0 (left) to player 2.
     * A player index of 0 (CHANNEL_OFF) means that the channel is not assigned
     * to any player (the channel is off).
     *}
    ChannelToPlayerMap: array of integer;
  end;

{* Constants for TInputDeviceConfig *}
const
  CHANNEL_OFF = 0;         // for field ChannelToPlayerMap
  LATENCY_AUTODETECT = -1; // for field Latency
  DEFAULT_RESOLUTION = '800x600';
  IMaxPlayerCount = 6;
  IPlayers: array[0..4] of UTF8String = ('1', '2', '3', '4', '6');
  MaxProfiles = 99;

type

//Options

  TVisualizerOption      = (voOff, voWhenNoVideo, voWhenNoVideoAndImage, voOn);
  TBackgroundMusicOption = (bmoOff, bmoOn);
  TRandomSongFilter = (rsfNoDuets, rsfNoRap, rsfNoOld, rsfNoOwnLanguage, rsfOwnLanguageEnglish, rsfNotSung);
  TSongMenuMode = (smRoulette, smChessboard, smCarousel, smSlotMachine, smSlide, smList, smCompactList, smMosaic, smAllSongs); //smAllSongs is not an option, it has its own button in the main menu

  TIni = class
    private
      function ExtractKeyIndex(const Key, Prefix, Suffix: string): integer;
      function GetMaxKeyIndex(Keys: TStringList; const Prefix, Suffix: string): integer;
      function ReadArrayIndex(const SearchArray: array of UTF8String; IniFile: TCustomIniFile;
          IniSection: string; IniProperty: string; Default: integer; CaseInsensitive: boolean = false): integer; overload;
      function ReadArrayIndex(const SearchArray: array of UTF8String; IniFile: TCustomIniFile;
          IniSection: string; IniProperty: string; Default: integer; DefaultValue: UTF8String; CaseInsensitive: boolean = false): integer; overload;

      procedure TranslateOptionValues;
      procedure LoadInputDeviceCfg(IniFile: TMemIniFile);
      procedure SaveInputDeviceCfg(IniFile: TIniFile);
      procedure LoadMicrophones(IniFile: TCustomIniFile);
      procedure SaveMicrophones(IniFile: TCustomIniFile);
      procedure LoadThemes(IniFile: TCustomIniFile);
      procedure LoadPaths(IniFile: TCustomIniFile);
      procedure LoadScreenModes(IniFile: TCustomIniFile);
      procedure LoadNumericSettings(
        var Setting: array of UTF8String;
        const Limit: integer;
        const Negative: boolean
      );
    public
      // Players or Teams colors
      SingColor:      array[0..(IMaxPlayerCount-1)] of integer; //FIXME remove this variable in all files

      Name: array[0..(IMaxPlayerCount-1)] of UTF8String;
      PlayerColor:    array[0..(IMaxPlayerCount-1)] of integer;
      TeamColor:      array[0..2] of integer;

      PlayerAvatar:   array[0..(IMaxPlayerCount-1)] of string;
      PlayerLevel:    array[0..(IMaxPlayerCount-1)] of integer;

      // Templates for Names Mod
      NameTeam:       array[0..2] of UTF8String;
      NameTemplate:   array[0..(IMaxPlayerCount-1)] of UTF8String;

      //Filename of the opened iniFile
      Filename:       IPath;

      // General
      Players:        integer;
      Difficulty:     integer;
      Language:       integer;
      SongMenu:       integer;
      ShowDuets:      integer;
      Tabs:           integer;
      RandomSongFilters: array[TRandomSongFilter] of integer; //0 is off, for rsfNoOld is the index of IRandomSongYears
      AllSongs:       boolean; //the view of all songs is shown instead of the selected song menu, it is not saved
      Sorting:        integer;
      ShowScores:     integer;
      ShowWebScore:   integer;


      // Graphics
      MaxFramerate:         integer;
      Screens:              integer;
      Split:                integer;
      Resolution:           integer;   // Resolution for windowed mode
      ResolutionFullscreen: integer;   // Resolution for real fullscreen (changing Video mode)
      EffectSing:           integer;
      ScreenFade:           integer;
      VisualizerOption:     integer;
      FullScreen:           integer;
      TextureSize:          integer;
      MovieSize:            integer;
      VideoPreview:         integer;
      VideoEnabled:         integer;

      // Sound
      MusicVolume:                integer;
      ClickAssist:                integer;
      BeatClick:                  integer;
      SavePlayback:               integer;
      AudioOutputBufferSizeIndex: integer;
      VoicePassthrough:           integer;
      MusicAutoGain:              integer;
      SongVolume:                 integer;
      SoundFont:                  string;

      SyncTo: integer;

      //Song Preview
      PreviewFading:  integer;

      //lyrics
      NoteLines:                 integer;
      LyricsFont:                integer;
      LyricsEffect:              integer;
      LyricsTransparency:        integer;
      LyricsSingColor:           string;
      LyricsSingOutlineColor:    string;
      LyricsCurrentColor:        string;
      LyricsCurrentOutlineColor: string;
      LyricsNextColor:           string;
      LyricsNextOutlineColor:    string;

      // Jukebox
      JukeboxSongMenu:        integer;
      JukeboxTimebarMode:     integer;
      JukeboxRepeatSongList : integer;
      JukeboxRandomMode:      integer;
      JukeboxOrderMode:       integer;
      JukeboxShowLyrics:      integer;

      // JukeboxLyrics
      JukeboxOffset:              integer;
      JukeboxFont:                integer;
      JukeboxEffect:              integer;
      JukeboxTransparency:        integer;
      JukeboxSingColor:           string;
      JukeboxSingOutlineColor:    string;
      JukeboxCurrentColor:        string;
      JukeboxCurrentOutlineColor: string;
      JukeboxNextColor:           string;
      JukeboxNextOutlineColor:    string;

      // Themes
      Theme:                 integer;
      Skin:                  integer;
      Color:                 integer;

      // Record
      InputDeviceConfig: array of TInputDeviceConfig;
      MicrophonesDevices: array [0..MaxProfiles] of string;
      MicrophonesInputs: array [0..MaxProfiles] of integer;
      MicrophonesChannels: array [0..MaxProfiles] of integer;
      MicrophonesBoosts: array [0..MaxProfiles] of integer; //index of IMicBoost
      MicrophonesThresholds: array [0..MaxProfiles] of integer; //index of IThreshold
      PlayersMicrophones: array [0..IMaxPlayerCount - 1] of integer; //microphone number of each player, 0 is without microphone
      PlayersBoosts: array [0..IMaxPlayerCount - 1] of integer; //boost of the microphone in use by each player, set by ApplyMicrophones
      PlayersThresholds: array [0..IMaxPlayerCount - 1] of integer; //same as PlayersBoosts with the threshold

      // Advanced

      Debug:              integer;
      Oscilloscope:       integer;
      AskBeforeExit:      integer;
      OnSongClick:        integer;
      LineBonus:          integer;
      PartyPopup:         integer;
      SingScores:         integer;
      TopScores:          integer;
      SingTimebarMode:    integer;
      FindUnsetMedley:    integer;

      // WebCam
      WebCamID:         integer;
      WebcamResolution: integer;
      WebCamFlip:       integer;
      WebCamBrightness: integer;
      WebCamEffect:     integer;

      ProfilesNames: array [0..MaxProfiles] of UTF8String;
      ProfilesColors: array [0..MaxProfiles] of integer;
      ProfilesLevels: array [0..MaxProfiles] of integer;
      ProfilesAvatars: array [0..MaxProfiles] of string;
      // default encoding for texts (lyrics, song-name, ...)
      DefaultEncoding: TEncoding;

      procedure Load();
      procedure Save();
      { Assigns to each player its microphone of PlayersMicrophones }
      procedure ApplyMicrophones(); overload;
      { Assigns to each player the microphone with the number in its position, 0 is without microphone }
      procedure ApplyMicrophones(const Microphones: array of integer); overload;
      procedure SaveNames();
      procedure SaveLevel();
      procedure SavePlayers(
        TotalNumber: integer;
        Names: array of UTF8String;
        Colors: array of integer;
        Levels: array of integer;
        AvatarButtonsMd5: array of string;
        Avatars: array of integer;
        Microphones: array of integer
      );
      procedure SaveProfiles(
        Names: array of UTF8String;
        Colors: array of integer;
        Levels: array of integer;
        Avatars: array of string
      );
      procedure SaveTeamColors();
      procedure SaveShowWebScore();
      procedure SaveJukeboxSongMenu();
      procedure SaveSoundFont(Name: string);
      procedure SaveWebcamSettings();
      procedure SaveSingTimebarMode();
      procedure SaveJukeboxTimebarMode();
      procedure SaveJukeboxRepeatSongList();
      procedure SaveJukeboxRandomMode();
      procedure SaveJukeboxOrderMode();
      procedure SaveJukeboxShowLyrics();
      procedure SaveSongdirs();

      { Sets resolution.
        @return (@true when resolution was added, @false otherwise) }
      function SetResolution(ResolutionString: string; RemoveCurrent: boolean = false; NoSave: boolean = false): boolean; overload;
      { Sets resolution.
        @return (@true when resolution was added, @false otherwise) }
      function SetResolution(w,h: integer; RemoveCurrent: boolean = false; NoSave: boolean = false): boolean; overload;
      { Sets resolution given by the index pointing to a resolution in IResolution.
        @return (@true when resolution ID was found, @false otherwise) }
      function SetResolution(index: integer): boolean; overload;
      function GetResolution(): string; overload;
      function GetResolution(out w,h: integer): string; overload;
      function GetResolution(index: integer; out ResolutionString: string): boolean; overload;

      function GetResolutionFullscreen(): string; overload;
      function GetResolutionFullscreen(out w,h: integer): string; overload;
      function GetResolutionFullscreen(index: integer; out ResolutionString: string): boolean; overload;

      procedure ClearCustomResolutions();

      { Return the position in the palette, starting from 1, of a color name }
      function GetPlayerColorIndex(const Name: UTF8String): integer;
      { Return the position in the palette, starting from 1, of the default color of a player or team (first is 0) }
      function GetDefaultPlayerColor(Player: integer): integer;
      { Return the first color not used by others from ColorIndex, going forward (Step = 1) or backward (Step = -1) }
      function GetFreePlayerColor(ColorIndex, Current, Step: integer; const UsedColors: array of integer): integer;
      { Return the translated names of all sorting options }
      function GetSortingNames(): TUTF8StringDynArray;
      procedure SaveRandomSongFilters();
      { Song menu to use, the view of all songs is always sorted by artist and without categories }
      function GetSongMenu(): TSongMenuMode;
      function GetSongSorting(): integer;
      function ShowSongCategories(): boolean;

  end;
var
  Ini:         TIni;
  IResolution: TUTF8StringDynArray;
  IResolutionFullScreen: TUTF8StringDynArray;
  IResolutionCustom: TUTF8StringDynArray;
  ILanguage:   TUTF8StringDynArray;
  LanguageIso: array of UTF8String;
  ITheme:      TUTF8StringDynArray;

{*
 * Options
 *}

const
  IDifficulty: array[0..3] of UTF8String = ('Easy', 'Medium', 'Hard', 'Training');
  Switch:             array[0..1] of UTF8String = ('Off', 'On');
  ISorting:           array[0..16] of UTF8String = ('Edition', 'EditionDesc', 'Genre', 'GenreDesc', 'Language', 'LanguageDesc', 'Folder', 'FolderDesc', 'Title', 'TitleDesc', 'Artist', 'ArtistDesc', 'Year', 'YearDesc', 'Decade', 'DecadeDesc', 'LastAdded');
  ISongMenuMode: array[0..7] of UTF8String = ('Roulette', 'Chessboard', 'Carousel', 'Slot Machine', 'Slide', 'List', 'Compact list', 'Mosaic');

type
  TSortingType = (sEdition, sEditionDesc, sGenre, sGenreDesc, sLanguage, sLanguageDesc, sFolder, sFolderDesc, sTitle, sTitleDesc, sArtist, sArtistDesc, sYear, sYearDesc, sDecade, sDecadeDesc, sLastAdded); //each reversed type (odd) is right after its normal one (even)

const
  IShowDuets:         array[0..2] of UTF8String  = ('Off', 'On', 'Both versions');
  IShowScores:        array[0..2] of UTF8String  = ('Off', 'When exists', 'On');
  IScreens:           array[0..1] of UTF8String  = ('1', '2');
  IFullScreen:        array[0..2] of UTF8String  = ('Off', 'On', 'Borderless');
  IVisualizer:        array[0..3] of UTF8String  = ('Off', 'WhenNoVideo', 'WhenNoVideoAndImage', 'On');
  ITextureSize:       array[0..3] of UTF8String  = ('64', '128', '256', '512');
  ITextureSizeVals:   array[0..3] of integer     = ( 64,   128,   256,   512);
  IMovieSize:         array[0..2] of UTF8String  = ('Half', 'Full [Vid]', 'Full [BG+Vid]');
  IThreshold:         array[0..3] of UTF8String  = ('5%', '10%', '15%', '20%');
  IThresholdVals:     array[0..3] of single  = (0.05, 0.10,  0.15,  0.20);
  THRESHOLD_DEFAULT = 1;
  IMusicAutoGain:     array[0..3] of UTF8String  = ('Off', 'Soft', 'Medium', 'Hard');
  IMusicAutoGainVals: array[0..3] of integer  = (-1, 0, 1, 2);
  ISyncTo: array[0..2] of UTF8String  = ('Music', 'Lyrics', 'Off');
type
  TSyncToType = (stMusic, stLyrics, stOff);

const
  IAudioOutputBufferSize:     array[0..9] of UTF8String  = ('Auto', '256', '512', '1024', '2048', '4096', '8192', '16384', '32768', '65536');
  IAudioOutputBufferSizeVals: array[0..9] of integer     = ( 0,      256,   512 ,  1024 ,  2048 ,  4096 ,  8192 ,  16384 ,  32768 ,  65536 );

  IAudioInputBufferSize:      array[0..9] of UTF8String  = ('Auto', '256', '512', '1024', '2048', '4096', '8192', '16384', '32768', '65536');
  IAudioInputBufferSizeVals:  array[0..9] of integer     = ( 0,      256,   512 ,  1024 ,  2048 ,  4096 ,  8192 ,  16384 ,  32768 ,  65536 );
  Percentage: array[0..10] of UTF8String = ('Off', '10%', '20%', '30%', '40%', '50%', '60%', '70%', '80%', '90%', '100%');
  PercentageValues: array[0..10] of single = ( 0, 0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 1.00);
  IPreviewFading:             array[0..5] of UTF8String  = ('Off', '1 Sec', '2 Secs', '3 Secs', '4 Secs', '5 Secs');

  ILyricsFont:                array[0..2] of UTF8String = ('Plain', 'OLine1', 'OLine2');
  ILyricsEffect:              array[0..4] of UTF8String = ('Simple', 'Zoom', 'Slide', 'Ball', 'Shift');
  ILyricsAlpha:               array[0..19] of UTF8String = ('0.05', '0.10', '0.15', '0.20', '0.25', '0.30', '0.35', '0.40', '0.45', '0.50', '0.55', '0.60', '0.65', '0.70', '0.75', '0.80', '0.85', '0.90', '0.95', '1.00');

  // game palette with HTML color codes (name, hexadecimal value)
  Palette: array[0..28, 0..1] of UTF8String = (
    ('Red', 'FF0000'),
    ('Tomato', 'FF6347'),
    ('Brown', 'A52A2A'),
    ('Chocolate', 'D2691E'),
    ('Orange', 'FFA500'),
    ('Gold', 'FFD700'),
    ('Yellow', 'FFFF00'),
    ('GreenYellow', 'ADFF2F'),
    ('LimeGreen', '32CD32'),
    ('Green', '008000'),
    ('Turquoise', '40E0D0'),
    ('Cyan', '00FFFF'),
    ('Teal', '008080'),
    ('SkyBlue', '87CEEB'),
    ('SteelBlue', '4682B4'),
    ('DodgerBlue', '1E90FF'),
    ('Blue', '0000FF'),
    ('DarkBlue', '00008B'),
    ('DarkViolet', 'B43FE6'),
    ('Purple', '800080'),
    ('Magenta', 'D7006F'),
    ('Violet', 'EE82EE'),
    ('DeepPink', 'FF1493'),
    ('Pink', 'FFC0CB'),
    ('Lavender', 'E6E6FA'),
    ('Beige', 'F5F5DC'),
    ('Silver', 'C0C0C0'),
    ('Gray', '808080'),
    ('Black', '000000')
  );
  DefaultPlayerColorNames: array[0..IMaxPlayerCount - 1] of UTF8String = ('DodgerBlue', 'Red', 'LimeGreen', 'Yellow', 'Magenta', 'Orange');

  IRandomSongYears: array[0..4] of integer = (0, 1980, 1990, 2000, 2010);
  RandomSongFilterNames: array[TRandomSongFilter] of string = ('NoDuets', 'NoRap', 'MinYear', 'NoOwnLanguage', 'OnlyOwnLanguageEnglish', 'NotSung');

  //for lyric colors
  ILine:                      array[0..2] of UTF8String = ('Sing', 'Top', 'Bottom');
  IProperty:                  array[0..1] of UTF8String = ('Fill', 'Outline');
  LineInactiveColor:          array[0..9] of UTF8String = ('Black', 'Gray +3', 'Gray +2', 'Gray +1', 'Gray', 'Gray -1', 'Gray -2', 'Gray -3', 'White', 'Other');
  OutlineColor:               array[0..2] of UTF8String = ('Black', 'White', 'Other');

  IHexGrayColor: array[0..9] of UTF8String = ('000000', '202020', '303030', '606060', '808080', 'A0A0A0', 'C0C0C0', 'D6D6D6', 'FFFFFF', '');
  IHexOColor:    array[0..2] of UTF8String = ('000000', 'FFFFFF', '');
  IColor:             array[0..9] of UTF8String = ('Blue', 'Green', 'Pink', 'Red', 'DarkViolet', 'Orange', 'Yellow', 'Magenta', 'Brown', 'Black');
  IJukeboxTimebarMode:    array[0..2] of UTF8String = ('Current', 'Remaining', 'Total');
  IJukeboxOrderMode:      array[0..9] of UTF8String = ('Edition', 'Genre', 'Language', 'Folder', 'Title', 'Artist', 'Year', 'Decade', 'Recents', 'LastAdded');
  ITopScores:          array[0..1] of UTF8String = ('All players', 'Player');
  IOnSongClick:        array[0..2] of UTF8String = ('Sing', 'Select Players', 'Open Menu');
  sStartSing = 0;
  sSelectPlayer = 1;
  sOpenMenu = 2;
  ISingTimebarMode:    array[0..2] of UTF8String = ('Current', 'Remaining', 'Total');
  IMicBoost:           array[0..6] of UTF8String = ('-18dB', '-12dB', '-6dB', 'Off', '+6dB', '+12dB', '+18dB');
  IMicBoostVals:       array[0..6] of single = (0.125, 0.25, 0.5, 1, 2, 4, 8);
  MIC_BOOST_OFF = 3; // index in IMicBoost without any change of volume
  MIC_BOOST_DEFAULT = 4;
  IWebcamResolution:   array[0..5] of UTF8String = ('640x360', '800x450', '960x540', '1280x720', '1600x900', '1920x1080');

{*
 * Translated options
 *}

var
  // lists filled from Palette on load
  PlayerColors: array[0..High(Palette)] of UTF8String;
  PlayerColorHex: array[0..High(Palette)] of UTF8String;
  PlayerColorRGB: array[1..High(Palette) + 1] of TRGB;
  LineColor: array[0..High(Palette) + 1] of UTF8String;
  GreyScaleColor:             array[0..9] of UTF8String;
  IWebcamBrightness: array [0..200] of UTF8String;
  IRed:       array[0..255] of UTF8String;
  IGreen:     array[0..255] of UTF8String;
  IBlue:      array[0..255] of UTF8String;
  JukeboxOffsetLyric: array [0..100] of UTF8String;

implementation

uses
  gettext,
  {$IFDEF MSWINDOWS}
  Windows,
  {$ELSE}
  Unix,
  {$ENDIF}
  math,
  StrUtils,
  sdl2,
  UCommandLine,
  UDataBase,
  UDllManager,
  ULanguage,
  UPlatform,
  UMain,
  URecord,
  USkins,
  UThemes,
  UPathUtils,
  UUnicodeUtils;

const
  IGNORE_INDEX = -1;

function TIni.GetSongMenu(): TSongMenuMode;
begin
  if Self.AllSongs then
    Result := smAllSongs
  else
    Result := TSongMenuMode(Self.SongMenu);
end;

function TIni.GetSongSorting(): integer;
begin
  Result := IfThen(Self.AllSongs, Ord(sArtist), Self.Sorting);
end;

function TIni.ShowSongCategories(): boolean;
begin
  Result := (Self.Tabs = 1) and not Self.AllSongs;
end;

function TIni.GetSortingNames(): TUTF8StringDynArray;
var
  I: integer;
begin
  SetLength(Result, Length(ISorting));
  for I := 0 to High(ISorting) do
  begin
    Result[I] := ULanguage.Language.Translate('OPTION_VALUE_'+ReplaceStr(ISorting[I], 'Desc', ''));
    if Odd(I) then
      Result[I] := Result[I]+IfThen(TSortingType(I) in [sYearDesc, sDecadeDesc], ' (9-0)', ' (Z-A)');
  end;
end;

(**
 * Translate and set the values of options, which need translation.
 *)
procedure TIni.TranslateOptionValues;
var
  I: integer;
begin
  // Load Languagefile, fallback to config language if param is invalid
  if (Params.Language > -1) and (Params.Language < Length(ILanguage)) then
    ULanguage.Language.ChangeLanguage(ILanguage[Params.Language])
  else
    ULanguage.Language.ChangeLanguage(ILanguage[Language]);

  for I := 0 to 255 do
  begin
    IRed[I]   := IntToStr(I);
    IGreen[I] := IntToStr(I);
    IBlue[I]  := IntToStr(I);
  end;

  GreyScaleColor[0] := ULanguage.Language.Translate('C_COLOR_BLACK');
  GreyScaleColor[1] := ULanguage.Language.Translate('C_COLOR_GRAY') + ' +3';
  GreyScaleColor[2] := ULanguage.Language.Translate('C_COLOR_GRAY') + ' +2';
  GreyScaleColor[3] := ULanguage.Language.Translate('C_COLOR_GRAY') + ' +1';
  GreyScaleColor[4] := ULanguage.Language.Translate('C_COLOR_GRAY');
  GreyScaleColor[5] := ULanguage.Language.Translate('C_COLOR_GRAY') + ' -1';
  GreyScaleColor[6] := ULanguage.Language.Translate('C_COLOR_GRAY') + ' -2';
  GreyScaleColor[7] := ULanguage.Language.Translate('C_COLOR_GRAY') + ' -3';
  GreyScaleColor[8] := ULanguage.Language.Translate('C_COLOR_WHITE');
  GreyScaleColor[9] := ULanguage.Language.Translate('C_COLOR_OTHER');
end;

procedure TIni.LoadNumericSettings(
  var Setting: array of UTF8String;
  const Limit: integer;
  const Negative: boolean
);
var
  I: integer;
begin
  for I:= IfThen(Negative, (-1 * Limit), 0) to Limit do
    Setting[IfThen(Negative, I + Limit, I)] := IntToStr(I);
end;

(**
 * Extracts an index of a key that is surrounded by a Prefix/Suffix pair.
 * Example: ExtractKeyIndex('MyKey[1]', '[', ']') will return 1.
 *)
function TIni.ExtractKeyIndex(const Key, Prefix, Suffix: string): integer;
var
  Value: string;
  Start: integer;
  PrefixPos, SuffixPos: integer;
begin
  Result := -1;

  PrefixPos := Pos(Prefix, Key);
  if (PrefixPos <= 0) then
    Exit;
  SuffixPos := Pos(Suffix, Key);
  if (SuffixPos <= 0) then
    Exit;

  Start := PrefixPos + Length(Prefix);

  // copy all between prefix and suffix
  Value  := Copy(Key, Start, SuffixPos - Start);
  Result := StrToIntDef(Value, -1);
end;

(**
 * Finds the maximum key-index in a key-list.
 * The indexes of the list are surrounded by Prefix/Suffix,
 * e.g. MyKey[1] (Prefix='[', Suffix=']')
 *)
function TIni.GetMaxKeyIndex(Keys: TStringList; const Prefix, Suffix: string): integer;
var
  i:        integer;
  KeyIndex: integer;
begin
  Result := -1;

  for i := 0 to Keys.Count-1 do
  begin
    KeyIndex := ExtractKeyIndex(Keys[i], Prefix, Suffix);
    if (KeyIndex > Result) then
      Result := KeyIndex;
  end;
end;

(**
 * Reads the property IniSeaction:IniProperty from IniFile and
 * finds its corresponding index in SearchArray.
 * If SearchArray does not contain the property value, the default value is
 * returned.
 *)
function TIni.ReadArrayIndex(const SearchArray: array of UTF8String; IniFile: TCustomIniFile;
    IniSection: string; IniProperty: string; Default: integer; CaseInsensitive: boolean = false): integer;
begin
  Result := ReadArrayIndex(SearchArray, IniFile, IniSection, IniProperty, Default, '', CaseInsensitive);
end;

function TIni.ReadArrayIndex(const SearchArray: array of UTF8String; IniFile: TCustomIniFile;
          IniSection: string; IniProperty: string; Default: integer; DefaultValue: UTF8String; CaseInsensitive: boolean = false): integer;
var
  StrValue: string;
begin
  StrValue := IniFile.ReadString(IniSection, IniProperty, '');
  Result := GetArrayIndex(SearchArray, StrValue, CaseInsensitive);
  if (Result < 0) then
  begin
    if (Default = IGNORE_INDEX) and (not UCommon.Equals(StrValue, DefaultValue, not CaseInsensitive)) then
    begin
      // priorite default string value
      Result := GetArrayIndex(SearchArray, DefaultValue, CaseInsensitive);
    end;

    if (Result < 0) or (Result > High(SearchArray)) then Result := Default;
  end;
end;

procedure TIni.LoadInputDeviceCfg(IniFile: TMemIniFile);
var
  DeviceCfg:    PInputDeviceConfig;
  DeviceIndex:  integer;
  ChannelCount: integer;
  ChannelIndex: integer;
  RecordKeys:   TStringList;
  i:            integer;
begin
  RecordKeys := TStringList.Create();

  // read all record-keys for filtering
  IniFile.ReadSection('Record', RecordKeys);

  SetLength(InputDeviceConfig, 0);

  for i := 0 to RecordKeys.Count-1 do
  begin
    // find next device-name
    DeviceIndex := ExtractKeyIndex(RecordKeys[i], 'DeviceName[', ']');
    if (DeviceIndex >= 0) then
    begin
      if not IniFile.ValueExists('Record', Format('DeviceName[%d]', [DeviceIndex])) then
        Continue;

      // resize list
      SetLength(InputDeviceConfig, Length(InputDeviceConfig)+1);

      // read an input device's config.
      // Note: All devices are appended to the list whether they exist or not.
      //   Otherwise an external device's config will be lost if it is not
      //   connected (e.g. singstar mics or USB-Audio devices).
      DeviceCfg := @InputDeviceConfig[High(InputDeviceConfig)];
      DeviceCfg.Name := IniFile.ReadString('Record', Format('DeviceName[%d]', [DeviceIndex]), '');
      DeviceCfg.Input := IniFile.ReadInteger('Record', Format('Input[%d]', [DeviceIndex]), 0);
      DeviceCfg.Latency := IniFile.ReadInteger('Record', Format('Latency[%d]', [DeviceIndex]), LATENCY_AUTODETECT);

      // find the largest channel-number of the current device in the ini-file
      ChannelCount := GetMaxKeyIndex(RecordKeys, 'Channel', Format('[%d]', [DeviceIndex]));
      if (ChannelCount < 0) then
        ChannelCount := 0;

      SetLength(DeviceCfg.ChannelToPlayerMap, ChannelCount);

      // read channel-to-player mapping for every channel of the current device
      // or set non-configured channels to no player (=0).
      for ChannelIndex := 0 to High(DeviceCfg.ChannelToPlayerMap) do
      begin
        DeviceCfg.ChannelToPlayerMap[ChannelIndex] :=
          IniFile.ReadInteger('Record', Format('Channel%d[%d]', [ChannelIndex+1, DeviceIndex]), CHANNEL_OFF);
      end;
    end;
  end;

  RecordKeys.Free();
end;

procedure TIni.SaveInputDeviceCfg(IniFile: TIniFile);
var
  DeviceIndex:  integer;
  ChannelIndex: integer;
begin
  for DeviceIndex := 0 to High(InputDeviceConfig) do
  begin
    // DeviceName and DeviceInput
    IniFile.WriteString('Record', Format('DeviceName[%d]', [DeviceIndex+1]),
                        InputDeviceConfig[DeviceIndex].Name);
    IniFile.WriteInteger('Record', Format('Input[%d]', [DeviceIndex+1]),
                        InputDeviceConfig[DeviceIndex].Input);
    IniFile.WriteInteger('Record', Format('Latency[%d]', [DeviceIndex+1]),
                        InputDeviceConfig[DeviceIndex].Latency);

    // Channel-to-Player Mapping
    for ChannelIndex := 0 to High(InputDeviceConfig[DeviceIndex].ChannelToPlayerMap) do
    begin
      IniFile.WriteInteger('Record',
                          Format('Channel%d[%d]', [ChannelIndex+1, DeviceIndex+1]),
                          InputDeviceConfig[DeviceIndex].ChannelToPlayerMap[ChannelIndex]);
    end;
  end;

  // old boost and threshold common to all microphones, now each one has its own
  IniFile.DeleteKey('Record', 'MicBoost');
  IniFile.DeleteKey('Record', 'Threshold');
end;

procedure TIni.LoadMicrophones(IniFile: TCustomIniFile);
var
  I, J, Player, OldBoost, OldThreshold: integer;
begin
  // old values common to all microphones, used by the ones without their own
  OldBoost := ReadArrayIndex(IMicBoost, IniFile, 'Record', 'MicBoost', MIC_BOOST_DEFAULT);
  OldThreshold := ReadArrayIndex(IThreshold, IniFile, 'Record', 'Threshold', THRESHOLD_DEFAULT);

  // by default each player uses the microphone with the same number
  for I := 0 to High(Self.PlayersMicrophones) do
    Self.PlayersMicrophones[I] := EnsureRange(IniFile.ReadInteger('PlayerMicrophone', 'P' + IntToStr(I + 1), I + 1), 0, MaxProfiles + 1);

  for I := 0 to MaxProfiles do
  begin
    Self.MicrophonesDevices[I] := IniFile.ReadString('Microphones', Format('Device%d', [I + 1]), '');
    Self.MicrophonesInputs[I] := Max(IniFile.ReadInteger('Microphones', Format('Input%d', [I + 1]), 0), 0);
    Self.MicrophonesChannels[I] := Max(IniFile.ReadInteger('Microphones', Format('Channel%d', [I + 1]), 1) - 1, 0);
    Self.MicrophonesBoosts[I] := ReadArrayIndex(IMicBoost, IniFile, 'Microphones', Format('Boost%d', [I + 1]), OldBoost);
    Self.MicrophonesThresholds[I] := ReadArrayIndex(IThreshold, IniFile, 'Microphones', Format('Threshold%d', [I + 1]), OldThreshold);
  end;

  // convert the old channel to player assignments
  if not IniFile.SectionExists('Microphones') then
    for I := 0 to High(Self.InputDeviceConfig) do
      for J := 0 to High(Self.InputDeviceConfig[I].ChannelToPlayerMap) do
      begin
        Player := Self.InputDeviceConfig[I].ChannelToPlayerMap[J];
        if (Player > CHANNEL_OFF) and (Player <= IMaxPlayerCount) and (Self.MicrophonesDevices[Player - 1] = '') then
        begin
          Self.MicrophonesDevices[Player - 1] := Self.InputDeviceConfig[I].Name;
          Self.MicrophonesInputs[Player - 1] := Max(Self.InputDeviceConfig[I].Input, 0);
          Self.MicrophonesChannels[Player - 1] := J;
        end;
      end;
end;

procedure TIni.SaveMicrophones(IniFile: TCustomIniFile);
var
  I: integer;
begin
  IniFile.EraseSection('Microphones');
  for I := 0 to MaxProfiles do
    if Self.MicrophonesDevices[I] <> '' then
    begin
      IniFile.WriteString('Microphones', Format('Device%d', [I + 1]), Self.MicrophonesDevices[I]);
      IniFile.WriteInteger('Microphones', Format('Input%d', [I + 1]), Self.MicrophonesInputs[I]);
      IniFile.WriteInteger('Microphones', Format('Channel%d', [I + 1]), Self.MicrophonesChannels[I] + 1);
      IniFile.WriteString('Microphones', Format('Boost%d', [I + 1]), IMicBoost[Self.MicrophonesBoosts[I]]);
      IniFile.WriteString('Microphones', Format('Threshold%d', [I + 1]), IThreshold[Self.MicrophonesThresholds[I]]);
    end;

  for I := 0 to High(Self.PlayersMicrophones) do
    IniFile.WriteInteger('PlayerMicrophone', 'P' + IntToStr(I + 1), Self.PlayersMicrophones[I]);
end;

procedure TIni.ApplyMicrophones();
begin
  Self.ApplyMicrophones(Self.PlayersMicrophones);
end;

procedure TIni.ApplyMicrophones(const Microphones: array of integer);
var
  I, J, Microphone: integer;
  DeviceCfg: PInputDeviceConfig;
  InputAssigned: boolean;
begin
  for I := 0 to High(Self.PlayersBoosts) do
  begin
    Self.PlayersBoosts[I] := MIC_BOOST_OFF;
    Self.PlayersThresholds[I] := THRESHOLD_DEFAULT;
  end;

  for I := 0 to High(Self.InputDeviceConfig) do
  begin
    DeviceCfg := @Self.InputDeviceConfig[I];
    for J := 0 to High(DeviceCfg.ChannelToPlayerMap) do
      DeviceCfg.ChannelToPlayerMap[J] := CHANNEL_OFF;

    InputAssigned := false;
    for J := 0 to High(Microphones) do
    begin
      Microphone := Microphones[J] - 1;
      if
        (Microphone >= 0)
        and (Self.MicrophonesDevices[Microphone] <> '')
        and (Self.MicrophonesDevices[Microphone] = DeviceCfg.Name)
        and (Self.MicrophonesChannels[Microphone] <= High(DeviceCfg.ChannelToPlayerMap))
        and (DeviceCfg.ChannelToPlayerMap[Self.MicrophonesChannels[Microphone]] = CHANNEL_OFF)
      then
      begin
        DeviceCfg.ChannelToPlayerMap[Self.MicrophonesChannels[Microphone]] := J + 1;
        if J <= High(Self.PlayersBoosts) then
        begin
          Self.PlayersBoosts[J] := Self.MicrophonesBoosts[Microphone];
          Self.PlayersThresholds[J] := Self.MicrophonesThresholds[Microphone];
        end;
        if not InputAssigned then // a device only can record from one input at the same time
          DeviceCfg.Input := Self.MicrophonesInputs[Microphone];
        InputAssigned := true;
      end;
    end;
  end;
end;

procedure TIni.LoadPaths(IniFile: TCustomIniFile);
var
  PathStrings: TStringList;
  I: integer;
begin
  UPathUtils.InitializeSongPaths();
  PathStrings := TStringList.Create();
  IniFile.ReadSection('Directories', PathStrings);
  for I := 0 to PathStrings.Count - 1 do
    if (Pos('SONGDIR', UpperCase(PathStrings[I])) = 1) then
      UPathUtils.AddSongPath(UPath.Path(IniFile.ReadString('Directories', PathStrings[I], '')),false);

  PathStrings.Free();
end;

procedure TIni.LoadThemes(IniFile: TCustomIniFile);
begin
  Theme := ReadArrayIndex(ITheme, IniFile, 'Themes', 'Theme', IGNORE_INDEX, UThemes.DefaultTheme, true);
  Self.Skin := Self.ReadArrayIndex(UThemes.Theme.Themes[Theme].Skins, IniFile, 'Themes', 'Skin', GetArrayIndex(UThemes.Theme.Themes[Theme].Skins, UThemes.Theme.Themes[Theme].DefaultSkin));
  Self.Color := Self.ReadArrayIndex(IColor, IniFile, 'Themes', 'Color', USkins.Skin.GetDefaultColor());
end;

procedure TIni.LoadScreenModes(IniFile: TCustomIniFile);

  // swap two strings
  procedure swap(var s1, s2: UTF8String);
  var
    s3: string;
  begin
    s3 := s1;
    s1 := s2;
    s2 := s3;
  end;

var
  I, Success, DisplayIndex:     integer;
  CurrentMode, ModeIter, MaxMode: TSDL_DisplayMode;
  CurrentRes, ResString: string;
begin
  MaxFramerate := IniFile.ReadInteger('Graphics', 'MaxFramerate', 100);
  // Screens
  Screens := ReadArrayIndex(IScreens, IniFile, 'Graphics', 'Screens', 0);
  Self.Split := ReadArrayIndex(Switch, IniFile, 'Graphics', 'Split', 0);
  FullScreen := ReadArrayIndex(IFullScreen, IniFile, 'Graphics', 'FullScreen', IGNORE_INDEX, 'Borderless');

  // standard fallback resolutions
  SetLength(IResolution, 27);
  IResolution[0]  := '640x480'; // VGA
  IResolution[1]  := '720x480'; // SDTV 480i, EDTV 480p [TV]
  IResolution[2]  := '720x576'; // SDTV 576i, EDTV 576p [TV]
  IResolution[3]  := '768x576'; // SDTV 576i, EDTV 576p [TV]
  IResolution[4]  := '800x600'; // SVGA
  IResolution[5]  := '960x540'; // Quarter FHD
  IResolution[6]  := '1024x768'; // XGA
  IResolution[7]  := '1152x666';
  IResolution[8]  := '1152x864'; // XGA+
  IResolution[9]  := '1280x720'; // WXGA-H
  IResolution[10] := '1280x800'; // WXGA
  IResolution[11] := '1280x960'; // WXGA
  IResolution[12] := '1280x1024'; // SXGA
  IResolution[13] := '1366x768'; // HD
  IResolution[14] := '1400x1050'; // SXGA+
  IResolution[15] := '1440x900'; // WXGA+
  IResolution[16] := '1600x900'; // HD+
  IResolution[17] := '1600x1200'; // UXGA
  IResolution[18] := '1680x1050'; // WSXGA+
  IResolution[19] := '1920x1080'; // FHD
  IResolution[20] := '1920x1200'; // WUXGA
  IResolution[21] := '2048x1152'; // QWXGA
  IResolution[22] := '2560x1440'; // WQHD
  IResolution[23] := '2560x1600'; // WQXGA
  IResolution[24] := '3840x2160'; // 4K UHD
  IResolution[25] := '4096x2304'; // 4K
  IResolution[26] := '4096x3072'; // HXGA

  // Check if there are any modes available

  // retrieve currently used Video Display
  DisplayIndex := -1;
  MaxMode.h := 0; MaxMode.w := 0;
  CurrentMode.h := -1; CurrentMode.w := -1;
  CurrentRes := '';
  for I := 0 to SDL_GetNumVideoDisplays() - 1 do
  begin
    Success := SDL_GetCurrentDisplayMode(I,  @CurrentMode);
    if Success = 0 then
    begin
      DisplayIndex := I;
      CurrentRes := BuildResolutionString(CurrentMode.w, CurrentMode.h);
      Break
    end;
  end;

  // retrieve available display modes, store into separate array
  if DisplayIndex >= 0 then
  begin
    for I := 0 to SDL_GetNumDisplayModes(DisplayIndex) - 1 do
    begin
      Success := SDL_GetDisplayMode(DisplayIndex, I, @ModeIter);
      if Success <> 0 then continue;

      ResString := BuildResolutionString(ModeIter.w, ModeIter.h);
      if GetArrayIndex(IResolutionFullScreen, ResString) < 0 then
      begin
        // Log.LogStatus('Found Video Mode: ' + ResString, 'Video');
        SetLength(IResolutionFullScreen, Length(IResolutionFullScreen) + 1);
        IResolutionFullScreen[High(IResolutionFullScreen)] := ResString;

        if (ModeIter.w > MaxMode.w) or (ModeIter.h > ModeIter.h) then
        begin
          MaxMode := ModeIter;
        end;
      end;
    end;
  end;

  // if display modes are found, override fallback ones
  if Length(IResolutionFullScreen) > 0 then
  begin
    Log.LogStatus( 'Found resolutions: ' + IntToStr(Length(IResolutionFullScreen)), 'Video');
    IResolution := IResolutionFullScreen;

    // reverse order
    for I := 0 to (Length(IResolution) div 2) - 1 do swap(IResolution[I], IResolution[High(IResolution)-I]);
  end;

  // read fullscreen resolution and verify if possible
  ResString := IniFile.ReadString('Graphics', 'ResolutionFullscreen', CurrentRes);
  ResolutionFullscreen := GetArrayIndex(IResolutionFullScreen, ResString);

  // Check if there is a resolution configured, try using it
  ResString := IniFile.ReadString('Graphics', 'Resolution', '');
  if ResString = '' then
  begin
    ResString := CurrentRes; // either store desktop resolution or invalid which results into DEFAULT
  end;

  // check if stored resolution is valid
  Resolution := GetArrayIndex(IResolution, ResString);

  // if resolution cannot be found, check if is larger than max resolution
  if (Resolution < 0) and (MaxMode.w > 0) and (MaxMode.h > 0) and
     (ParseResolutionString(ResString, ModeIter.w, ModeIter.h)) and
     ((ModeIter.w > MaxMode.w) or (ModeIter.h > MaxMode.h)) then
  begin
    Log.LogInfo(Format('Exceeding resoluton found (%s). Reverting to standard resolution.', [ResString]), 'Video');
    ResString := CurrentRes;
    Resolution := GetArrayIndex(IResolution, ResString);
  end;

  // append unknown mode to list
  if (Resolution = -1) and (Length(ResString) >= 3) then
  begin
    SetLength(IResolution, Length(IResolution) + 1);
    IResolution[High(IResolution)] := ResString;
    Resolution := High(IResolution);

    // store also as custom resolution to eventually remove it upon window size change
    SetLength(IResolutionCustom, Length(IResolutionCustom) + 1);
    IResolutionCustom[High(IResolutionCustom)] := ResString;
  end;

  if (Length(IResolution) = 0) or (Resolution < 0) then
  begin
    // if no modes were set, then failback to DEFAULT_RESOLUTION (800x600)
    SetLength(IResolution, Length(IResolution) + 1);
    IResolution[High(IResolution)] := DEFAULT_RESOLUTION;
    Resolution := GetArrayIndex(IResolution, DEFAULT_RESOLUTION);
    if Resolution < 0 then Resolution := 0;

    Log.LogStatus( Format('No video mode found! Default to: %s ', [IResolution[Resolution]]), 'Video');
    FullScreen := 0; // default to fullscreen OFF in this case
  end;

end;

procedure TIni.Load();
var
  IniFile: TMemIniFile;
  Keys: TStringList;
  Key: string;
  I: integer;
  IShowWebScore: array of UTF8String;
  LanguageIsoCode: integer;
  Lang, FallbackLang: string;
  Profile: TStringDynArray;
  Filter: TRandomSongFilter;
begin
  GamePath := Platform.GetGameUserPath;

  Log.LogStatus( 'GamePath : ' +GamePath.ToNative , '' );

  if (Params.ConfigFile.IsSet) then
    FileName := Params.ConfigFile
  else
    FileName := GamePath.Append('config.ini');

  Log.LogStatus('Using config : ' + FileName.ToNative, 'Ini');
  IniFile := TMemIniFile.Create(FileName.ToNative);
  if IniFile.SectionExists('Game') then //move options of the old section to General without overwriting the existing ones
  begin
    Keys := TStringList.Create();
    IniFile.ReadSection('Game', Keys);
    for Key in Keys do
      if not IniFile.ValueExists('General', Key) then
        IniFile.WriteString('General', Key, IniFile.ReadString('Game', Key, ''));
    Keys.Free();
    IniFile.EraseSection('Game');
    //old color numbers don't match the current palette, so use the default colors
    IniFile.EraseSection('PlayerColor');
    IniFile.EraseSection('TeamColor');
    if not Filename.IsReadOnly() then
      IniFile.UpdateFile();
  end;

  for I := 0 to High(Palette) do
  begin
    PlayerColors[I] := Palette[I, 0];
    PlayerColorHex[I] := Palette[I, 1];
    PlayerColorRGB[I + 1] := HexToRGB(Palette[I, 1]);
    LineColor[I] := Palette[I, 0];
  end;
  LineColor[High(LineColor)] := 'Other';

  for I := 0 to IMaxPlayerCount-1 do
  begin
    Name[I] := IniFile.ReadString('Name', 'P'+IntToStr(I+1), 'Player'+IntToStr(I+1));
    PlayerColor[I] := IniFile.ReadInteger('PlayerColor', 'P'+IntToStr(I+1), Self.GetDefaultPlayerColor(I));
    Self.SingColor[I] := Self.PlayerColor[I];
    PlayerAvatar[I] := LowerCase(IniFile.ReadString('PlayerAvatar', 'P'+IntToStr(I+1), ''));
    PlayerLevel[I] := IniFile.ReadInteger('PlayerLevel', 'P'+IntToStr(I+1), 0);
  end;

  // Color Team
  for I := 0 to 2 do
    TeamColor[I] := IniFile.ReadInteger('TeamColor', 'T'+IntToStr(I+1), Self.GetDefaultPlayerColor(I));

  // Templates for Names Mod
  for I := 0 to 2 do
    NameTeam[I] := IniFile.ReadString('NameTeam', 'T'+IntToStr(I+1), 'Team'+IntToStr(I+1));
  for I := 0 to IMaxPlayerCount - 1 do
    NameTemplate[I] := IniFile.ReadString('NameTemplate', 'Name'+IntToStr(I+1), 'Template'+IntToStr(I+1));

  // Players
  Players := ReadArrayIndex(IPlayers, IniFile, 'General', 'Players', 0);

  // Difficulty
  Difficulty := ReadArrayIndex(IDifficulty, IniFile, 'General', 'Difficulty', IGNORE_INDEX, 'Easy');

  //if language is unset try to find system language or load english at default
  GetLanguageIDs(Lang, FallbackLang);
  LanguageIsoCode := GetArrayIndex(LanguageIso, IfThen(Length(Lang) = 2, Lang, Copy(FallbackLang, 1, 2)));
  Language := ReadArrayIndex(ILanguage, IniFile, 'General', 'Language', IGNORE_INDEX, ILanguage[IfThen(LanguageIsoCode > -1, LanguageIsoCode, GetArrayIndex(LanguageIso, 'en'))]);

  // SongMenu
  SongMenu := ReadArrayIndex(ISongMenuMode, IniFile, 'General', 'SongMenu', Ord(smChessboard));

  // Tabs
  ShowDuets := Self.ReadArrayIndex(IShowDuets, IniFile, 'General', 'ShowDuets', 1);
  Self.Tabs := Self.ReadArrayIndex(Switch, IniFile, 'General', 'Tabs', 0);
  Self.FindUnsetMedley := ReadArrayIndex(Switch, IniFile, 'General', 'FindUnsetMedley', 0);

  // Song Sorting
  Sorting := ReadArrayIndex(ISorting, IniFile, 'General', 'Sorting', Ord(sTitle));

  // Show Score
  ShowScores := ReadArrayIndex(IShowScores, IniFile, 'General', 'ShowScores', IGNORE_INDEX, 'On');

  // Read Users Info (Network)
  DataBase.ReadUsers;

  // Update Webs Scores
  DataBase.AddWebsite;

  // Webs Scores Path
  WebScoresPath := Path(IniFile.ReadString('Directories', 'WebScoresDir', WebsitePath.ToNative));
  if not(DirectoryExists(WebScoresPath.ToNative)) then
    WebScoresPath :=  WebsitePath;

  // ShowWebScore
  if (Length(DllMan.Websites) > 0) then
  begin
    SetLength(IShowWebScore, Length(DLLMan.Websites));
    for I:= 0 to High(DllMan.Websites) do
      IShowWebScore[I] := DllMan.Websites[I].Name;
    ShowWebScore := ReadArrayIndex(IShowWebScore, IniFile, 'General', 'ShowWebScore', 0);
    if (ShowWebScore = -1) then
      ShowWebScore := 0;
  end;

  LoadScreenModes(IniFile);

  LoadNumericSettings(IWebcamBrightness, 100, true);
  LoadNumericSettings(JukeboxOffsetLyric, 100, false);
  Self.ScreenFade := ReadArrayIndex(Switch, IniFile, 'Graphics', 'ScreenFade', IGNORE_INDEX, 'On');

  // Resolution (Window mode)
  Resolution := ReadArrayIndex(IResolution, IniFile, 'Graphics', 'Resolution', IGNORE_INDEX, '1280x720');

  // TextureSize (aka CachedCoverSize)
  TextureSize := ReadArrayIndex(ITextureSize, IniFile, 'Graphics', 'TextureSize', IGNORE_INDEX, '256');

  // MovieSize
  MovieSize := ReadArrayIndex(IMovieSize, IniFile, 'Graphics', 'MovieSize', 2);
  Self.VideoPreview := ReadArrayIndex(Switch, IniFile, 'Graphics', 'VideoPreview', 1);
  Self.VideoEnabled := ReadArrayIndex(Switch, IniFile, 'Graphics', 'VideoEnabled', 1);
  Self.ClickAssist := ReadArrayIndex(Switch, IniFile, 'Sound', 'ClickAssist', IGNORE_INDEX, 'Off');
  Self.BeatClick := ReadArrayIndex(Switch, IniFile, 'Sound', 'BeatClick', 0);
  MusicVolume := ReadArrayIndex(Percentage, IniFile, 'Sound', 'BackgroundMusic', 2);
  Self.SavePlayback := ReadArrayIndex(Switch, IniFile, 'Sound', 'SavePlayback', 0);

  // AudioOutputBufferSize
  AudioOutputBufferSizeIndex := ReadArrayIndex(IAudioOutputBufferSize, IniFile, 'Sound', 'AudioOutputBufferSize', 0);
  SongVolume := ReadArrayIndex(Percentage, IniFile, 'Sound', 'SongVolume', 6);
  //Preview Fading
  PreviewFading := ReadArrayIndex(IPreviewFading, IniFile, 'Sound', 'PreviewFading', 1);

  //AudioRepeat aka VoicePassthrough
  VoicePassthrough := ReadArrayIndex(Switch, IniFile, 'Sound', 'VoicePassthrough', 0);

  // ReplayGain aka MusicAutoGain
  MusicAutoGain := ReadArrayIndex(Switch, IniFile, 'Sound', 'MusicAutoGain', 2);

  SoundFont := IniFile.ReadString('Sound', 'SoundFont', '');

  //lyrics
  Self.NoteLines := ReadArrayIndex(Switch, IniFile, 'Lyrics', 'NoteLines', 0);
  Self.LyricsFont := ReadArrayIndex(ILyricsFont, IniFile, 'Lyrics', 'Font', 0);
  Self.LyricsEffect := ReadArrayIndex(ILyricsEffect, IniFile, 'Lyrics', 'Effect', 2);
  Self.LyricsTransparency := ReadArrayIndex(ILyricsAlpha, IniFile, 'Lyrics', 'Transparency', 19);
  Self.LyricsSingColor := IniFile.ReadString('Lyrics', 'SingColor', PlayerColorHex[Self.GetPlayerColorIndex('Magenta') - 1]);
  Self.LyricsSingOutlineColor := IniFile.ReadString('Lyrics', 'SingOutlineColor', IHexOColor[0]);
  Self.LyricsCurrentColor := IniFile.ReadString('Lyrics', 'CurrentColor', IHexGrayColor[8]);
  Self.LyricsCurrentOutlineColor := IniFile.ReadString('Lyrics', 'CurrentOutlineColor', IHexOColor[0]);
  Self.LyricsNextColor := IniFile.ReadString('Lyrics', 'NextColor', IHexGrayColor[7]);
  Self.LyricsNextOutlineColor := IniFile.ReadString('Lyrics', 'NextOutlineColor', IHexOColor[0]);

  // Jukebox
  Self.JukeboxSongMenu := ReadArrayIndex(Switch, IniFile, 'Jukebox', 'JukeboxSongMenu', IGNORE_INDEX, 'Off');
  Self.JukeboxTimebarMode := ReadArrayIndex(IJukeboxTimebarMode, IniFile, 'Jukebox', 'JukeboxTimebarMode', IGNORE_INDEX, 'Current');
  Self.JukeboxRepeatSongList := ReadArrayIndex(Switch, IniFile, 'Jukebox', 'JukeboxRepeatSongList', IGNORE_INDEX, 'Off');
  Self.JukeboxRandomMode := ReadArrayIndex(Switch, IniFile, 'Jukebox', 'JukeboxRandomMode', IGNORE_INDEX, 'Off');
  Self.JukeboxOrderMode := ReadArrayIndex(IJukeboxOrderMode, IniFile, 'Jukebox', 'JukeboxOrderMode', IGNORE_INDEX, 'Title');
  Self.JukeboxShowLyrics := ReadArrayIndex(Switch, IniFile, 'Jukebox', 'JukeboxShowLyrics', IGNORE_INDEX, 'On');

  // JukeboxLyrics
  Self.JukeboxOffset := IniFile.ReadInteger('JukeboxLyrics', 'Position', 100);
  Self.JukeboxFont := ReadArrayIndex(ILyricsFont, IniFile, 'JukeboxLyrics', 'Font', 2);
  Self.JukeboxEffect := ReadArrayIndex(ILyricsEffect, IniFile, 'JukeboxLyrics', 'Effect', 2);
  Self.JukeboxTransparency := ReadArrayIndex(ILyricsAlpha, IniFile, 'JukeboxLyrics', 'Transparency', 19);
  Self.JukeboxSingColor := IniFile.ReadString('JukeboxLyrics', 'SingColor', PlayerColorHex[Self.GetPlayerColorIndex('Magenta') - 1]);
  Self.JukeboxSingOutlineColor := IniFile.ReadString('JukeboxLyrics', 'SingOutlineColor', IHexOColor[1]);
  Self.JukeboxCurrentColor := IniFile.ReadString('JukeboxLyrics', 'CurrentColor', IHexGrayColor[1]);
  Self.JukeboxCurrentOutlineColor := IniFile.ReadString('JukeboxLyrics', 'CurrentOutlineColor', IHexOColor[1]);
  Self.JukeboxNextColor := IniFile.ReadString('JukeboxLyrics', 'NextColor', IHexGrayColor[1]);
  Self.JukeboxNextOutlineColor := IniFile.ReadString('JukeboxLyrics', 'NextOutlineColor', IHexOColor[1]);

  // DefaultEncoding
  DefaultEncoding := ParseEncoding(IniFile.ReadString('Lyrics', 'Encoding', ''), encAuto);

  LoadThemes(IniFile);

  LoadInputDeviceCfg(IniFile);
  Self.LoadMicrophones(IniFile);
  Self.Debug := ReadArrayIndex(Switch, IniFile, 'Advanced', 'Debug', 0);
  Self.Oscilloscope := ReadArrayIndex(Switch, IniFile, 'Advanced', 'Oscilloscope', 0);
  VisualizerOption := ReadArrayIndex(IVisualizer, IniFile, 'Graphics', 'Visualization', IGNORE_INDEX, 'Off');
  Self.EffectSing := ReadArrayIndex(Switch, IniFile, 'Advanced', 'EffectSing', IGNORE_INDEX, 'On');
  Self.AskBeforeExit := ReadArrayIndex(Switch, IniFile, 'Advanced', 'AskBeforeExit', IGNORE_INDEX, 'On');
  OnSongClick := ReadArrayIndex(IOnSongClick, IniFile, 'Advanced', 'OnSongClick', IGNORE_INDEX, 'Sing');
  Self.LineBonus := ReadArrayIndex(Switch, IniFile, 'Advanced', 'LineBonus', 1);
  Self.PartyPopup := ReadArrayIndex(Switch, IniFile, 'Advanced', 'PartyPopup', IGNORE_INDEX, 'On');
  Self.SingScores := ReadArrayIndex(Switch, IniFile, 'Advanced', 'SingScores', IGNORE_INDEX, 'Off');
  TopScores := ReadArrayIndex(ITopScores, IniFile, 'Advanced', 'TopScores', IGNORE_INDEX, 'All players');

  // SyncTo
  SyncTo := ReadArrayIndex(ISyncTo, IniFile, 'Advanced', 'SyncTo', Ord(stMusic));

  // SingTimebarMode
  SingTimebarMode := ReadArrayIndex(ISingTimebarMode, IniFile, 'Advanced', 'SingTimebarMode', IGNORE_INDEX, 'Remaining');

  // WebCam
  WebCamID := IniFile.ReadInteger('Webcam', 'ID', 0);
  WebCamResolution := ReadArrayIndex(IWebcamResolution, IniFile, 'Webcam', 'Resolution', IGNORE_INDEX, '1280x720');
  if (WebCamResolution = -1) then
    WebcamResolution := 0;
  Self.WebCamFlip := ReadArrayIndex(Switch, IniFile, 'Webcam', 'Flip', IGNORE_INDEX, 'On');
  WebCamBrightness := ReadArrayIndex(IWebcamBrightness, IniFile, 'Webcam', 'Brightness', IGNORE_INDEX, '0');
  WebCamEffect := IniFile.ReadInteger('Webcam', 'Effect', 0);

  for Filter in TRandomSongFilter do
  begin
    Self.RandomSongFilters[Filter] := Max(0, IniFile.ReadInteger('RandomSong', RandomSongFilterNames[Filter], 0));
    if Filter <> rsfNoOld then
      Self.RandomSongFilters[Filter] := Min(1, Self.RandomSongFilters[Filter])
    else
    begin
      I := High(IRandomSongYears);
      while (I > 0) and (IRandomSongYears[I] <> Self.RandomSongFilters[Filter]) do
        Dec(I);
      Self.RandomSongFilters[Filter] := I;
    end;
  end;

  for I := 0 to MaxProfiles do
  begin
      ProfilesColors[I] := Self.GetDefaultPlayerColor(0) - 1;
      Profile := SplitString(IniFile.ReadString('Profiles', 'Profile' + IntToStr(I + 1), ''), '|');
      if (Length(Profile) = 4) and (Trim(Profile[0]) <> '') then //profiles without name are free and keep the default values
      begin
        ProfilesNames[I] := Profile[0];
        ProfilesColors[I] := StrToInt(Profile[1]);
        ProfilesLevels[I] := StrToInt(Profile[2]);
        ProfilesAvatars[I] := Profile[3];
      end
  end;

  LoadPaths(IniFile);

  TranslateOptionValues;

  IniFile.Free;
end;

procedure TIni.Save;
var
  IniFile: TIniFile;
begin
  try
  begin
    if (Filename.IsFile and Filename.IsReadOnly) then
    begin
      Log.LogError('Config-file is read-only', 'TIni.Save');
      Exit;
    end;

  IniFile := TIniFile.Create(Filename.ToNative);

  // Players
  IniFile.WriteString('General', 'Players', IPlayers[Players]);

  // Difficulty
  IniFile.WriteString('General', 'Difficulty', IDifficulty[Difficulty]);

  // Language
  IniFile.WriteString('General', 'Language', ILanguage[Language]);

  IniFile.WriteString('General', 'ShowDuets', IShowDuets[Self.ShowDuets]);
  // Tabs
  IniFile.WriteString('General', 'Tabs', Switch[Tabs]);

  // SongMenu
  IniFile.WriteString('General', 'SongMenu', ISongMenuMode[Ord(SongMenu)]);

  // Sorting
  IniFile.WriteString('General', 'Sorting', ISorting[Sorting]);

  // Show Scores
  IniFile.WriteString('General', 'ShowScores', IShowScores[ShowScores]);
  IniFile.WriteString('General', 'FindUnsetMedley', Switch[Self.FindUnsetMedley]);

  // MaxFramerate
  IniFile.WriteInteger('Graphics', 'MaxFramerate', MaxFramerate);

  // Screens
  IniFile.WriteString('Graphics', 'Screens', IScreens[Screens]);
  IniFile.WriteString('Graphics', 'Split', Switch[Split]);

  // FullScreen
  IniFile.WriteString('Graphics', 'FullScreen', IFullScreen[FullScreen]);

  // Visualization
  IniFile.WriteString('Graphics', 'Visualization', IVisualizer[VisualizerOption]);

  // Resolution
  IniFile.WriteString('Graphics', 'Resolution', GetResolution);
  IniFile.WriteString('Graphics', 'ResolutionFullscreen', GetResolutionFullscreen);
  IniFile.WriteString('Graphics', 'EffectSing', Switch[EffectSing]);
  IniFile.WriteString('Graphics', 'ScreenFade', Switch[ScreenFade]);

  // TextureSize
  IniFile.WriteString('Graphics', 'TextureSize', ITextureSize[TextureSize]);

  // Movie Size
  IniFile.WriteString('Graphics', 'MovieSize', IMovieSize[MovieSize]);
  IniFile.WriteString('Graphics', 'VideoPreview', Switch[VideoPreview]);
  IniFile.WriteString('Graphics', 'VideoEnabled', Switch[VideoEnabled]);
  IniFile.WriteString('Sound', 'ClickAssist', Switch[ClickAssist]);
  IniFile.WriteString('Sound', 'BeatClick', Switch[BeatClick]);
  IniFile.WriteString('Sound', 'AudioOutputBufferSize', IAudioOutputBufferSize[AudioOutputBufferSizeIndex]);
  IniFile.WriteString('Sound', 'BackgroundMusic', Percentage[MusicVolume]);
  IniFile.WriteString('Sound', 'SongVolume', Percentage[SongVolume]);

  // PreviewFading
  IniFile.WriteString('Sound', 'PreviewFading', IPreviewFading[PreviewFading]);
  IniFile.WriteString('Sound', 'SavePlayback', Switch[SavePlayback]);
  IniFile.WriteString('Sound', 'VoicePassthrough', Switch[VoicePassthrough]);
  IniFile.WriteString('Sound', 'MusicAutoGain', Switch[MusicAutoGain]);

  //lyrics
  IniFile.WriteString('Lyrics', 'NoteLines', Switch[Self.NoteLines]);
  IniFile.WriteString('Lyrics', 'Font', ILyricsFont[Self.LyricsFont]);
  IniFile.WriteString('Lyrics', 'Effect', ILyricsEffect[Self.LyricsEffect]);
  IniFile.WriteString('Lyrics', 'Transparency', ILyricsAlpha[Self.LyricsTransparency]);
  IniFile.WriteString('Lyrics', 'SingColor', Self.LyricsSingColor);
  IniFile.WriteString('Lyrics', 'SingOutlineColor', Self.LyricsSingOutlineColor);
  IniFile.WriteString('Lyrics', 'CurrentColor', Self.LyricsCurrentColor);
  IniFile.WriteString('Lyrics', 'CurrentOutlineColor', Self.LyricsCurrentOutlineColor);
  IniFile.WriteString('Lyrics', 'NextColor', Self.LyricsNextColor);
  IniFile.WriteString('Lyrics', 'NextOutlineColor', Self.LyricsNextOutlineColor);

  // JukeboxLyrics
  IniFile.WriteInteger('JukeboxLyrics', 'Position', Self.JukeboxOffset);
  IniFile.WriteString('JukeboxLyrics', 'Font', ILyricsFont[Self.JukeboxFont]);
  IniFile.WriteString('JukeboxLyrics', 'Effect', ILyricsEffect[Self.JukeboxEffect]);
  IniFile.WriteString('JukeboxLyrics', 'Transparency', ILyricsAlpha[Self.JukeboxTransparency]);
  IniFile.WriteString('JukeboxLyrics', 'SingColor', Self.JukeboxSingColor);
  IniFile.WriteString('JukeboxLyrics', 'SingOutlineColor', Self.JukeboxSingOutlineColor);
  IniFile.WriteString('JukeboxLyrics', 'CurrentColor', Self.JukeboxCurrentColor);
  IniFile.WriteString('JukeboxLyrics', 'CurrentOutlineColor', Self.JukeboxCurrentOutlineColor);
  IniFile.WriteString('JukeboxLyrics', 'NextColor', Self.JukeboxNextColor);
  IniFile.WriteString('JukeboxLyrics', 'NextOutlineColor', Self.JukeboxNextOutlineColor);

  //Encoding default
  IniFile.WriteString('Lyrics', 'Encoding', EncodingName(DefaultEncoding));

  // Theme
  IniFile.WriteString('Themes', 'Theme', ITheme[Theme]);

  // Skin
  IniFile.WriteString('Themes', 'Skin', UThemes.Theme.Themes[Theme].Skins[Self.Skin]);

  // Color
  IniFile.WriteString('Themes', 'Color', IColor[Color]);

  SaveInputDeviceCfg(IniFile);
  Self.SaveMicrophones(IniFile);
  IniFile.WriteString('Advanced', 'Debug', Switch[Debug]);
  IniFile.WriteString('Advanced', 'Oscilloscope', Switch[Oscilloscope]);
  IniFile.WriteString('Advanced', 'AskBeforeExit', Switch[AskBeforeExit]);
  IniFile.WriteString('Advanced', 'OnSongClick', IOnSongClick[OnSongClick]);
  IniFile.WriteString('Advanced', 'LineBonus', Switch[LineBonus]);
  IniFile.WriteString('Advanced', 'PartyPopup', Switch[PartyPopup]);
  IniFile.WriteString('Advanced', 'SingScores', Switch[SingScores]);
  IniFile.WriteString('Advanced', 'TopScores', ITopScores[TopScores]);

  //SyncTo
  IniFile.WriteString('Advanced', 'SyncTo', ISyncTo[SyncTo]);

  // SingTimebarMode
  IniFile.WriteString('Advanced', 'SingTimebarMode', ISingTimebarMode[SingTimebarMode]);
  IniFile.WriteString('Jukebox', 'JukeboxSongMenu', Switch[JukeboxSongMenu]);
  IniFile.WriteString('Jukebox', 'JukeboxTimebarMode', IJukeboxTimebarMode[JukeboxTimebarMode]);
  IniFile.WriteString('Jukebox', 'JukeboxRepeatSongList', Switch[JukeboxRepeatSongList]);
  IniFile.WriteString('Jukebox', 'JukeboxRandomMode', Switch[JukeboxRandomMode]);
  IniFile.WriteString('Jukebox', 'JukeboxOrderMode', IJukeboxOrderMode[JukeboxOrderMode]);
  IniFile.WriteString('Jukebox', 'JukeboxShowLyrics', Switch[JukeboxShowLyrics]);

  // Directories (add a template if section is missing)
  // Note: Value must be ' ' and not '', otherwise no key is generated on Linux
  if (not IniFile.SectionExists('Directories')) then
    IniFile.WriteString('Directories', 'SongDir1', ' ');

  if (not IniFile.ValueExists('Directories', 'WebScoresDir')) then
    IniFile.WriteString('Directories', 'WebScoresDir', ' ');

  end
  except
    On e :Exception do begin
      Log.LogWarn('Saving InputDeviceConfig failed: ' + e.Message, 'UIni.Save');
    end;
  end;
end;

procedure TIni.SaveRandomSongFilters();
var
  IniFile: TIniFile;
  Filter: TRandomSongFilter;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);
    for Filter in TRandomSongFilter do
      if Filter = rsfNoOld then
        IniFile.WriteInteger('RandomSong', RandomSongFilterNames[Filter], IRandomSongYears[Self.RandomSongFilters[Filter]])
      else
        IniFile.WriteInteger('RandomSong', RandomSongFilterNames[Filter], Self.RandomSongFilters[Filter]);
    IniFile.Free();
  end;
end;

procedure TIni.SaveNames;
var
  IniFile: TIniFile;
  I:       integer;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    //Name Templates for Names Mod
    for I := 0 to High(Name) do
      IniFile.WriteString('Name', 'P' + IntToStr(I+1), Name[I]);
    for I := 0 to High(NameTeam) do
      IniFile.WriteString('NameTeam', 'T' + IntToStr(I+1), NameTeam[I]);
    for I := 0 to High(NameTemplate) do
      IniFile.WriteString('NameTemplate', 'Name' + IntToStr(I+1), NameTemplate[I]);

    IniFile.Free;
  end;
end;

procedure TIni.SaveLevel;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    // Difficulty
    IniFile.WriteString('General', 'Difficulty', IDifficulty[Difficulty]);

    IniFile.Free;
  end;
end;

procedure TIni.SaveJukeboxSongMenu;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);
    IniFile.WriteString('Jukebox', 'JukeboxSongMenu', Switch[JukeboxSongMenu]);
    IniFile.Free;
  end;
end;


procedure TIni.SaveShowWebScore;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    // ShowWebScore
    IniFile.WriteString('General', 'ShowWebScore', DllMan.Websites[ShowWebScore].Name);

    IniFile.Free;
  end;
end;


procedure TIni.SavePlayers(
  TotalNumber: integer;
  Names: array of UTF8String;
  Colors: array of integer;
  Levels: array of integer;
  AvatarButtonsMd5: array of string;
  Avatars: array of integer;
  Microphones: array of integer
);
var
  IniFile: TIniFile;
  I, J: integer;
  PlayerNumber: string;
begin
  Self.Players := TotalNumber;
  for I := 0 to IMaxPlayerCount - 1 do
  begin
    Self.Name[I] := Names[I];
    Self.PlayerAvatar[I] := AvatarButtonsMd5[Avatars[I]];
    Self.PlayerColor[I] := Colors[I];
    Self.PlayerLevel[I] := Levels[I];
    Self.SingColor[I] := Colors[I];
    if I < StrToInt(IPlayers[TotalNumber]) then //the other players keep their microphones for the next time
      Self.PlayersMicrophones[I] := Microphones[I];
  end;
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);
    IniFile.WriteString('General', 'Players', IPlayers[Players]);
    for I := 1 to IMaxPlayerCount do
    begin
      J := I - 1;
      PlayerNumber := 'P' + IntToStr(I);
      IniFile.WriteString('Name', PlayerNumber, Self.Name[J]);
      IniFile.WriteString('PlayerAvatar', PlayerNumber, Self.PlayerAvatar[J]);
      IniFile.WriteString('PlayerColor', PlayerNumber, IntToStr(Self.PlayerColor[J]));
      IniFile.WriteInteger('PlayerLevel', PlayerNumber, Levels[J]);
      IniFile.WriteInteger('PlayerMicrophone', PlayerNumber, Self.PlayersMicrophones[J]);
    end;
    IniFile.Free();
  end;
end;

procedure TIni.SaveProfiles(
  Names: array of UTF8String;
  Colors: array of integer;
  Levels: array of integer;
  Avatars: array of string
);
var
  IniFile: TIniFile;
  I: integer;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative());
    for I := 0 to MaxProfiles do
    begin
      if Trim(Names[I]) = '' then //a profile without name is deleted, so restore its default values
      begin
        Names[I] := '';
        Colors[I] := Self.GetDefaultPlayerColor(0) - 1;
        Levels[I] := 0;
        Avatars[I] := '';
      end;
      if //the player with the number of an edited profile uses it
        (I < IMaxPlayerCount)
        and (Names[I] <> '')
        and (
          (Names[I] <> Self.ProfilesNames[I])
          or (Colors[I] <> Self.ProfilesColors[I])
          or (Levels[I] <> Self.ProfilesLevels[I])
          or (Avatars[I] <> Self.ProfilesAvatars[I])
        )
      then
      begin
        Self.Name[I] := Names[I];
        Self.PlayerColor[I] := Colors[I] + 1;
        Self.SingColor[I] := Self.PlayerColor[I];
        Self.PlayerLevel[I] := Levels[I];
        Self.PlayerAvatar[I] := Avatars[I];
        IniFile.WriteString('Name', 'P' + IntToStr(I + 1), Self.Name[I]);
        IniFile.WriteInteger('PlayerColor', 'P' + IntToStr(I + 1), Self.PlayerColor[I]);
        IniFile.WriteInteger('PlayerLevel', 'P' + IntToStr(I + 1), Self.PlayerLevel[I]);
        IniFile.WriteString('PlayerAvatar', 'P' + IntToStr(I + 1), Self.PlayerAvatar[I]);
      end;
      Self.ProfilesNames[I] := Names[I];
      Self.ProfilesColors[I] := Colors[I];
      Self.ProfilesLevels[I] := Levels[I];
      Self.ProfilesAvatars[I] := Avatars[I];
      IniFile.WriteString('Profiles', 'Profile' + IntToStr(I + 1), Names[I] + '|' + IntToStr(Colors[I]) + '|' + IntToStr(Levels[I]) + '|' + Avatars[I]);
    end;
    IniFile.Free();
  end;
end;

procedure TIni.SaveTeamColors;
var
  IniFile: TIniFile;
  I: integer;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    //Colors for Names Mod
    for I := 1 to 3 do
      IniFile.WriteString('TeamColor', 'T' + IntToStr(I), IntToStr(TeamColor[I-1]));

    IniFile.Free;
  end;
end;

procedure TIni.SaveSoundFont(Name: string);
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    IniFile.WriteString('Sound', 'SoundFont', Name);

    IniFile.Free;
  end;
end;

procedure TIni.SaveWebcamSettings;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);
    IniFile.WriteInteger('Webcam', 'ID', WebCamID);
    IniFile.WriteString('Webcam', 'Resolution', IWebcamResolution[WebcamResolution]);
    IniFile.WriteString('Webcam', 'Flip', Switch[WebcamFlip]);
    IniFile.WriteString('Webcam', 'Brightness', IWebcamBrightness[WebcamBrightness]);
    IniFile.WriteInteger('Webcam', 'Effect', WebcamEffect);
    IniFile.Free;
  end;

end;

procedure TIni.SaveSingTimebarMode;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    // Players
    IniFile.WriteString('Advanced', 'SingTimebarMode', ISingTimebarMode[SingTimebarMode]);

    IniFile.Free;
  end;
end;

procedure TIni.SaveJukeboxTimebarMode;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    // Players
    IniFile.WriteString('Jukebox', 'JukeboxTimebarMode', IJukeboxTimebarMode[JukeboxTimebarMode]);

    IniFile.Free;
  end;
end;

procedure TIni.SaveJukeboxRepeatSongList;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);
    IniFile.WriteString('Jukebox', 'JukeboxRepeatSongList', Switch[JukeboxRepeatSongList]);
    IniFile.Free;
  end;
end;


procedure TIni.SaveJukeboxRandomMode;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);
    IniFile.WriteString('Jukebox', 'JukeboxRandomMode', Switch[JukeboxRandomMode]);
    IniFile.Free;
  end;
end;

procedure TIni.SaveJukeboxOrderMode;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    // Players
    IniFile.WriteString('Jukebox', 'JukeboxOrderMode', IJukeboxOrderMode[JukeboxOrderMode]);

    IniFile.Free;
  end;
end;

procedure TIni.SaveJukeboxShowLyrics;
var
  IniFile: TIniFile;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);
    IniFile.WriteString('Jukebox', 'JukeboxShowLyrics', Switch[JukeboxShowLyrics]);
    IniFile.Free;
  end;
end;

procedure TIni.SaveSongdirs;
var
  I, J: integer;
  IniFile: TIniFile;
  CurrentPath: IPath;
  PathStrings: TStringList;
begin
  if not Filename.IsReadOnly() then
  begin
    IniFile := TIniFile.Create(Filename.ToNative);

    //Delete all Songdirs in file
    PathStrings := TStringList.Create();
    IniFile.ReadSection('Directories', PathStrings);
    for I := 0 to PathStrings.Count - 1 do
      if (Pos('SONGDIR', UpperCase(PathStrings[I])) = 1) then
        IniFile.DeleteKey('Directories', PathStrings[I]);

    // Save new Songdirs
    for I := 0 to UPathUtils.SongPaths.Count-1 do
    begin
      J := I + 1;
      CurrentPath := UPathUtils.SongPaths[I] as IPath;
      IniFile.WriteString('Directories', 'SongDir' + J.ToString(), CurrentPath.GetPath().ToUTF8());
    end;

    IniFile.Free;
  end;
end;

function TIni.SetResolution(ResolutionString: string; RemoveCurrent: boolean; NoSave: boolean): boolean;
  var
    Index: integer;
    Dirty: boolean;
begin
  Result := false;
  Dirty := false;

  // check if current resolution is custom and then remove anyway (no matter what RemoveCurrent is set)
  if (Resolution >= 0) then
  begin
    Index := GetArrayIndex(IResolutionCustom, IResolution[Resolution]);
    if Index >= 0 then
    begin
      StringDeleteFromArray(IResolutionCustom, Index);
      StringDeleteFromArray(IResolution, Resolution);
    end;
  end;

  Index := GetArrayIndex(IResolution, ResolutionString);
  if not NoSave and (Resolution <> Index) then Dirty := true;
  if (Resolution >= 0) and (RemoveCurrent) then StringDeleteFromArray(IResolution, Resolution);
  if Index < 0 then
  begin
    SetLength(IResolution, Length(IResolution) + 1);
    IResolution[High(IResolution)] := ResolutionString;
    index := High(IResolution);
    Result := true;

    if GetArrayIndex(IResolutionCustom, ResolutionString) < 0 then
    begin
      SetLength(IResolutionCustom, Length(IResolutionCustom) + 1);
      IResolutionCustom[High(IResolutionCustom)] := ResolutionString;
    end;
  end;

  if SetResolution(index) and Dirty then
  begin
    Log.LogStatus('Resolution overridden to: ' + ResolutionString, 'Video');
    Save();
  end;
end;

function TIni.SetResolution(w,h: integer; RemoveCurrent: boolean; NoSave: boolean): boolean;
begin

  // hacky fix to support multiplied resolution (in width) in multiple screen setup (Screens=2 and more)
  // TODO: RattleSN4K3: Improve the way multiplied screen resolution is applied and stored (see UGraphics::InitializeScreen; W := W * Screens)
  if (Screens > 0) and not ((Params.Split = spmSplit ) or (Split > 0)) then w := w div (Screens+1) // integral div
  else if (Params.Screens > 0) and not ((Params.Split = spmSplit ) or (Split > 0)) then w := w div (Params.Screens+1);

  Result := SetResolution(BuildResolutionString(w, h), RemoveCurrent, NoSave);
end;

function TIni.SetResolution(index: integer): boolean;
begin
  Result := false;
  if (index >= 0) and (index < Length(IResolution)) then
  begin
      Resolution := index;
      Result := true;
  end;
end;

function TIni.GetResolution(): string;
begin
  if Resolution >= 0 then Result := IResolution[Resolution]
  else if Length(IResolution) = 0 then Result := DEFAULT_RESOLUTION
  else Result := IResolution[0];
end;

function TIni.GetResolution(out w,h: integer): string;
begin
  Result := GetResolution();
  ParseResolutionString(Result, w, h);

  // hacky fix to support multiplied resolution (in width) in multiple screen setup (Screens=2 and more)
  // TODO: RattleSN4K3: Improve the way multiplied screen resolution is applied and stored (see UGraphics::InitializeScreen; W := W * Screens)
  if (Screens > 0) and not ((Params.Split = spmSplit ) or (Split > 0)) then w := w * (Screens+1)
  else if (Params.Screens > 0) and not ((Params.Split = spmSplit ) or (Split > 0)) then w := w * (Params.Screens+1);
end;

function TIni.GetResolution(index: integer; out ResolutionString: string): boolean;
begin
  Result := false;
  if (index >= 0) and (index < Length(IResolution)) then
  begin
      ResolutionString := IResolution[index];
      Result := true;
  end;
end;

function TIni.GetResolutionFullscreen(): string;
begin
  if ResolutionFullscreen >= 0 then Result := IResolutionFullScreen[ResolutionFullscreen]
  else if Length(IResolutionFullScreen) = 0 then Result := DEFAULT_RESOLUTION
  else Result := IResolutionFullScreen[0];
end;

function TIni.GetResolutionFullscreen(out w,h: integer): string;
begin
  Result := GetResolutionFullscreen();
  ParseResolutionString(Result, w, h);
end;

function TIni.GetResolutionFullscreen(index: integer; out ResolutionString: string): boolean;
begin
  Result := false;
  if (index >= 0) and (index < Length(IResolutionFullScreen)) then
  begin
      ResolutionString := IResolutionFullScreen[index];
      Result := true;
  end;
end;

procedure TIni.ClearCustomResolutions();
  var
    Index, i, custom: integer;
    ResString: string;
begin
  if Resolution < 0 then Exit;

  // check if current resolution is a custom one
  ResString := IResolution[Resolution];
  Index := GetArrayIndex(IResolutionCustom, ResString);
  for i := High(IResolutionCustom) downto 0 do
  begin
    custom := GetArrayIndex(IResolution, IResolutionCustom[i]);
    if (custom >= 0) and (Index <> i) then
    begin
      StringDeleteFromArray(IResolution, custom);
      StringDeleteFromArray(IResolutionCustom, i);
    end;
  end;

  // update index
  Resolution := GetArrayIndex(IResolution, ResString);
end;

function TIni.GetPlayerColorIndex(const Name: UTF8String): integer;
begin
  Result := GetArrayIndex(PlayerColors, Name) + 1;
  if Result = 0 then
    raise Exception.Create('Unknown palette color: ' + Name);
end;

function TIni.GetDefaultPlayerColor(Player: integer): integer;
begin
  Result := Self.GetPlayerColorIndex(DefaultPlayerColorNames[Player]);
end;

function TIni.GetFreePlayerColor(ColorIndex, Current, Step: integer; const UsedColors: array of integer): integer;
var
  I: integer;
  Used: boolean;
begin
  Result := ColorIndex;
  repeat
    if Result > Length(PlayerColors) then
      Result := 1
    else if Result < 1 then
      Result := Length(PlayerColors);

    Used := false;
    for I := 0 to High(UsedColors) do
      if (I <> Current) and (UsedColors[I] = Result) then
        Used := true;

    if Used then
      Result := Result + Step;
  until not Used;
end;

end.
