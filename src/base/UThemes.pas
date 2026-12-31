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

unit UThemes;

interface

{$MODE OBJFPC}

{$I switches.inc}

uses
  IniFiles,
  SysUtils,
  Classes,
  UCommon,
  ULog,
  UIni,
  USkins,
  UTexture,
  UPath;

type
  TBackgroundType =
    (bgtNone, bgtColor, bgtTexture, bgtVideo, bgtFade, bgtAuto);

const
  DefaultTheme = 'Xenon';
  BGT_Names: array [TBackgroundType] of string =
    ('none', 'color', 'texture', 'video', 'fade', 'auto');

type
  TThemeBackground = record
    BGType: TBackgroundType;
    Color:  TRGB;
    Tex:    string;
    Alpha:  real;
  end;

const
  //Defaul Background for Screens w/o Theme
  DEFAULT_BACKGROUND: TThemeBackground = (
    BGType: bgtColor;
    Color:  (R:1; G:1; B:1);
    Tex:    '';
    Alpha:  1.0
  );

type
  TThemePosition = record
    X: integer;
    Y: integer;
    H: integer;
    W: integer;
  end;

  TThemeStatic = record
    X:      integer;
    Y:      integer;
    Z:      real;
    W:      integer;
    H:      integer;
    PaddingX: integer;
    PaddingY: integer;
    Color:  string;
    ColR:   real;
    ColG:   real;
    ColB:   real;
    Tex:    string;
    Typ:    TTextureType;
    TexX1:  real;
    TexY1:  real;
    TexX2:  real;
    TexY2:  real;
    Alpha:  real;
    //Reflection
    Reflection:           boolean;
    Reflectionspacing:    real;
  end;
  AThemeStatic = array of TThemeStatic;

  TThemeText = record
    X:      integer;
    Y:      integer;
    W:      integer;
    Z:      real;
    Color:   string;
    DColor:  string;
    ColR:   real;
    ColG:   real;
    ColB:   real;
    DColR:   real;
    DColG:   real;
    DColB:   real;
    Font:   integer;
    Size:   integer;
    Align:  integer;
    Text:   UTF8String;
    Writable: boolean; // true -> add a blink char (|) at the end
    //Reflection
    Reflection:           boolean;
    ReflectionSpacing:    real;
  end;
  AThemeText = array of TThemeText;

  TThemeButton = record
    Text:   AThemeText;
    X:      integer;
    Y:      integer;
    Z:      real;
    W:      integer;
    H:      integer;
    Color:  string;
    ColR:   real;
    ColG:   real;
    ColB:   real;
    Int:    real;
    DColor: string;
    DColR:  real;
    DColG:  real;
    DColB:  real;
    DInt:   real;
    Tex:    string;
    Typ:    TTextureType;

    Visible: boolean;

    //Reflection Mod
    Reflection:           boolean;
    Reflectionspacing:    real;
    //Fade Mod
    SelectH:    integer;
    SelectW:    integer;
    Fade:       boolean;
    FadeText:   boolean;
    DeSelectReflectionspacing : real;
    FadeTex:    string;
    FadeTexPos: integer;

    Description: UTF8String; //shown in the text TextDescription of the screen when the button is selected
  end;

  TThemeSelectSlide = record
    Tex:    string;
    Typ:    TTextureType;
    TexSBG: string;
    TypSBG: TTextureType;
    X:      integer;
    Y:      integer;
    W:      integer;
    H:      integer;
    Z:      real;
    SBGW:   integer;

    TextSize: integer;

    ShowArrows:boolean;
    OneItemOnly:boolean;

    Text:   UTF8String;
    ColR,  ColG,  ColB,  Int:     real;
    DColR, DColG, DColB, DInt:    real;
    TColR,  TColG,  TColB,  TInt:     real;
    TDColR, TDColG, TDColB, TDInt:    real;
    SBGColR,  SBGColG,  SBGColB,  SBGInt:     real;
    SBGDColR, SBGDColG, SBGDColB, SBGDInt:    real;
    STColR,  STColG,  STColB,  STInt:     real;
    STDColR, STDColG, STDColB, STDInt:    real;
    SkipX:    integer;
  end;

  TThemeEqualizer = record
    Visible: boolean;
    Direction: boolean;
    Alpha: real;
    X: integer;
    Y: integer;
    Z: real;
    W: integer;
    H: integer;
    Space: integer;
    Bands: integer;
    Length: integer;
    ColR, ColG, ColB: real;
    Reflection:           boolean;
    Reflectionspacing:    real;
  end;

  TThemeBasic = class
    Background:       TThemeBackground;
    Text:             AThemeText;
    Statics:           AThemeStatic;
  end;

  TThemeAvatarList = record
    Avatar: TThemeButton; //its position is from the frame of the screen
    Count: integer; //visible avatars
    Distance: integer;
  end;

  TThemeSong = class(TThemeBasic)
    TextNoSongs: TThemeText;
    TextArtist: TThemeText;
    TextNumber: TThemeText;
    TextTitle: TThemeText;
    TextYear: TThemeText;
    TextCreator: TThemeText;
    TextFixer: TThemeText;
    SearchIcon: TThemeStatic;
    SearchText: TThemeText;
    SearchTextPlaceholder: TThemeText;
    TextShortcuts: TThemeText;
    TextShortcutsLeft: TThemeText;
    TextShortcutsKey: TThemeText;

    //Song icons
    VideoIcon: TThemeStatic;
    MedleyIcon: TThemeStatic;
    CalculatedMedleyIcon: TThemeStatic;
    DuetIcon: TThemeStatic;
    RapIcon: TThemeStatic;
    CreatorIcon: TThemeStatic;
    FixerIcon: TThemeStatic;
    UnvalidatedIcon: TThemeStatic;

    //Show Cat in TopLeft Mod
    TextCat:          TThemeText;

    SongSelectionUp: TThemeStatic;
    SongSelectionDown: TThemeStatic;
    Equalizer: TThemeEqualizer;

    //Cover Mod
    Cover: record
      X: integer;
      Y: integer;
      Z: integer;
      W: integer;
      H: integer;
      Rows: integer;
      Cols: integer;
      Padding: integer;
      Reflections: boolean;
      ReflectionSpacing: integer;
      ZoomThumbH: integer;
    end;

    MainCover: TThemeStatic;

    //List Song Mod
    ListCover: record
      X: integer;
      Y: integer;
      Z: integer;
      W: integer;
      H: integer;
      Padding: integer;
      Reflection: boolean;
      ReflectionSpacing: integer;
      Typ:    TTextureType;
      Tex: string;
      DTex: string;
      Color:  string;
      DColor:  string;
      ColR, ColG, ColB: real;
      DColR, DColG, DColB: real;
    end;

    //Party and Non Party specific Statics and Texts
    StaticParty:    AThemeStatic;
    TextParty:      AThemeText;

    StaticNonParty: AThemeStatic;
    TextNonParty:   AThemeText;

    InfoMessageText: TThemeText;
    InfoMessageBG:   TThemeStatic;

    //Ranking Song Screen
    TextMyScores:         TThemeText;
    TextWebsite:          TThemeText;
    TextUserLocalScore1:  TThemeText;
    TextUserLocalScore2:  TThemeText;
    TextUserLocalScore3:  TThemeText;
    TextLocalScore1:      TThemeText;
    TextLocalScore2:      TThemeText;
    TextLocalScore3:      TThemeText;
    TextUserOnlineScore1: TThemeText;
    TextUserOnlineScore2: TThemeText;
    TextUserOnlineScore3: TThemeText;
    TextOnlineScore1:     TThemeText;
    TextOnlineScore2:     TThemeText;
    TextOnlineScore3:     TThemeText;

    //Party Mode
    StaticTeamJoker: TThemeStatic;

    TextPartyTime    : TThemeText;

    Static2PlayersDuetSingerP1: TThemeStatic;
    Static2PlayersDuetSingerP2: TThemeStatic;

    Static3PlayersDuetSingerP1: TThemeStatic;
    Static3PlayersDuetSingerP2: TThemeStatic;
    Static3PlayersDuetSingerP3: TThemeStatic;

    Static4PlayersDuetSingerP3: TThemeStatic;
    Static4PlayersDuetSingerP4: TThemeStatic;

    Static6PlayersDuetSingerP4: TThemeStatic;
    Static6PlayersDuetSingerP5: TThemeStatic;
    Static6PlayersDuetSingerP6: TThemeStatic;

    Text2PlayersDuetSingerP1:   TThemeText;
    Text2PlayersDuetSingerP2:   TThemeText;

    Text3PlayersDuetSingerP1:   TThemeText;
    Text3PlayersDuetSingerP2:   TThemeText;
    Text3PlayersDuetSingerP3:   TThemeText;
  end;

  TThemeSing = class(TThemeBasic)
    //TimeBar mod
    StaticTimeProgress:   TThemeStatic;
    TextTimeText      :   TThemeText;
    //eoa TimeBar mod
    Webcam: TThemePosition;

    StaticP1:         TThemeStatic;
    TextP1:           TThemeText;
    StaticP1ScoreBG:  TThemeStatic; //Static for ScoreBG
    TextP1Score:      TThemeText;
    StaticP1Avatar:   TThemeStatic;

    //moveable singbar mod
    StaticP1SingBar:         TThemeStatic;
    StaticP1ThreePSingBar:   TThemeStatic;
    StaticP1TwoPSingBar:     TThemeStatic;
    StaticP2RSingBar:        TThemeStatic;
    StaticP2MSingBar:        TThemeStatic;
    StaticP3SingBar:         TThemeStatic;
    //eoa moveable singbar

    //added for ps3 skin
    //game in 2/4 player modi
    StaticP1TwoP:         TThemeStatic;
    StaticP1TwoPAvatar:   TThemeStatic;
    StaticP1TwoPScoreBG:  TThemeStatic; //Static for ScoreBG
    TextP1TwoP:           TThemeText;
    TextP1TwoPScore:      TThemeText;
    //game in 3/6 player modi
    StaticP1ThreeP:         TThemeStatic;
    StaticP1ThreePAvatar:   TThemeStatic;
    StaticP1ThreePScoreBG:  TThemeStatic; //Static for ScoreBG
    TextP1ThreeP:           TThemeText;
    TextP1ThreePScore:      TThemeText;
    //eoa

    StaticP2R:        TThemeStatic;
    StaticP2RAvatar:  TThemeStatic;
    StaticP2RScoreBG: TThemeStatic; //Static for ScoreBG
    TextP2R:          TThemeText;
    TextP2RScore:     TThemeText;

    StaticP2M:        TThemeStatic;
    StaticP2MAvatar:  TThemeStatic;
    StaticP2MScoreBG: TThemeStatic; //Static for ScoreBG
    TextP2M:          TThemeText;
    TextP2MScore:     TThemeText;

    StaticP3R:        TThemeStatic;
    StaticP3RAvatar:  TThemeStatic;
    StaticP3RScoreBG: TThemeStatic; //Static for ScoreBG
    TextP3R:          TThemeText;
    TextP3RScore:     TThemeText;

    StaticDuetP1ThreeP:        TThemeStatic;
    StaticDuetP1ThreePAvatar:  TThemeStatic;
    TextDuetP1ThreeP:          TThemeText;
    StaticDuetP1ThreePScoreBG: TThemeStatic;
    TextDuetP1ThreePScore:     TThemeText;

    StaticDuetP2M:        TThemeStatic;
    StaticDuetP2MAvatar:  TThemeStatic;
    TextDuetP2M:          TThemeText;
    StaticDuetP2MScoreBG: TThemeStatic;
    TextDuetP2MScore:     TThemeText;

    StaticDuetP3R:        TThemeStatic;
    StaticDuetP3RAvatar:  TThemeStatic;
    TextDuetP3R:          TThemeText;
    StaticDuetP3RScoreBG: TThemeStatic;
    TextDuetP3RScore:     TThemeText;

    StaticDuetP1ThreePSingBar: TThemeStatic;
    StaticDuetP2MSingBar:      TThemeStatic;
    StaticDuetP3RSingBar:       TThemeStatic;

    //game in 4/6 player modi in 1 Screen
    StaticP1FourPSingBar: TThemeStatic;
    StaticP1FourP:        TThemeStatic;
    StaticP1FourPAvatar:  TThemeStatic;
    StaticP1FourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP1FourP:          TThemeText;
    TextP1FourPScore:     TThemeText;

    StaticP2FourPSingBar: TThemeStatic;
    StaticP2FourP:        TThemeStatic;
    StaticP2FourPAvatar:  TThemeStatic;
    StaticP2FourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP2FourP:          TThemeText;
    TextP2FourPScore:     TThemeText;

    StaticP3FourPSingBar: TThemeStatic;
    StaticP3FourP:        TThemeStatic;
    StaticP3FourPAvatar:  TThemeStatic;
    StaticP3FourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP3FourP:          TThemeText;
    TextP3FourPScore:     TThemeText;

    StaticP4FourPSingBar: TThemeStatic;
    StaticP4FourP:        TThemeStatic;
    StaticP4FourPAvatar:  TThemeStatic;
    StaticP4FourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP4FourP:          TThemeText;
    TextP4FourPScore:     TThemeText;

    StaticP1SixPSingBar: TThemeStatic;
    StaticP1SixP:        TThemeStatic;
    StaticP1SixPAvatar:  TThemeStatic;
    StaticP1SixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP1SixP:          TThemeText;
    TextP1SixPScore:     TThemeText;

    StaticP2SixPSingBar: TThemeStatic;
    StaticP2SixP:        TThemeStatic;
    StaticP2SixPAvatar:  TThemeStatic;
    StaticP2SixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP2SixP:          TThemeText;
    TextP2SixPScore:     TThemeText;

    StaticP3SixPSingBar: TThemeStatic;
    StaticP3SixP:        TThemeStatic;
    StaticP3SixPAvatar:  TThemeStatic;
    StaticP3SixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP3SixP:          TThemeText;
    TextP3SixPScore:     TThemeText;

    StaticP4SixPSingBar: TThemeStatic;
    StaticP4SixP:        TThemeStatic;
    StaticP4SixPAvatar:  TThemeStatic;
    StaticP4SixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP4SixP:          TThemeText;
    TextP4SixPScore:     TThemeText;

    StaticP5SixPSingBar: TThemeStatic;
    StaticP5SixP:        TThemeStatic;
    StaticP5SixPAvatar:  TThemeStatic;
    StaticP5SixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP5SixP:          TThemeText;
    TextP5SixPScore:     TThemeText;

    StaticP6SixPSingBar: TThemeStatic;
    StaticP6SixP:        TThemeStatic;
    StaticP6SixPAvatar:  TThemeStatic;
    StaticP6SixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP6SixP:          TThemeText;
    TextP6SixPScore:     TThemeText;

    // duet 4/6 players in one screen
    StaticP1DuetFourPSingBar: TThemeStatic;
    StaticP1DuetFourP:        TThemeStatic;
    StaticP1DuetFourPAvatar:  TThemeStatic;
    StaticP1DuetFourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP1DuetFourP:          TThemeText;
    TextP1DuetFourPScore:     TThemeText;

    StaticP2DuetFourPSingBar: TThemeStatic;
    StaticP2DuetFourP:        TThemeStatic;
    StaticP2DuetFourPAvatar:  TThemeStatic;
    StaticP2DuetFourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP2DuetFourP:          TThemeText;
    TextP2DuetFourPScore:     TThemeText;

    StaticP3DuetFourPSingBar: TThemeStatic;
    StaticP3DuetFourP:        TThemeStatic;
    StaticP3DuetFourPAvatar:  TThemeStatic;
    StaticP3DuetFourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP3DuetFourP:          TThemeText;
    TextP3DuetFourPScore:     TThemeText;

    StaticP4DuetFourPSingBar: TThemeStatic;
    StaticP4DuetFourP:        TThemeStatic;
    StaticP4DuetFourPAvatar:  TThemeStatic;
    StaticP4DuetFourPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP4DuetFourP:          TThemeText;
    TextP4DuetFourPScore:     TThemeText;

    StaticP1DuetSixPSingBar: TThemeStatic;
    StaticP1DuetSixP:        TThemeStatic;
    StaticP1DuetSixPAvatar:  TThemeStatic;
    StaticP1DuetSixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP1DuetSixP:          TThemeText;
    TextP1DuetSixPScore:     TThemeText;

    StaticP2DuetSixPSingBar: TThemeStatic;
    StaticP2DuetSixP:        TThemeStatic;
    StaticP2DuetSixPAvatar:  TThemeStatic;
    StaticP2DuetSixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP2DuetSixP:          TThemeText;
    TextP2DuetSixPScore:     TThemeText;

    StaticP3DuetSixPSingBar: TThemeStatic;
    StaticP3DuetSixP:        TThemeStatic;
    StaticP3DuetSixPAvatar:  TThemeStatic;
    StaticP3DuetSixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP3DuetSixP:          TThemeText;
    TextP3DuetSixPScore:     TThemeText;

    StaticP4DuetSixPSingBar: TThemeStatic;
    StaticP4DuetSixP:        TThemeStatic;
    StaticP4DuetSixPAvatar:  TThemeStatic;
    StaticP4DuetSixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP4DuetSixP:          TThemeText;
    TextP4DuetSixPScore:     TThemeText;

    StaticP5DuetSixPSingBar: TThemeStatic;
    StaticP5DuetSixP:        TThemeStatic;
    StaticP5DuetSixPAvatar:  TThemeStatic;
    StaticP5DuetSixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP5DuetSixP:          TThemeText;
    TextP5DuetSixPScore:     TThemeText;

    StaticP6DuetSixPSingBar: TThemeStatic;
    StaticP6DuetSixP:        TThemeStatic;
    StaticP6DuetSixPAvatar:  TThemeStatic;
    StaticP6DuetSixPScoreBG: TThemeStatic; //Static for ScoreBG
    TextP6DuetSixP:          TThemeText;
    TextP6DuetSixPScore:     TThemeText;

    SingP1Oscilloscope:           TThemePosition;
    SingP1TwoPOscilloscope:       TThemePosition;
    SingP2ROscilloscope:          TThemePosition;
    SingP1ThreePOscilloscope:     TThemePosition;
    SingP2MOscilloscope:          TThemePosition;
    SingP3ROscilloscope:          TThemePosition;
    SingDuetP1ThreePOscilloscope: TThemePosition;
    SingDuetP2MOscilloscope:      TThemePosition;
    SingDuetP3ROscilloscope:      TThemePosition;
    SingP1FourPOscilloscope:      TThemePosition;
    SingP2FourPOscilloscope:      TThemePosition;
    SingP3FourPOscilloscope:      TThemePosition;
    SingP4FourPOscilloscope:      TThemePosition;
    SingP1SixPOscilloscope:       TThemePosition;
    SingP2SixPOscilloscope:       TThemePosition;
    SingP3SixPOscilloscope:       TThemePosition;
    SingP4SixPOscilloscope:       TThemePosition;
    SingP5SixPOscilloscope:       TThemePosition;
    SingP6SixPOscilloscope:       TThemePosition;
    SingP1DuetFourPOscilloscope:  TThemePosition;
    SingP2DuetFourPOscilloscope:  TThemePosition;
    SingP3DuetFourPOscilloscope:  TThemePosition;
    SingP4DuetFourPOscilloscope:  TThemePosition;
    SingP1DuetSixPOscilloscope:   TThemePosition;
    SingP2DuetSixPOscilloscope:   TThemePosition;
    SingP3DuetSixPOscilloscope:   TThemePosition;
    SingP4DuetSixPOscilloscope:   TThemePosition;
    SingP5DuetSixPOscilloscope:   TThemePosition;
    SingP6DuetSixPOscilloscope:   TThemePosition;

    StaticSongName:   TThemeStatic;
    TextSongName:     TThemeText;

    //Linebonus Translations
    LineBonusText:    array [0..8] of UTF8String;

    //Pause Popup
    PausePopUp:      TThemeStatic;

    InfoMessageText: TThemeText;
    InfoMessageBG:   TThemeStatic;

    StaticDuet: AThemeStatic;
  end;

  TThemeJukebox = class(TThemeBasic)
    StaticTimeProgress:   TThemeStatic;
    StaticTimeBackground: TThemeStatic;
    StaticSongBackground: TThemeStatic;
    StaticSongListBackground: TThemeStatic;
    TextTimeText:         TThemeText;
    TextSongText:         TThemeText;
    SongDescription:      TThemeButton;
    FindSong:             TThemeButton;
    RepeatSongList:       TThemeButton;
    SelectOrder:          TThemeSelectSlide;
    RandomSongList:       TThemeButton;
    Lyric:                TThemeButton;
    Options:              TThemeButton;
    SongListClose:        TThemeButton;
    SongListFixPin:       TThemeButton;
    TextListText:         TThemeText;
    SelectFilterType:     TThemeSelectSlide;
    SelectFilterValue:    TThemeSelectSlide;
    TextCountText:        TThemeText;
    SongCover:            TThemeStatic;
    SongListPlayPause:    TThemeButton;
    Webcam: TThemePosition;
    StaticActualSongStatics:    AThemeStatic;
    StaticActualSongCover:      TThemeStatic;
    TextActualSongArtist:       TThemeText;
    TextActualSongTitle:        TThemeText;
    TextActualSongDescription:  TThemeText;

    SongListUp:   TThemeButton;
    SongListDown: TThemeButton;

    //Jukebox SongMenu
    StaticSongMenuBackground:     TThemeStatic;
    SongMenuPlayPause:     TThemeButton;
    StaticSongMenuTimeProgress:   TThemeStatic;
    StaticSongMenuTimeBackground: TThemeStatic;
    SongMenuNext:          TThemeButton;
    SongMenuPrevious:      TThemeButton;
    SongMenuPlaylist:      TThemeButton;
    SongMenuTextTime:      TThemeText;
    SongMenuOptions:       TThemeButton;
    SongMenuVolume: TThemeButton;
    SongMenuVolumeUp: TThemeButton;
    SongMenuVolumeDown: TThemeButton;

    //Jukebox SongOptions
    StaticSongOptionsBackground: TThemeStatic;
    SongOptionsClose:            TThemeButton;
    SongOptionsVideoText:        TThemeText;
    SongOptionsLyricText:        TThemeText;
    SongOptionsLyricPositionSlide:   TThemeSelectSlide;
    SongOptionsLyricFontSlide: TThemeSelectSlide;
    SongOptionsLyricEffectSlide: TThemeSelectSlide;
    SongOptionsLyricColorSlide:      TThemeSelectSlide;
    SongOptionsLyricLineSlide:       TThemeSelectSlide;
    SongOptionsLyricPropertySlide:   TThemeSelectSlide;
    SongOptionsLyricAlphaSlide:      TThemeSelectSlide;
    SelectR:            TThemeSelectSlide;
    SelectG:            TThemeSelectSlide;
    SelectB:            TThemeSelectSlide;
    PointerR:           TThemeStatic;
    PointerG:           TThemeStatic;
    PointerB:           TThemeStatic;
  end;

  TThemeLyricBar = record
     YOffset, IndicatorYOffset: integer;
     Upper, Lower: TThemePosition;
  end;

  TThemeScore = class(TThemeBasic)
    TextArtist:       TThemeText;
    TextTitle:        TThemeText;

    TextArtistTitle:  TThemeText;

    PlayerStatic:     array[1..UIni.IMaxPlayerCount] of AThemeStatic;
    PlayerTexts:      array[1..UIni.IMaxPlayerCount] of AThemeText;

    TextName:         array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextScore:        array[1..UIni.IMaxPlayerCount] of TThemeText;

    AvatarStatic:     array[1..UIni.IMaxPlayerCount] of TThemeStatic;

    TextNotes:            array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextNotesScore:       array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextLineBonus:        array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextLineBonusScore:   array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextGoldenNotes:      array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextGoldenNotesScore: array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextTotal:            array[1..UIni.IMaxPlayerCount] of TThemeText;
    TextTotalScore:       array[1..UIni.IMaxPlayerCount] of TThemeText;

    StaticBoxLightest:    array[1..UIni.IMaxPlayerCount] of TThemeStatic;
    StaticBoxLight:       array[1..UIni.IMaxPlayerCount] of TThemeStatic;
    StaticBoxDark:        array[1..UIni.IMaxPlayerCount] of TThemeStatic;

    StaticRatings:        array[1..UIni.IMaxPlayerCount] of TThemeStatic;

    StaticBackLevel:        array[1..UIni.IMaxPlayerCount] of TThemeStatic;
    StaticBackLevelRound:   array[1..UIni.IMaxPlayerCount] of TThemeStatic;
    StaticLevel:            array[1..UIni.IMaxPlayerCount] of TThemeStatic;
    StaticLevelRound:       array[1..UIni.IMaxPlayerCount] of TThemeStatic;

    ButtonSend:  array[1..UIni.IMaxPlayerCount] of TThemeButton;

	ButtonContinue:      TThemeButton;

  end;

  TThemeEntry = record
    Name: string;
    Filename: IPath;
    DefaultSkin: UTF8String;
    Skins: array of UTF8String;
  end;

  TTheme = class
  private
    ThemeBase: TMemIniFile;
    ThemeIni: TMemIniFile;
    CurrentSection: string;
    Properties: TStringList; //properties of the current section and its ancestors
    procedure CreateThemeObjects();
    procedure FreeThemeObjects();
    function SectionExists(const Section: string): boolean;
    procedure SetSection(const Section: string);
    procedure ReadProperty(const Identifier: string; const Default: string; out Field: string);
    procedure ReadProperty(const Identifier: string; const Default: UTF8String; out Field: UTF8String);
    procedure ReadProperty(const Identifier: string; const Default: integer; out Field: integer);
    procedure ReadProperty(const Identifier: string; const Default: real; out Field: real);
    procedure ReadProperty(const Identifier: string; const Default: boolean; out Field: boolean);
    procedure ReadProperty(const Identifier: string; const Default: TTextureType; out Field: TTextureType);
    procedure ReadColor(const Identifier: string; out Name: string; out R, G, B: real; const Default: real = 0);
  public
    Themes:           array of TThemeEntry;
    AvatarList:             TThemeAvatarList;
    PlayerColorFields:      boolean; //fields of the player selector and the profiles with the color of the player
    Song:                   TThemeSong;
    Sing:                   TThemeSing;
    LyricBar:               TThemeLyricBar;
    LyricBarDuetP1:         TThemeLyricBar;
    LyricBarDuetP2:         TThemeLyricBar;
    LyricBarJukebox:        TThemeLyricBar;
    Jukebox:                TThemeJukebox;
    Score:                  TThemeScore;

    ILevel: array[0..2] of UTF8String;

    constructor Create();

    procedure LoadList;

    function LoadTheme(ThemeNum: integer; sColor: integer): boolean; // Load some theme settings from file

    procedure LoadColors;

    procedure GetElements(const Screen: string; Elements: TStringList);

    procedure ThemeLoadBasic(Theme: TThemeBasic; const Name: string);
    procedure ThemeLoadBackground(var ThemeBackground: TThemeBackground; const Name: string);
    procedure ThemeLoadText(var ThemeText: TThemeText; const Name: string);
    procedure ThemeLoadTexts(var ThemeText: AThemeText; const Name: string);
    procedure ThemeLoadStatic(var ThemeStatic: TThemeStatic; const Name: string);
    procedure ThemeLoadStatics(var ThemeStatic: AThemeStatic; const Name: string);
    procedure ThemeLoadButton(var ThemeButton: TThemeButton; const Name: string);
    procedure ThemeLoadSelectSlide(var ThemeSelectS: TThemeSelectSlide; const Name: string);
    procedure ThemeLoadEqualizer(var ThemeEqualizer: TThemeEqualizer; const Name: string);
    procedure ThemeLoadLyricBar(var ThemeLyricBar: TThemeLyricBar; const Name: string);
    procedure ThemeLoadPosition(var ThemePosition: TThemePosition; const Name: string);
    procedure ThemeScoreLoad;
    procedure ThemeSongLoad;
  end;

  TColor = record
    Name:   string;
    RGB:    TRGB;
  end;

procedure glColorRGB(Color: TRGB);  overload;
procedure glColorRGB(Color: TRGB; Alpha: real);  overload;
procedure glColorRGB(Color: TRGBA); overload;
procedure glColorRGB(Color: TRGBA; Alpha: real); overload;

function ColorExists(Name: string): integer;
procedure LoadColor(var R, G, B: real; ColorName: string);
function GetSystemColor(Color: integer): TRGB;
function ColorSqrt(RGB: TRGB): TRGB;
function GetPlayerColor(Color: integer): TRGB;
function GetPlayerLightColor(Color: integer): TRGB;
procedure LoadPlayersColors(const ColorIndexes: array of integer);

var
  //Skin:         TSkin;
  Theme:        TTheme;
  Color:        array of TColor;
  LastC:        integer;

implementation

uses
  UConfig,
  ULanguage,
  UPathUtils,
  UFileSystem,
  TextGL,
  dglOpenGL,
  math,
  StrUtils,
  UUnicodeUtils;

//-----------
//Helper procs to use TRGB in Opengl ...maybe this should be somewhere else
//-----------
procedure glColorRGB(Color: TRGB);  overload;
begin
  glColor3f(Color.R, Color.G, Color.B);
end;

procedure glColorRGB(Color: TRGB; Alpha: real);  overload;
begin
  glColor4f(Color.R, Color.G, Color.B, Alpha);
end;

procedure glColorRGB(Color: TRGBA); overload;
begin
  glColor4f(Color.R, Color.G, Color.B, Color.A);
end;

procedure glColorRGB(Color: TRGBA; Alpha: real); overload;
begin
  glColor4f(Color.R, Color.G, Color.B, Min(Color.A, Alpha));
end;

constructor TTheme.Create();
begin
  inherited Create();
  Self.Properties := TStringList.Create();
  LoadList;
end;

procedure TTheme.LoadList;
var
  Iter: IFileIterator;
  FileInfo: TFileInfo;
  Entry: TThemeEntry;
  Ini: TMemIniFile;
  DefaultSkin: UTF8String;
  I, Len: integer;
begin
  Log.LogStatus('Searching for ini file themes in '+ThemePath.ToNative(), 'Theme.LoadList');
  Iter := UFileSystem.FileSystem.FileFind(ThemePath.Append('*.ini'), 0);
  while Iter.HasNext() do
  begin
    FileInfo := Iter.Next();
    Entry.Name := FileInfo.Name.SetExtension('').ToNative();
    Entry.Filename := ThemePath.Append(FileInfo.Name);
    Ini := TMemIniFile.Create(Entry.Filename.ToNative());
    DefaultSkin := Ini.ReadString('Theme', 'DefaultSkin', '');
    Entry.DefaultSkin := '';
    Len := 0;
    for I := 0 to High(USkins.Skin.Skin) do
      if CompareText(Entry.Name, USkins.Skin.Skin[I].Theme) = 0 then
      begin
        if DefaultSkin = USkins.Skin.Skin[I].Name then
          Entry.DefaultSkin := DefaultSkin;

        SetLength(Entry.Skins, Len + 1);
        Entry.Skins[Len] := USkins.Skin.Skin[I].Name;
        Inc(Len);
      end;

    if Entry.DefaultSkin = '' then
      Log.CriticalError('Could not find the default skin '+DefaultSkin+' of theme '+Entry.Name)
    else if Trim(Ini.ReadString('Theme', 'Version', '')) <> USWPVersionNumber() then
      Log.CriticalError('The theme '+Entry.Name+' is not for this version of the game, it must have Version = '+USWPVersionNumber())
    else
    begin
      Log.LogStatus('Found theme '+Entry.Name, 'Theme.LoadList');
      Len := Length(Themes);
      SetLength(Themes, Len + 1);
      SetLength(ITheme, Len + 1);
      Themes[Len] := Entry;
      ITheme[Len] := Entry.Name;
    end;
    Ini.Free();
  end;
  if not ThemePath.Append(DefaultTheme+'.ini').IsFile() then
    Log.CriticalError('Could not find the default theme '+DefaultTheme);
end;

{ Check if a section exist in current theme or in base theme }
function TTheme.SectionExists(const Section: string): boolean;
begin
  Result := Self.ThemeIni.SectionExists(Section) or Self.ThemeBase.SectionExists(Section);
end;

{ Load the properties of a section followed by the ones of its ancestors, to read them with ReadProperty and ReadColor.
  Each section is taken from the current theme or, if it doesn't have it, from the base theme }
procedure TTheme.SetSection(const Section: string);
var
  Values: TStringList;
  Ancestor: string;
  I: integer;
begin
  Self.CurrentSection := Section;
  Self.Properties.Clear();
  Ancestor := Section;
  Values := TStringList.Create();
  try
    for I := 1 to 50 do
    begin
      Self.ThemeIni.ReadSectionValues(Ancestor, Values);
      if Values.Count = 0 then
        Self.ThemeBase.ReadSectionValues(Ancestor, Values);

      Self.Properties.AddStrings(Values);
      Ancestor := Values.Values['Inheritance'];
      if Ancestor = '' then
        Exit;
    end;
    Log.CriticalError('Inheritance loop error in section '+Section+' of current theme');
  finally
    Values.Free();
  end;
end;

{ Read a property of the current section. The first one found is the nearest in the inheritance }
procedure TTheme.ReadProperty(const Identifier: string; const Default: string; out Field: string);
var
  I: integer;
begin
  I := Self.Properties.IndexOfName(Identifier);
  if I = -1 then
    Field := Default
  else
    Field := Self.Properties.ValueFromIndex[I];
end;

procedure TTheme.ReadProperty(const Identifier: string; const Default: UTF8String; out Field: UTF8String);
var
  Value: string;
begin
  Self.ReadProperty(Identifier, string(Default), Value);
  Field := Value;
end;

procedure TTheme.ReadProperty(const Identifier: string; const Default: integer; out Field: integer);
var
  Value: string;
begin
  Self.ReadProperty(Identifier, '', Value);
  Field := StrToIntDef(Value, Default);
end;

procedure TTheme.ReadProperty(const Identifier: string; const Default: real; out Field: real);
var
  Value: string;
begin
  Self.ReadProperty(Identifier, '', Value);
  Field := StrToFloatDef(Value, Default);
end;

procedure TTheme.ReadProperty(const Identifier: string; const Default: boolean; out Field: boolean);
var
  Value: string;
begin
  Self.ReadProperty(Identifier, '', Value);
  Field := (Value = '1') or ((Value = '') and Default);
end;

procedure TTheme.ReadProperty(const Identifier: string; const Default: TTextureType; out Field: TTextureType);
var
  Value: string;
begin
  Self.ReadProperty(Identifier, '', Value);
  if Value = '' then
    Log.LogError('No '+Identifier+' found in section '+Self.CurrentSection, 'TTheme.ReadProperty');

  Field := UTexture.ParseTextureType(Value, Default);
end;

{ Read a color by its name or, if it doesn't exist, by its components: ColR, ColG and ColB for Color, DColR, DColG and DColB for DColor... }
procedure TTheme.ReadColor(const Identifier: string; out Name: string; out R, G, B: real; const Default: real = 0);
var
  Prefix: string;
begin
  Prefix := Copy(Identifier, 1, Length(Identifier) - Length('or'));
  Self.ReadProperty(Prefix+'R', Default, R);
  Self.ReadProperty(Prefix+'G', Default, G);
  Self.ReadProperty(Prefix+'B', Default, B);
  Self.ReadProperty(Identifier, '', Name);
  LoadColor(R, G, B, Name);
end;

function TTheme.LoadTheme(ThemeNum: integer; sColor: integer): boolean;
var
  I: integer;
begin
  Result := false;

  CreateThemeObjects();

  Log.LogStatus('Loading: '+ Themes[ThemeNum].FileName.ToNative, 'TTheme.LoadTheme');

  if not Themes[ThemeNum].FileName.IsFile() then
  begin
    Log.LogError('Theme does not exist ('+ Themes[ThemeNum].FileName.ToNative +')', 'TTheme.LoadTheme');
  end;

  if Themes[ThemeNum].FileName.IsFile() then
  begin
    Result := true;
    Self.ThemeBase.Free();
    Self.ThemeBase := TMemIniFile.Create(ThemePath.Append(DefaultTheme+'.ini').ToNative());
    Self.ThemeIni.Free();
    Self.ThemeIni := TMemIniFile.Create(Self.Themes[ThemeNum].FileName.ToNative());
    begin //deleted previous if asking for theme name because don't have sense now
      Skin.Color := sColor;
      Skin.LoadSkin();

      LoadColors;


      // Avatars of the player selector and the profiles
      Self.ThemeLoadButton(Self.AvatarList.Avatar, 'NameAvatars');
      Self.SetSection('NameAvatars');
      Self.ReadProperty('Count', 5, Self.AvatarList.Count);
      Self.ReadProperty('Distance', 40, Self.AvatarList.Distance);
      Self.SetSection('NameFields');
      Self.ReadProperty('PlayerColor', false, Self.PlayerColorFields);

      //Song
      ThemeSongLoad();

      //LyricBar
      Self.ThemeLoadLyricBar(LyricBar, 'SingLyricsUpperBar');
      Self.ThemeLoadLyricBar(LyricBarDuetP1, 'SingLyricsDuetP1UpperBar');
      Self.ThemeLoadLyricBar(LyricBarDuetP2, 'SingLyricsDuetP2UpperBar');
      Self.ThemeLoadLyricBar(LyricBarJukebox, 'JukeboxLyricsUpperBar');

      // Jukebox
      // ThemeLoadStatic(Jukebox.StaticTimeProgress, 'JukeboxTimeProgress');
      // ThemeLoadStatic(Jukebox.StaticTimeBackground, 'JukeboxTimeBackground');
      // ThemeLoadStatic(Jukebox.StaticSongBackground, 'JukeboxSongBackground');
      ThemeLoadStatic(Jukebox.StaticSongListBackground, 'JukeboxSongListBackground');
      //ThemeLoadText(Jukebox.TextTimeText, 'JukeboxTimeText');
      //ThemeLoadText(Jukebox.TextTimeDesc, 'JukeboxTimeDesc');
      //ThemeLoadText(Jukebox.TextSongText, 'JukeboxTextSong');
      ThemeLoadButton(Jukebox.SongDescription, 'JukeboxSongDescription');
      ThemeLoadButton(Jukebox.FindSong, 'JukeboxFind');
      ThemeLoadButton(Jukebox.RepeatSongList, 'JukeboxRepeat');
      ThemeLoadButton(Jukebox.SongListPlayPause, 'JukeboxPlayPause');
      ThemeLoadSelectSlide(Jukebox.SelectOrder, 'JukeboxSelectOrder');
      ThemeLoadButton(Jukebox.RandomSongList, 'JukeboxRandom');
      ThemeLoadButton(Jukebox.Lyric, 'JukeboxLyric');
      ThemeLoadButton(Jukebox.SongListClose, 'JukeboxSongListClose');
      ThemeLoadButton(Jukebox.Options, 'JukeboxOptions');
      ThemeLoadText(Jukebox.TextListText, 'JukeboxListText');
      ThemeLoadSelectSlide(Jukebox.SelectFilterType, 'JukeboxSelectFilterType');
      ThemeLoadSelectSlide(Jukebox.SelectFilterValue, 'JukeboxSelectFilterValue');
      ThemeLoadText(Jukebox.TextCountText, 'JukeboxCountText');
      ThemeLoadStatic(Jukebox.SongCover, 'JukeboxSongCover');
      Self.ThemeLoadPosition(Self.Jukebox.Webcam, 'JukeboxWebcam');
      ThemeLoadStatics(Jukebox.StaticActualSongStatics, 'JukeboxStaticActualSong');
      ThemeLoadStatic(Jukebox.StaticActualSongCover, 'JukeboxStaticActualSongCover');
      ThemeLoadText(Jukebox.TextActualSongArtist, 'JukeboxTextActualSongArtist');
      ThemeLoadText(Jukebox.TextActualSongTitle, 'JukeboxTextActualSongTitle');
      ThemeLoadText(Jukebox.TextActualSongDescription, 'JukeboxTextActualSongDescription');

      ThemeLoadButton(Jukebox.SongListUp, 'JukeboxSongListUp');
      ThemeLoadButton(Jukebox.SongListDown, 'JukeboxSongListDown');

      // Jukebox SongMenu
      ThemeLoadStatic(Jukebox.StaticSongMenuTimeProgress, 'JukeboxSongMenuTimeProgress');
      ThemeLoadStatic(Jukebox.StaticSongMenuTimeBackground, 'JukeboxSongMenuTimeBackground');
      ThemeLoadText(Jukebox.SongMenuTextTime, 'JukeboxSongMenuTextTime');

      ThemeLoadStatic(Jukebox.StaticSongMenuBackground, 'JukeboxSongMenuBackground');
      ThemeLoadButton(Jukebox.SongMenuPlayPause, 'JukeboxSongMenuPlayPause');

      ThemeLoadButton(Jukebox.SongMenuNext, 'JukeboxSongMenuNext');
      ThemeLoadButton(Jukebox.SongMenuPrevious, 'JukeboxSongMenuPrevious');
      ThemeLoadButton(Jukebox.SongMenuPlaylist, 'JukeboxSongMenuPlaylist');
      ThemeLoadButton(Jukebox.SongMenuOptions, 'JukeboxSongMenuOptions');
      ThemeLoadButton(Jukebox.SongMenuVolume, 'JukeboxSongMenuVolume');
      ThemeLoadButton(Jukebox.SongMenuVolumeUp, 'JukeboxSongMenuVolumeUp');
      ThemeLoadButton(Jukebox.SongMenuVolumeDown, 'JukeboxSongMenuVolumeDown');

      // Jukebox SongOptions
      ThemeLoadStatic(Jukebox.StaticSongOptionsBackground, 'JukeboxSongOptionsBackground');
      ThemeLoadButton(Jukebox.SongOptionsClose, 'JukeboxSongOptionsClose');
      ThemeLoadButton(Jukebox.SongListFixPin, 'JukeboxSongListFixPin');
      ThemeLoadText(Jukebox.SongOptionsLyricText, 'JukeboxSongOptionsLyricText');
      ThemeLoadSelectSlide(Jukebox.SongOptionsLyricPositionSlide, 'JukeboxSongOptionsLyricPositionSlide');
      ThemeLoadSelectSlide(Jukebox.SongOptionsLyricFontSlide, 'JukeboxSongOptionsLyricFontSlide');
      ThemeLoadSelectSlide(Jukebox.SongOptionsLyricEffectSlide, 'JukeboxSongOptionsLyricEffectSlide');
      ThemeLoadSelectSlide(Jukebox.SongOptionsLyricAlphaSlide, 'JukeboxSongOptionsLyricAlphaSlide');
      ThemeLoadSelectSlide(Jukebox.SongOptionsLyricColorSlide, 'JukeboxSongOptionsLyricColorSlide');
      ThemeLoadSelectSlide(Jukebox.SongOptionsLyricLineSlide, 'JukeboxSongOptionsLyricLineSlide');
      ThemeLoadSelectSlide(Jukebox.SongOptionsLyricPropertySlide, 'JukeboxSongOptionsLyricPropertySlide');
      ThemeLoadSelectSlide(Jukebox.SelectR,    'JukeboxSongOptionsLyricSelectR');
      ThemeLoadSelectSlide(Jukebox.SelectG,    'JukeboxSongOptionsLyricSelectG');
      ThemeLoadSelectSlide(Jukebox.SelectB,    'JukeboxSongOptionsLyricSelectB');
      ThemeLoadStatic(Jukebox.PointerR,        'JukeboxSongOptionsLyricPointerR');
      ThemeLoadStatic(Jukebox.PointerG,        'JukeboxSongOptionsLyricPointerG');
      ThemeLoadStatic(Jukebox.PointerB,        'JukeboxSongOptionsLyricPointerB');

      // Sing
      ThemeLoadBasic(Sing, 'Sing');

      ThemeLoadStatics (Sing.StaticDuet, 'SingStaticDuet');

      //TimeBar mod
       ThemeLoadStatic(Sing.StaticTimeProgress, 'SingTimeProgress');
       ThemeLoadText(Sing.TextTimeText, 'SingTimeText');
      //eoa TimeBar mod

      ThemeLoadText (Sing.InfoMessageText, 'SingInfoMessageText');
      ThemeLoadStatic (Sing.InfoMessageBG, 'SingInfoMessageBG');
      Self.ThemeLoadPosition(Self.Sing.Webcam, 'SingWebcam');

    //moveable singbar mod
      ThemeLoadStatic(Sing.StaticP1SingBar, 'SingP1SingBar');
      ThemeLoadStatic(Sing.StaticP1TwoPSingBar, 'SingP1TwoPSingBar');
      ThemeLoadStatic(Sing.StaticP1ThreePSingBar, 'SingP1ThreePSingBar');
      ThemeLoadStatic(Sing.StaticP2RSingBar, 'SingP2RSingBar');
      ThemeLoadStatic(Sing.StaticP2MSingBar, 'SingP2MSingBar');
      ThemeLoadStatic(Sing.StaticP3SingBar, 'SingP3SingBar');
    //eoa moveable singbar

      ThemeLoadStatic(Sing.StaticP1, 'SingP1Static');
      ThemeLoadText(Sing.TextP1, 'SingP1Text');
      ThemeLoadStatic(Sing.StaticP1ScoreBG, 'SingP1Static2');
      ThemeLoadText(Sing.TextP1Score, 'SingP1TextScore');
      ThemeLoadStatic(Sing.StaticP1Avatar, 'SingP1Avatar');

  //This one is shown in 2/4P mode
        ThemeLoadStatic(Sing.StaticP1TwoP, 'SingP1TwoPStatic');
        ThemeLoadStatic(Sing.StaticP1TwoPAvatar, 'SingP1TwoPAvatar');
        ThemeLoadText(Sing.TextP1TwoP, 'SingP1TwoPText');
        ThemeLoadStatic(Sing.StaticP1TwoPScoreBG, 'SingP1TwoPStatic2');
        ThemeLoadText(Sing.TextP1TwoPScore, 'SingP1TwoPTextScore');

  //This one is shown in 3/6P mode
        ThemeLoadStatic(Sing.StaticP1ThreeP, 'SingP1ThreePStatic');
        ThemeLoadStatic(Sing.StaticP1ThreePAvatar, 'SingP1ThreePAvatar');
        ThemeLoadText(Sing.TextP1ThreeP, 'SingP1ThreePText');
        ThemeLoadStatic(Sing.StaticP1ThreePScoreBG, 'SingP1ThreePStatic2');
        ThemeLoadText(Sing.TextP1ThreePScore, 'SingP1ThreePTextScore');

      ThemeLoadStatic(Sing.StaticP2R, 'SingP2RStatic');
      ThemeLoadText(Sing.TextP2R, 'SingP2RText');
      ThemeLoadStatic(Sing.StaticP2RScoreBG, 'SingP2RStatic2');
      ThemeLoadText(Sing.TextP2RScore, 'SingP2RTextScore');
      ThemeLoadStatic(Sing.StaticP2RAvatar, 'SingP2RAvatar');

      ThemeLoadStatic(Sing.StaticP2M, 'SingP2MStatic');
      ThemeLoadText(Sing.TextP2M, 'SingP2MText');
      ThemeLoadStatic(Sing.StaticP2MScoreBG, 'SingP2MStatic2');
      ThemeLoadText(Sing.TextP2MScore, 'SingP2MTextScore');
      ThemeLoadStatic(Sing.StaticP2MAvatar, 'SingP2MAvatar');

      ThemeLoadStatic(Sing.StaticP3R, 'SingP3RStatic');
      ThemeLoadText(Sing.TextP3R, 'SingP3RText');
      ThemeLoadStatic(Sing.StaticP3RScoreBG, 'SingP3RStatic2');
      ThemeLoadText(Sing.TextP3RScore, 'SingP3RTextScore');
      ThemeLoadStatic(Sing.StaticP3RAvatar, 'SingP3RAvatar');

      ThemeLoadStatic(Sing.StaticSongName, 'SingSongNameStatic');
      ThemeLoadText(Sing.TextSongName, 'SingSongNameText');

      // 3/6 players duet
      ThemeLoadStatic(Sing.StaticDuetP1ThreeP, 'SingDuetP1ThreePStatic');
      ThemeLoadText(Sing.TextDuetP1ThreeP, 'SingDuetP1ThreePText');
      ThemeLoadStatic(Sing.StaticDuetP1ThreePScoreBG, 'SingDuetP1ThreePStatic2');
      ThemeLoadText(Sing.TextDuetP1ThreePScore, 'SingDuetP1ThreePTextScore');
      ThemeLoadStatic(Sing.StaticDuetP1ThreePAvatar, 'SingDuetP1ThreePAvatar');

      ThemeLoadStatic(Sing.StaticDuetP2M, 'SingDuetP2MStatic');
      ThemeLoadText(Sing.TextDuetP2M, 'SingDuetP2MText');
      ThemeLoadStatic(Sing.StaticDuetP2MScoreBG, 'SingDuetP2MStatic2');
      ThemeLoadText(Sing.TextDuetP2MScore, 'SingDuetP2MTextScore');
      ThemeLoadStatic(Sing.StaticDuetP2MAvatar, 'SingDuetP2MAvatar');

      ThemeLoadStatic(Sing.StaticDuetP3R, 'SingDuetP3RStatic');
      ThemeLoadText(Sing.TextDuetP3R, 'SingDuetP3RText');
      ThemeLoadStatic(Sing.StaticDuetP3RScoreBG, 'SingDuetP3RStatic2');
      ThemeLoadText(Sing.TextDuetP3RScore, 'SingDuetP3RTextScore');
      ThemeLoadStatic(Sing.StaticDuetP3RAvatar, 'SingDuetP3RAvatar');

      ThemeLoadStatic(Sing.StaticDuetP1ThreePSingBar, 'SingDuetP1ThreePSingBar');
      ThemeLoadStatic(Sing.StaticDuetP2MSingBar, 'SingDuetP2MSingBar');
      ThemeLoadStatic(Sing.StaticDuetP3RSingBar, 'SingDuetP3RSingBar');

      //4P/6P mode in 1 Screen
      ThemeLoadStatic(Sing.StaticP1FourPSingBar, 'SingP1FourPSingBar');
      ThemeLoadStatic(Sing.StaticP1FourP, 'SingP1FourPStatic');
      ThemeLoadText(Sing.TextP1FourP, 'SingP1FourPText');
      ThemeLoadStatic(Sing.StaticP1FourPScoreBG, 'SingP1FourPStatic2');
      ThemeLoadText(Sing.TextP1FourPScore, 'SingP1FourPTextScore');
      ThemeLoadStatic(Sing.StaticP1FourPAvatar, 'SingP1FourPAvatar');

      ThemeLoadStatic(Sing.StaticP2FourPSingBar, 'SingP2FourPSingBar');
      ThemeLoadStatic(Sing.StaticP2FourP, 'SingP2FourPStatic');
      ThemeLoadText(Sing.TextP2FourP, 'SingP2FourPText');
      ThemeLoadStatic(Sing.StaticP2FourPScoreBG, 'SingP2FourPStatic2');
      ThemeLoadText(Sing.TextP2FourPScore, 'SingP2FourPTextScore');
      ThemeLoadStatic(Sing.StaticP2FourPAvatar, 'SingP2FourPAvatar');

      ThemeLoadStatic(Sing.StaticP3FourPSingBar, 'SingP3FourPSingBar');
      ThemeLoadStatic(Sing.StaticP3FourP, 'SingP3FourPStatic');
      ThemeLoadText(Sing.TextP3FourP, 'SingP3FourPText');
      ThemeLoadStatic(Sing.StaticP3FourPScoreBG, 'SingP3FourPStatic2');
      ThemeLoadText(Sing.TextP3FourPScore, 'SingP3FourPTextScore');
      ThemeLoadStatic(Sing.StaticP3FourPAvatar, 'SingP3FourPAvatar');

      ThemeLoadStatic(Sing.StaticP4FourPSingBar, 'SingP4FourPSingBar');
      ThemeLoadStatic(Sing.StaticP4FourP, 'SingP4FourPStatic');
      ThemeLoadText(Sing.TextP4FourP, 'SingP4FourPText');
      ThemeLoadStatic(Sing.StaticP4FourPScoreBG, 'SingP4FourPStatic2');
      ThemeLoadText(Sing.TextP4FourPScore, 'SingP4FourPTextScore');
      ThemeLoadStatic(Sing.StaticP4FourPAvatar, 'SingP4FourPAvatar');

      ThemeLoadStatic(Sing.StaticP1SixPSingBar, 'SingP1SixPSingBar');
      ThemeLoadStatic(Sing.StaticP1SixP, 'SingP1SixPStatic');
      ThemeLoadText(Sing.TextP1SixP, 'SingP1SixPText');
      ThemeLoadStatic(Sing.StaticP1SixPScoreBG, 'SingP1SixPStatic2');
      ThemeLoadText(Sing.TextP1SixPScore, 'SingP1SixPTextScore');
      ThemeLoadStatic(Sing.StaticP1SixPAvatar, 'SingP1SixPAvatar');

      ThemeLoadStatic(Sing.StaticP2SixPSingBar, 'SingP2SixPSingBar');
      ThemeLoadStatic(Sing.StaticP2SixP, 'SingP2SixPStatic');
      ThemeLoadText(Sing.TextP2SixP, 'SingP2SixPText');
      ThemeLoadStatic(Sing.StaticP2SixPScoreBG, 'SingP2SixPStatic2');
      ThemeLoadText(Sing.TextP2SixPScore, 'SingP2SixPTextScore');
      ThemeLoadStatic(Sing.StaticP2SixPAvatar, 'SingP2SixPAvatar');

      ThemeLoadStatic(Sing.StaticP3SixPSingBar, 'SingP3SixPSingBar');
      ThemeLoadStatic(Sing.StaticP3SixP, 'SingP3SixPStatic');
      ThemeLoadText(Sing.TextP3SixP, 'SingP3SixPText');
      ThemeLoadStatic(Sing.StaticP3SixPScoreBG, 'SingP3SixPStatic2');
      ThemeLoadText(Sing.TextP3SixPScore, 'SingP3SixPTextScore');
      ThemeLoadStatic(Sing.StaticP3SixPAvatar, 'SingP3SixPAvatar');

      ThemeLoadStatic(Sing.StaticP4SixPSingBar, 'SingP4SixPSingBar');
      ThemeLoadStatic(Sing.StaticP4SixP, 'SingP4SixPStatic');
      ThemeLoadText(Sing.TextP4SixP, 'SingP4SixPText');
      ThemeLoadStatic(Sing.StaticP4SixPScoreBG, 'SingP4SixPStatic2');
      ThemeLoadText(Sing.TextP4SixPScore, 'SingP4SixPTextScore');
      ThemeLoadStatic(Sing.StaticP4SixPAvatar, 'SingP4SixPAvatar');

      ThemeLoadStatic(Sing.StaticP5SixPSingBar, 'SingP5SixPSingBar');
      ThemeLoadStatic(Sing.StaticP5SixP, 'SingP5SixPStatic');
      ThemeLoadText(Sing.TextP5SixP, 'SingP5SixPText');
      ThemeLoadStatic(Sing.StaticP5SixPScoreBG, 'SingP5SixPStatic2');
      ThemeLoadText(Sing.TextP5SixPScore, 'SingP5SixPTextScore');
      ThemeLoadStatic(Sing.StaticP5SixPAvatar, 'SingP5SixPAvatar');

      ThemeLoadStatic(Sing.StaticP6SixPSingBar, 'SingP6SixPSingBar');
      ThemeLoadStatic(Sing.StaticP6SixP, 'SingP6SixPStatic');
      ThemeLoadText(Sing.TextP6SixP, 'SingP6SixPText');
      ThemeLoadStatic(Sing.StaticP6SixPScoreBG, 'SingP6SixPStatic2');
      ThemeLoadText(Sing.TextP6SixPScore, 'SingP6SixPTextScore');
      ThemeLoadStatic(Sing.StaticP6SixPAvatar, 'SingP6SixPAvatar');

      // duet 4/6 players in one screen
      ThemeLoadStatic(Sing.StaticP1DuetFourPSingBar, 'SingP1DuetFourPSingBar');
      ThemeLoadStatic(Sing.StaticP1DuetFourP, 'SingP1DuetFourPStatic');
      ThemeLoadText(Sing.TextP1DuetFourP, 'SingP1DuetFourPText');
      ThemeLoadStatic(Sing.StaticP1DuetFourPScoreBG, 'SingP1DuetFourPStatic2');
      ThemeLoadText(Sing.TextP1DuetFourPScore, 'SingP1DuetFourPTextScore');
      ThemeLoadStatic(Sing.StaticP1DuetFourPAvatar, 'SingP1DuetFourPAvatar');

      ThemeLoadStatic(Sing.StaticP2DuetFourPSingBar, 'SingP2DuetFourPSingBar');
      ThemeLoadStatic(Sing.StaticP2DuetFourP, 'SingP2DuetFourPStatic');
      ThemeLoadText(Sing.TextP2DuetFourP, 'SingP2DuetFourPText');
      ThemeLoadStatic(Sing.StaticP2DuetFourPScoreBG, 'SingP2DuetFourPStatic2');
      ThemeLoadText(Sing.TextP2DuetFourPScore, 'SingP2DuetFourPTextScore');
      ThemeLoadStatic(Sing.StaticP2DuetFourPAvatar, 'SingP2DuetFourPAvatar');

      ThemeLoadStatic(Sing.StaticP3DuetFourPSingBar, 'SingP3DuetFourPSingBar');
      ThemeLoadStatic(Sing.StaticP3DuetFourP, 'SingP3DuetFourPStatic');
      ThemeLoadText(Sing.TextP3DuetFourP, 'SingP3DuetFourPText');
      ThemeLoadStatic(Sing.StaticP3DuetFourPScoreBG, 'SingP3DuetFourPStatic2');
      ThemeLoadText(Sing.TextP3DuetFourPScore, 'SingP3DuetFourPTextScore');
      ThemeLoadStatic(Sing.StaticP3DuetFourPAvatar, 'SingP3DuetFourPAvatar');

      ThemeLoadStatic(Sing.StaticP4DuetFourPSingBar, 'SingP4DuetFourPSingBar');
      ThemeLoadStatic(Sing.StaticP4DuetFourP, 'SingP4DuetFourPStatic');
      ThemeLoadText(Sing.TextP4DuetFourP, 'SingP4DuetFourPText');
      ThemeLoadStatic(Sing.StaticP4DuetFourPScoreBG, 'SingP4DuetFourPStatic2');
      ThemeLoadText(Sing.TextP4DuetFourPScore, 'SingP4DuetFourPTextScore');
      ThemeLoadStatic(Sing.StaticP4DuetFourPAvatar, 'SingP4DuetFourPAvatar');


      ThemeLoadStatic(Sing.StaticP1DuetSixPSingBar, 'SingP1DuetSixPSingBar');
      ThemeLoadStatic(Sing.StaticP1DuetSixP, 'SingP1DuetSixPStatic');
      ThemeLoadText(Sing.TextP1DuetSixP, 'SingP1DuetSixPText');
      ThemeLoadStatic(Sing.StaticP1DuetSixPScoreBG, 'SingP1DuetSixPStatic2');
      ThemeLoadText(Sing.TextP1DuetSixPScore, 'SingP1DuetSixPTextScore');
      ThemeLoadStatic(Sing.StaticP1DuetSixPAvatar, 'SingP1DuetSixPAvatar');

      ThemeLoadStatic(Sing.StaticP2DuetSixPSingBar, 'SingP2DuetSixPSingBar');
      ThemeLoadStatic(Sing.StaticP2DuetSixP, 'SingP2DuetSixPStatic');
      ThemeLoadText(Sing.TextP2DuetSixP, 'SingP2DuetSixPText');
      ThemeLoadStatic(Sing.StaticP2DuetSixPScoreBG, 'SingP2DuetSixPStatic2');
      ThemeLoadText(Sing.TextP2DuetSixPScore, 'SingP2DuetSixPTextScore');
      ThemeLoadStatic(Sing.StaticP2DuetSixPAvatar, 'SingP2DuetSixPAvatar');

      ThemeLoadStatic(Sing.StaticP3DuetSixPSingBar, 'SingP3DuetSixPSingBar');
      ThemeLoadStatic(Sing.StaticP3DuetSixP, 'SingP3DuetSixPStatic');
      ThemeLoadText(Sing.TextP3DuetSixP, 'SingP3DuetSixPText');
      ThemeLoadStatic(Sing.StaticP3DuetSixPScoreBG, 'SingP3DuetSixPStatic2');
      ThemeLoadText(Sing.TextP3DuetSixPScore, 'SingP3DuetSixPTextScore');
      ThemeLoadStatic(Sing.StaticP3DuetSixPAvatar, 'SingP3DuetSixPAvatar');

      ThemeLoadStatic(Sing.StaticP4DuetSixPSingBar, 'SingP4DuetSixPSingBar');
      ThemeLoadStatic(Sing.StaticP4DuetSixP, 'SingP4DuetSixPStatic');
      ThemeLoadText(Sing.TextP4DuetSixP, 'SingP4DuetSixPText');
      ThemeLoadStatic(Sing.StaticP4DuetSixPScoreBG, 'SingP4DuetSixPStatic2');
      ThemeLoadText(Sing.TextP4DuetSixPScore, 'SingP4DuetSixPTextScore');
      ThemeLoadStatic(Sing.StaticP4DuetSixPAvatar, 'SingP4DuetSixPAvatar');

      ThemeLoadStatic(Sing.StaticP5DuetSixPSingBar, 'SingP5DuetSixPSingBar');
      ThemeLoadStatic(Sing.StaticP5DuetSixP, 'SingP5DuetSixPStatic');
      ThemeLoadText(Sing.TextP5DuetSixP, 'SingP5DuetSixPText');
      ThemeLoadStatic(Sing.StaticP5DuetSixPScoreBG, 'SingP5DuetSixPStatic2');
      ThemeLoadText(Sing.TextP5DuetSixPScore, 'SingP5DuetSixPTextScore');
      ThemeLoadStatic(Sing.StaticP5DuetSixPAvatar, 'SingP5DuetSixPAvatar');

      ThemeLoadStatic(Sing.StaticP6DuetSixPSingBar, 'SingP6DuetSixPSingBar');
      ThemeLoadStatic(Sing.StaticP6DuetSixP, 'SingP6DuetSixPStatic');
      ThemeLoadText(Sing.TextP6DuetSixP, 'SingP6DuetSixPText');
      ThemeLoadStatic(Sing.StaticP6DuetSixPScoreBG, 'SingP6DuetSixPStatic2');
      ThemeLoadText(Sing.TextP6DuetSixPScore, 'SingP6DuetSixPTextScore');
      ThemeLoadStatic(Sing.StaticP6DuetSixPAvatar, 'SingP6DuetSixPAvatar');

      // Oscilloscope Position
      ThemeLoadPosition(Sing.SingP1Oscilloscope, 'SingP1Oscilloscope');
      ThemeLoadPosition(Sing.SingP1TwoPOscilloscope, 'SingP1TwoPOscilloscope');
      ThemeLoadPosition(Sing.SingP2ROscilloscope, 'SingP2ROscilloscope');
      ThemeLoadPosition(Sing.SingP1ThreePOscilloscope, 'SingP1ThreePOscilloscope');
      ThemeLoadPosition(Sing.SingP2MOscilloscope, 'SingP2MOscilloscope');
      ThemeLoadPosition(Sing.SingP3ROscilloscope, 'SingP3ROscilloscope');
      ThemeLoadPosition(Sing.SingDuetP1ThreePOscilloscope, 'SingDuetP1ThreePOscilloscope');
      ThemeLoadPosition(Sing.SingDuetP2MOscilloscope, 'SingDuetP2MOscilloscope');
      ThemeLoadPosition(Sing.SingDuetP3ROscilloscope, 'SingDuetP3ROscilloscope');
      ThemeLoadPosition(Sing.SingP1FourPOscilloscope, 'SingP1FourPOscilloscope');
      ThemeLoadPosition(Sing.SingP2FourPOscilloscope, 'SingP2FourPOscilloscope');
      ThemeLoadPosition(Sing.SingP3FourPOscilloscope, 'SingP3FourPOscilloscope');
      ThemeLoadPosition(Sing.SingP4FourPOscilloscope, 'SingP4FourPOscilloscope');
      ThemeLoadPosition(Sing.SingP1SixPOscilloscope, 'SingP1SixPOscilloscope');
      ThemeLoadPosition(Sing.SingP2SixPOscilloscope, 'SingP2SixPOscilloscope');
      ThemeLoadPosition(Sing.SingP3SixPOscilloscope, 'SingP3SixPOscilloscope');
      ThemeLoadPosition(Sing.SingP4SixPOscilloscope, 'SingP4SixPOscilloscope');
      ThemeLoadPosition(Sing.SingP5SixPOscilloscope, 'SingP5SixPOscilloscope');
      ThemeLoadPosition(Sing.SingP6SixPOscilloscope, 'SingP6SixPOscilloscope');
      ThemeLoadPosition(Sing.SingP1DuetFourPOscilloscope, 'SingP1DuetFourPOscilloscope');
      ThemeLoadPosition(Sing.SingP2DuetFourPOscilloscope, 'SingP2DuetFourPOscilloscope');
      ThemeLoadPosition(Sing.SingP3DuetFourPOscilloscope, 'SingP3DuetFourPOscilloscope');
      ThemeLoadPosition(Sing.SingP4DuetFourPOscilloscope, 'SingP4DuetFourPOscilloscope');
      ThemeLoadPosition(Sing.SingP1DuetSixPOscilloscope, 'SingP1DuetSixPOscilloscope');
      ThemeLoadPosition(Sing.SingP2DuetSixPOscilloscope, 'SingP2DuetSixPOscilloscope');
      ThemeLoadPosition(Sing.SingP3DuetSixPOscilloscope, 'SingP3DuetSixPOscilloscope');
      ThemeLoadPosition(Sing.SingP4DuetSixPOscilloscope, 'SingP4DuetSixPOscilloscope');
      ThemeLoadPosition(Sing.SingP5DuetSixPOscilloscope, 'SingP5DuetSixPOscilloscope');
      ThemeLoadPosition(Sing.SingP6DuetSixPOscilloscope, 'SingP6DuetSixPOscilloscope');

      //Line Bonus Texts
      Sing.LineBonusText[0] := Language.Translate('POPUP_AWFUL');
      Sing.LineBonusText[1] := Sing.LineBonusText[0];
      Sing.LineBonusText[2] := Language.Translate('POPUP_POOR');
      Sing.LineBonusText[3] := Language.Translate('POPUP_BAD');
      Sing.LineBonusText[4] := Language.Translate('POPUP_NOTBAD');
      Sing.LineBonusText[5] := Language.Translate('POPUP_GOOD');
      Sing.LineBonusText[6] := Language.Translate('POPUP_GREAT');
      Sing.LineBonusText[7] := Language.Translate('POPUP_AWESOME');
      Sing.LineBonusText[8] := Language.Translate('POPUP_PERFECT');

      //PausePopup
      ThemeLoadStatic(Sing.PausePopUp, 'PausePopUpStatic');

      // Score
      ThemeLoadBasic(Score, 'Score');

      ThemeLoadText(Score.TextArtist, 'ScoreTextArtist');
      ThemeLoadText(Score.TextTitle, 'ScoreTextTitle');
      ThemeLoadText(Score.TextArtistTitle, 'ScoreTextArtistTitle');

      // Send Button's
      for I := 1 to 3 do
         ThemeLoadButton(Score.ButtonSend[I], 'ScoreButtonSend' + IntToStr(I));

      //Level Translations
      //Fill ILevel
      ILevel[0] := Language.Translate('OPTION_VALUE_EASY');
      ILevel[1] := Language.Translate('OPTION_VALUE_MEDIUM');
      ILevel[2] := Language.Translate('OPTION_VALUE_HARD');

    end;
  end;
end;

{ Get the names, without the screen name, of the elements that the theme has for a screen: first the ones of the base theme in its order
  and then the ones that only exist in the current theme. Templates (Template = 1) are left out because they only exist to be inherited }
procedure TTheme.GetElements(const Screen: string; Elements: TStringList);
var
  Sections: TStringList;

  { Texts of the buttons, like MainButtonSoloText1, are loaded with their button }
  function IsButtonText(const Section: string): boolean;
  var
    Button: string;
  begin
    Button := TrimRightSet(Section, ['0'..'9']);
    Result := (Button <> Section) and EndsText('Text', Button);
    Button := Copy(Button, 1, Length(Button) - Length('Text'));
    Result := Result and (Length(Button) > Length(Screen)) and Self.SectionExists(Button);
  end;

  procedure AddElements(Ini: TMemIniFile);
  var
    Element, Section: string;
  begin
    Ini.ReadSections(Sections);
    for Section in Sections do
    begin
      Element := Copy(Section, Length(Screen) + 1, Length(Section));
      if
        StartsText(Screen, Section)
        and (Elements.IndexOf(Element) = -1)
        and (not Self.ThemeIni.ReadBool(Section, 'Template', Self.ThemeBase.ReadBool(Section, 'Template', false)))
        and (not IsButtonText(Section))
      then
        Elements.Add(Element);
    end;
  end;

begin
  Elements.Clear();
  Sections := TStringList.Create();
  try
    AddElements(Self.ThemeBase);
    AddElements(Self.ThemeIni);
  finally
    Sections.Free();
  end;
end;

procedure TTheme.ThemeLoadBasic(Theme: TThemeBasic; const Name: string);
begin
  Self.ThemeLoadBackground(Theme.Background, Name);
  Self.ThemeLoadTexts(Theme.Text, Name+'Text');
  Self.ThemeLoadStatics(Theme.Statics, Name+'Static');
end;

procedure TTheme.ThemeLoadBackground(var ThemeBackground: TThemeBackground; const Name: string);
var
  BGType, ColorName: string;
  I: TBackgroundType;
  R, G, B: real;
begin
  Self.SetSection(Name+'Background');
  Self.ReadProperty('Type', '', BGType);
  ThemeBackground.BGType := bgtAuto;
  for I := Low(BGT_Names) to High(BGT_Names) do
    if SameText(BGT_Names[I], BGType) then
      ThemeBackground.BGType := I;

  Self.ReadColor('Color', ColorName, R, G, B, 1);
  ThemeBackground.Color.R := R;
  ThemeBackground.Color.G := G;
  ThemeBackground.Color.B := B;
  Self.ReadProperty('Tex', '', ThemeBackground.Tex);
  Self.ReadProperty('Alpha', 1, ThemeBackground.Alpha);
end;

procedure TTheme.ThemeLoadText(var ThemeText: TThemeText; const Name: string);
begin
  Self.SetSection(Name);
  Self.ReadProperty('X', 0, ThemeText.X);
  Self.ReadProperty('Y', 0, ThemeText.Y);
  Self.ReadProperty('W', 0, ThemeText.W);
  Self.ReadProperty('Z', 0, ThemeText.Z);
  Self.ReadColor('Color', ThemeText.Color, ThemeText.ColR, ThemeText.ColG, ThemeText.ColB);
  Self.ReadColor('DColor', ThemeText.DColor, ThemeText.DColR, ThemeText.DColG, ThemeText.DColB);
  Self.ReadProperty('Font', ftNormal, ThemeText.Font);
  Self.ReadProperty('Size', 0, ThemeText.Size);
  Self.ReadProperty('Align', 0, ThemeText.Align);
  Self.ReadProperty('Text', '', ThemeText.Text);
  ThemeText.Text := ULanguage.Language.Translate(ThemeText.Text);
  Self.ReadProperty('Writable', false, ThemeText.Writable);
  Self.ReadProperty('Reflection', false, ThemeText.Reflection);
  Self.ReadProperty('ReflectionSpacing', 15, ThemeText.ReflectionSpacing);
end;

procedure TTheme.ThemeLoadTexts(var ThemeText: AThemeText; const Name: string);
var
  T: integer;
begin
  ThemeText := nil;
  T := 1;
  while Self.SectionExists(Name+IntToStr(T)) do
  begin
    SetLength(ThemeText, T);
    Self.ThemeLoadText(ThemeText[T - 1], Name+IntToStr(T));
    Inc(T);
  end;
end;

procedure TTheme.ThemeLoadStatic(var ThemeStatic: TThemeStatic; const Name: string);
begin
  Self.SetSection(Name);
  Self.ReadProperty('X', 0, ThemeStatic.X);
  Self.ReadProperty('Y', 0, ThemeStatic.Y);
  Self.ReadProperty('Z', 0, ThemeStatic.Z);
  Self.ReadProperty('W', 0, ThemeStatic.W);
  Self.ReadProperty('H', 0, ThemeStatic.H);
  Self.ReadProperty('PaddingX', 0, ThemeStatic.PaddingX);
  Self.ReadProperty('PaddingY', 0, ThemeStatic.PaddingY);
  Self.ReadColor('Color', ThemeStatic.Color, ThemeStatic.ColR, ThemeStatic.ColG, ThemeStatic.ColB);
  Self.ReadProperty('Alpha', 1, ThemeStatic.Alpha);
  Self.ReadProperty('Tex', '', ThemeStatic.Tex);
  Self.ReadProperty('Type', TEXTURE_TYPE_PLAIN, ThemeStatic.Typ);
  Self.ReadProperty('TexX1', 0, ThemeStatic.TexX1);
  Self.ReadProperty('TexY1', 0, ThemeStatic.TexY1);
  Self.ReadProperty('TexX2', 1, ThemeStatic.TexX2);
  Self.ReadProperty('TexY2', 1, ThemeStatic.TexY2);
  Self.ReadProperty('Reflection', false, ThemeStatic.Reflection);
  Self.ReadProperty('ReflectionSpacing', 15, ThemeStatic.ReflectionSpacing);
end;

procedure TTheme.ThemeLoadStatics(var ThemeStatic: AThemeStatic; const Name: string);
var
  S: integer;
begin
  ThemeStatic := nil;
  S := 1;
  while Self.SectionExists(Name+IntToStr(S)) do
  begin
    SetLength(ThemeStatic, S);
    Self.ThemeLoadStatic(ThemeStatic[S - 1], Name+IntToStr(S));
    Inc(S);
  end;
end;

procedure TTheme.ThemeLoadButton(var ThemeButton: TThemeButton; const Name: string);
begin
  if not Self.SectionExists(Name) then
  begin
    ThemeButton.Visible := false;
    Exit;
  end;
  Self.SetSection(Name);
  Self.ReadProperty('X', 0, ThemeButton.X);
  Self.ReadProperty('Y', 0, ThemeButton.Y);
  Self.ReadProperty('Z', 0, ThemeButton.Z);
  Self.ReadProperty('W', 0, ThemeButton.W);
  Self.ReadProperty('H', 0, ThemeButton.H);
  Self.ReadProperty('SelectW', ThemeButton.W, ThemeButton.SelectW);
  Self.ReadProperty('SelectH', ThemeButton.H, ThemeButton.SelectH);
  Self.ReadColor('Color', ThemeButton.Color, ThemeButton.ColR, ThemeButton.ColG, ThemeButton.ColB, 1);
  Self.ReadProperty('Int', 1, ThemeButton.Int);
  Self.ReadColor('DColor', ThemeButton.DColor, ThemeButton.DColR, ThemeButton.DColG, ThemeButton.DColB, 1);
  Self.ReadProperty('DInt', 1, ThemeButton.DInt);
  Self.ReadProperty('Tex', '', ThemeButton.Tex);
  Self.ReadProperty('Type', TEXTURE_TYPE_PLAIN, ThemeButton.Typ);
  Self.ReadProperty('Visible', true, ThemeButton.Visible);
  Self.ReadProperty('Reflection', false, ThemeButton.Reflection);
  Self.ReadProperty('ReflectionSpacing', 15, ThemeButton.ReflectionSpacing);
  Self.ReadProperty('DeSelectReflectionSpacing', ThemeButton.ReflectionSpacing, ThemeButton.DeSelectReflectionSpacing);
  Self.ReadProperty('Fade', true, ThemeButton.Fade);
  Self.ReadProperty('FadeText', true, ThemeButton.FadeText);
  Self.ReadProperty('FadeTex', '', ThemeButton.FadeTex);
  Self.ReadProperty('FadeTexPos', 0, ThemeButton.FadeTexPos);
  if (ThemeButton.FadeTexPos > 4) or (ThemeButton.FadeTexPos < 0) then
    ThemeButton.FadeTexPos := 0;

  Self.ReadProperty('Description', '', ThemeButton.Description);
  ThemeButton.Description := ULanguage.Language.Translate(ThemeButton.Description);
  Self.ThemeLoadTexts(ThemeButton.Text, Name+'Text');
end;

procedure TTheme.ThemeLoadSelectSlide(var ThemeSelectS: TThemeSelectSlide; const Name: string);
var
  ColorName: string;
begin
  Self.SetSection(Name);
  Self.ReadProperty('Text', '', ThemeSelectS.Text);
  ThemeSelectS.Text := ULanguage.Language.Translate(ThemeSelectS.Text);
  Self.ReadProperty('Tex', '', ThemeSelectS.Tex);
  Self.ReadProperty('Type', TEXTURE_TYPE_PLAIN, ThemeSelectS.Typ);
  Self.ReadProperty('TexSBG', '', ThemeSelectS.TexSBG);
  Self.ReadProperty('TypeSBG', TEXTURE_TYPE_PLAIN, ThemeSelectS.TypSBG);
  Self.ReadProperty('X', 0, ThemeSelectS.X);
  Self.ReadProperty('Y', 0, ThemeSelectS.Y);
  Self.ReadProperty('Z', 0, ThemeSelectS.Z);
  Self.ReadProperty('W', 0, ThemeSelectS.W);
  Self.ReadProperty('H', 0, ThemeSelectS.H);
  Self.ReadProperty('TextSize', 13, ThemeSelectS.TextSize);
  Self.ReadProperty('SkipX', 0, ThemeSelectS.SkipX);
  Self.ReadProperty('SBGW', 400, ThemeSelectS.SBGW);
  Self.ReadColor('Color', ColorName, ThemeSelectS.ColR, ThemeSelectS.ColG, ThemeSelectS.ColB);
  Self.ReadProperty('Int', 1, ThemeSelectS.Int);
  Self.ReadColor('DColor', ColorName, ThemeSelectS.DColR, ThemeSelectS.DColG, ThemeSelectS.DColB);
  Self.ReadProperty('DInt', 1, ThemeSelectS.DInt);
  Self.ReadColor('TColor', ColorName, ThemeSelectS.TColR, ThemeSelectS.TColG, ThemeSelectS.TColB);
  Self.ReadProperty('TInt', 1, ThemeSelectS.TInt);
  Self.ReadColor('TDColor', ColorName, ThemeSelectS.TDColR, ThemeSelectS.TDColG, ThemeSelectS.TDColB);
  Self.ReadProperty('TDInt', 1, ThemeSelectS.TDInt);
  Self.ReadColor('SBGColor', ColorName, ThemeSelectS.SBGColR, ThemeSelectS.SBGColG, ThemeSelectS.SBGColB);
  Self.ReadProperty('SBGInt', 1, ThemeSelectS.SBGInt);
  Self.ReadColor('SBGDColor', ColorName, ThemeSelectS.SBGDColR, ThemeSelectS.SBGDColG, ThemeSelectS.SBGDColB);
  Self.ReadProperty('SBGDInt', 1, ThemeSelectS.SBGDInt);
  Self.ReadColor('STColor', ColorName, ThemeSelectS.STColR, ThemeSelectS.STColG, ThemeSelectS.STColB);
  Self.ReadProperty('STInt', 1, ThemeSelectS.STInt);
  Self.ReadColor('STDColor', ColorName, ThemeSelectS.STDColR, ThemeSelectS.STDColG, ThemeSelectS.STDColB);
  Self.ReadProperty('STDInt', 1, ThemeSelectS.STDInt);
  Self.ReadProperty('ShowArrows', true, ThemeSelectS.ShowArrows);
  Self.ReadProperty('OneItemOnly', true, ThemeSelectS.OneItemOnly);
end;

procedure TTheme.ThemeLoadEqualizer(var ThemeEqualizer: TThemeEqualizer; const Name: string);
var
  ColorName: string;
begin
  Self.SetSection(Name);
  Self.ReadProperty('Visible', true, ThemeEqualizer.Visible);
  Self.ReadProperty('Direction', true, ThemeEqualizer.Direction);
  Self.ReadProperty('Alpha', 1, ThemeEqualizer.Alpha);
  Self.ReadProperty('Space', 1, ThemeEqualizer.Space);
  Self.ReadProperty('X', 0, ThemeEqualizer.X);
  Self.ReadProperty('Y', 0, ThemeEqualizer.Y);
  Self.ReadProperty('Z', 1, ThemeEqualizer.Z);
  Self.ReadProperty('W', 8, ThemeEqualizer.W);
  Self.ReadProperty('H', 8, ThemeEqualizer.H);
  Self.ReadProperty('Bands', 5, ThemeEqualizer.Bands);
  Self.ReadProperty('Length', 12, ThemeEqualizer.Length);
  Self.ReadColor('Color', ColorName, ThemeEqualizer.ColR, ThemeEqualizer.ColG, ThemeEqualizer.ColB);
  Self.ReadProperty('Reflection', false, ThemeEqualizer.Reflection);
  Self.ReadProperty('ReflectionSpacing', 15, ThemeEqualizer.ReflectionSpacing);
end;

procedure TTheme.ThemeLoadLyricBar(var ThemeLyricBar: TThemeLyricBar; const Name: string);
begin
  Self.ThemeLoadPosition(ThemeLyricBar.Lower, ReplaceStr(Name, 'Upper', 'Lower'));
  Self.ThemeLoadPosition(ThemeLyricBar.Upper, Name);
  Self.ReadProperty('YOffset', 0, ThemeLyricBar.YOffset); //Y jukebox lyric position offset
  Self.ReadProperty('IndicatorYOffset', 0, ThemeLyricBar.IndicatorYOffset);
end;

procedure TTheme.ThemeLoadPosition(var ThemePosition: TThemePosition; const Name: string);
begin
  Self.SetSection(Name);
  Self.ReadProperty('X', 0, ThemePosition.X);
  Self.ReadProperty('Y', 0, ThemePosition.Y);
  Self.ReadProperty('W', 0, ThemePosition.W);
  Self.ReadProperty('H', 0, ThemePosition.H);
end;

procedure TTheme.LoadColors;
var
  C: integer;
  RGB: string;
begin
  Self.SetSection('Colors');
  C := Self.Properties.Count;
  LastC := C + 2;
  SetLength(Color, LastC + 1 + UIni.IMaxPlayerCount * 3);

  // skin color
  Color[C].Name := 'ColorDark';
  Color[C].RGB := GetSystemColor(Skin.Color);
  Color[C + 1].Name := 'ColorLight';
  Color[C + 1].RGB := ColorSqrt(Color[C].RGB);
  Color[C + 2].Name := 'ColorLightest';
  Color[C + 2].RGB := ColorSqrt(Color[C + 1].RGB);

  // normal colors
  for C := 0 to Self.Properties.Count - 1 do
  begin
    Color[C].Name := Self.Properties.Names[C];
    RGB := Self.Properties.ValueFromIndex[C];
    Color[C].RGB.R := StrToInt(ExtractWord(1, RGB, [' '])) / 255;
    Color[C].RGB.G := StrToInt(ExtractWord(2, RGB, [' '])) / 255;
    Color[C].RGB.B := StrToInt(ExtractWord(3, RGB, [' '])) / 255;
  end;

  LoadPlayersColors(UIni.Ini.PlayerColor);
end;

{ Set colors P1..P6 (dark, light and lightest) from palette indexes; players without index keep their current colors }
procedure LoadPlayersColors(const ColorIndexes: array of integer);
var
  C, I: integer;
  Player: string;
begin
  if Length(ColorIndexes) > UIni.IMaxPlayerCount then
    raise Exception.Create('Invalid number of player colors');

  for I := 0 to High(ColorIndexes) do
  begin
    C := LastC + 1 + I * 3;
    Player := 'P' + IntToStr(I + 1);
    Color[C].Name := Player + 'Dark';
    Color[C].RGB := GetPlayerColor(ColorIndexes[I]);
    Color[C + 1].Name := Player + 'Light';
    Color[C + 1].RGB := GetPlayerLightColor(ColorIndexes[I]);
    Color[C + 2].Name := Player + 'Lightest';
    Color[C + 2].RGB := ColorSqrt(Color[C + 1].RGB);
  end;
end;

function ColorExists(Name: string): integer;
begin
  Result := High(Color);
  while (Result >= 0) and (Color[Result].Name <> Name) do
    Dec(Result);
end;

procedure LoadColor(var R, G, B: real; ColorName: string);
var
  C: integer;
begin
  C := ColorExists(ColorName);
  if C >= 0 then
  begin
    R := Color[C].RGB.R;
    G := Color[C].RGB.G;
    B := Color[C].RGB.B;
  end;
end;

function GetSystemColor(Color: integer): TRGB;
begin
  if (Color < Low(UIni.IColor)) or (Color > High(UIni.IColor)) then
    Color := Low(UIni.IColor);
  Result := GetPlayerColor(UIni.Ini.GetPlayerColorIndex(UIni.IColor[Color]));
end;

function GetPlayerColor(Color: integer): TRGB;
begin
  if (Color < Low(UIni.PlayerColorRGB)) or (Color > High(UIni.PlayerColorRGB)) then
    Color := UIni.Ini.GetDefaultPlayerColor(0);
  Result := UIni.PlayerColorRGB[Color];
end;

function GetPlayerLightColor(Color: integer): TRGB;
begin
  Result := GetPlayerColor(Color);
  Result.R := (Result.R + 1) / 2;
  Result.G := (Result.G + 1) / 2;
  Result.B := (Result.B + 1) / 2;
end;

function ColorSqrt(RGB: TRGB): TRGB;
begin
  Result.R := sqrt(RGB.R);
  Result.G := sqrt(RGB.G);
  Result.B := sqrt(RGB.B);
end;

procedure TTheme.ThemeScoreLoad;
var
  I: integer;
  prefix: string;
begin
  // Score
  ThemeLoadBasic(Score, 'Score');

  ThemeLoadText(Score.TextArtist, 'ScoreTextArtist');
  ThemeLoadText(Score.TextTitle, 'ScoreTextTitle');
  ThemeLoadText(Score.TextArtistTitle, 'ScoreTextArtistTitle');

  prefix := '';
  if not((Ini.Players < 3) or (Ini.Screens = 1)) then
  begin
    // 4 players 1 screen
    if (Ini.Players = 3) then
      prefix := 'FourP';

    // 6 players 1 screen
    if (Ini.Players = 4) then
      prefix := 'SixP';
  end;

  for I := 1 to 6 do
  begin
    ThemeLoadStatics(Score.PlayerStatic[I],        'Score' + prefix + 'Player' + IntToStr(I) + 'Static');
    ThemeLoadTexts(Score.PlayerTexts[I],           'Score' + prefix + 'Player' + IntToStr(I) + 'Text');
    ThemeLoadStatic(Score.AvatarStatic[I],         'Score' + prefix + 'Player' + IntToStr(I) + 'Avatar');

    ThemeLoadText(Score.TextName[I],               'Score' + prefix + 'TextName'             + IntToStr(I));
    ThemeLoadText(Score.TextScore[I],              'Score' + prefix + 'TextScore'            + IntToStr(I));
    ThemeLoadText(Score.TextNotes[I],              'Score' + prefix + 'TextNotes'            + IntToStr(I));
    ThemeLoadText(Score.TextNotesScore[I],         'Score' + prefix + 'TextNotesScore'       + IntToStr(I));
    ThemeLoadText(Score.TextLineBonus[I],          'Score' + prefix + 'TextLineBonus'        + IntToStr(I));
    ThemeLoadText(Score.TextLineBonusScore[I],     'Score' + prefix + 'TextLineBonusScore'   + IntToStr(I));
    ThemeLoadText(Score.TextGoldenNotes[I],        'Score' + prefix + 'TextGoldenNotes'      + IntToStr(I));
    ThemeLoadText(Score.TextGoldenNotesScore[I],   'Score' + prefix + 'TextGoldenNotesScore' + IntToStr(I));
    ThemeLoadText(Score.TextTotal[I],              'Score' + prefix + 'TextTotal'            + IntToStr(I));
    ThemeLoadText(Score.TextTotalScore[I],         'Score' + prefix + 'TextTotalScore'       + IntToStr(I));

    ThemeLoadStatic(Score.StaticBoxLightest[I],    'Score' + prefix + 'StaticBoxLightest'    + IntToStr(I));
    ThemeLoadStatic(Score.StaticBoxLight[I],       'Score' + prefix + 'StaticBoxLight'       + IntToStr(I));
    ThemeLoadStatic(Score.StaticBoxDark[I],        'Score' + prefix + 'StaticBoxDark'        + IntToStr(I));

    ThemeLoadStatic(Score.StaticBackLevel[I],      'Score' + prefix + 'StaticBackLevel'      + IntToStr(I));
    ThemeLoadStatic(Score.StaticBackLevelRound[I], 'Score' + prefix + 'StaticBackLevelRound' + IntToStr(I));
    ThemeLoadStatic(Score.StaticLevel[I],          'Score' + prefix + 'StaticLevel'          + IntToStr(I));
    ThemeLoadStatic(Score.StaticLevelRound[I],     'Score' + prefix + 'StaticLevelRound'     + IntToStr(I));
    ThemeLoadStatic(Score.StaticRatings[I],        'Score' + prefix + 'StaticRatingPicture'  + IntToStr(I));

    ThemeLoadButton(Score.ButtonContinue,          'ScoreButtonContinue');
  end;
end;

procedure TTheme.ThemeSongLoad;
var
  prefix: string;
begin
  prefix := '';
  case (TSongMenuMode(Ini.SongMenu)) of
    smRoulette: prefix := 'Roulette';
    smChessboard: prefix := 'Chessboard';
    smCarousel: prefix := 'Carousel';
    smSlotMachine: prefix := 'SlotMachine';
    smSlide: prefix := 'Slide';
    smList: prefix := 'List';
    smCompactList: prefix := 'CompactList';
    smMosaic: prefix := 'Mosaic';
  end;
  // Song
  ThemeLoadBasic(Song, 'Song' + prefix);

  ThemeLoadText(Song.TextNoSongs, 'SongTextNoSongs');
  ThemeLoadText(Song.TextArtist, 'Song' + prefix + 'TextArtist');
  ThemeLoadText(Song.TextTitle, 'Song' + prefix + 'TextTitle');
  ThemeLoadText(Song.TextNumber, 'Song' + prefix + 'TextNumber');
  ThemeLoadText(Song.TextYear, 'Song' + prefix + 'TextYear');
  ThemeLoadText(Song.TextCreator, 'Song' + prefix + 'TextCreator');
  ThemeLoadText(Song.TextFixer, 'Song' + prefix + 'TextFixer');
  Self.ThemeLoadText(Self.Song.SearchText, 'Song'+prefix+'SearchText');
  Self.ThemeLoadText(Self.Song.SearchTextPlaceholder, 'Song'+prefix+'SearchTextPlaceholder');
  Self.ThemeLoadStatic(Self.Song.SearchIcon, 'Song'+prefix+'SearchIcon');
  Self.ThemeLoadText(Self.Song.TextShortcuts, 'Song'+prefix+'TextShortcuts');
  Self.ThemeLoadText(Self.Song.TextShortcutsLeft, 'Song'+prefix+'TextShortcutsLeft');
  Self.ThemeLoadText(Self.Song.TextShortcutsKey, 'SongTextShortcutsKey');

  //Song icons
  Self.ThemeLoadStatic(Self.Song.VideoIcon, 'Song'+prefix+'VideoIcon');
  Self.ThemeLoadStatic(Self.Song.MedleyIcon, 'Song'+prefix+'MedleyIcon');
  Self.ThemeLoadStatic(Self.Song.CalculatedMedleyIcon, 'Song'+prefix+'CalculatedMedleyIcon');
  Self.ThemeLoadStatic(Self.Song.DuetIcon, 'Song'+prefix+'DuetIcon');
  Self.ThemeLoadStatic(Self.Song.RapIcon, 'Song'+prefix+'RapIcon');
  Self.ThemeLoadStatic(Self.Song.CreatorIcon, 'Song'+prefix+'CreatorIcon');
  Self.ThemeLoadStatic(Self.Song.FixerIcon, 'Song'+prefix+'FixerIcon');
  Self.ThemeLoadStatic(Self.Song.UnvalidatedIcon, 'Song'+prefix+'UnvalidatedIcon');

  //Show Cat in TopLeft Mod
  ThemeLoadText(Song.TextCat, 'Song' + prefix + 'TextCat');

  //Load Cover Pos and Size from Theme Mod
  Self.SetSection('Song'+prefix+'Cover');
  Self.ReadProperty('Cols', 4, Self.Song.Cover.Cols);
  Self.ReadProperty('H', 200, Self.Song.Cover.H);
  Self.ReadProperty('W', 300, Self.Song.Cover.W);
  Self.ReadProperty('X', 300, Self.Song.Cover.X);
  Self.ReadProperty('Y', 100, Self.Song.Cover.Y);
  Self.ReadProperty('Padding', 0, Self.Song.Cover.Padding);
  Self.ReadProperty('Reflections', false, Self.Song.Cover.Reflections);
  Self.ReadProperty('ReflectionSpacing', 0, Self.Song.Cover.ReflectionSpacing);
  Self.ReadProperty('Rows', 4, Self.Song.Cover.Rows);
  //zoom for smChessboard and smMosaic
  Self.ReadProperty('ZoomThumbH', 0, Self.Song.Cover.ZoomThumbH);

  if TSongMenuMode(Ini.SongMenu) in [smList, smCompactList] then
  begin
    Self.SetSection('Song'+prefix+'SelectSong');
    Self.ReadProperty('X', 300, Self.Song.ListCover.X);
    Self.ReadProperty('Y', 100, Self.Song.ListCover.Y);
    Self.ReadProperty('W', 300, Self.Song.ListCover.W);
    Self.ReadProperty('H', 200, Self.Song.ListCover.H);
    Self.ReadProperty('Z', 1, Self.Song.ListCover.Z);
    Self.ReadProperty('Reflection', false, Self.Song.ListCover.Reflection);
    Self.ReadProperty('ReflectionSpacing', 0, Self.Song.ListCover.ReflectionSpacing);
    Self.ReadProperty('Padding', 4, Self.Song.ListCover.Padding);
    Self.ReadProperty('Type', TEXTURE_TYPE_PLAIN, Self.Song.ListCover.Typ);
    Self.ReadProperty('Tex', '', Self.Song.ListCover.Tex);
    Self.ReadProperty('DTex', '', Self.Song.ListCover.DTex);
    Self.ReadColor('Color', Self.Song.ListCover.Color, Self.Song.ListCover.ColR, Self.Song.ListCover.ColG, Self.Song.ListCover.ColB);
    Self.ReadColor('DColor', Self.Song.ListCover.DColor, Self.Song.ListCover.DColR, Self.Song.ListCover.DColG, Self.Song.ListCover.DColB);
  end;
  Self.ThemeLoadStatic(
    Self.Song.MainCover,
    'Song'+prefix+IfThen(Self.SectionExists('Song'+prefix+'MainCover'), 'MainCover', 'Cover')
  );

  ThemeLoadEqualizer(Song.Equalizer, 'Song' + prefix + 'Equalizer');

  //Ranking Song Screen
  ThemeLoadText(Song.TextMyScores, 'Song' + prefix + 'TextMyScores');
  ThemeLoadText(Song.TextWebsite, 'Song' + prefix + 'TextWebsite');
  ThemeLoadText(Song.TextUserLocalScore1, 'Song' + prefix + 'TextUserLocalScore1');
  ThemeLoadText(Song.TextUserLocalScore2, 'Song' + prefix + 'TextUserLocalScore2');
  ThemeLoadText(Song.TextUserLocalScore3, 'Song' + prefix + 'TextUserLocalScore3');
  ThemeLoadText(Song.TextLocalScore1, 'Song' + prefix + 'TextLocalScore1');
  ThemeLoadText(Song.TextLocalScore2, 'Song' + prefix + 'TextLocalScore2');
  ThemeLoadText(Song.TextLocalScore3, 'Song' + prefix + 'TextLocalScore3');
  ThemeLoadText(Song.TextUserOnlineScore1, 'Song' + prefix + 'TextUserOnlineScore1');
  ThemeLoadText(Song.TextUserOnlineScore2, 'Song' + prefix + 'TextUserOnlineScore2');
  ThemeLoadText(Song.TextUserOnlineScore3, 'Song' + prefix + 'TextUserOnlineScore3');
  ThemeLoadText(Song.TextOnlineScore1, 'Song' + prefix + 'TextOnlineScore1');
  ThemeLoadText(Song.TextOnlineScore2, 'Song' + prefix + 'TextOnlineScore2');
  ThemeLoadText(Song.TextOnlineScore3, 'Song' + prefix + 'TextOnlineScore3');

  //Party and Non Party specific Statics and Texts
  ThemeLoadStatics (Song.StaticParty, 'Song' + prefix + 'StaticParty');
  ThemeLoadTexts (Song.TextParty, 'Song' + prefix + 'TextParty');

  ThemeLoadStatics (Song.StaticNonParty, 'Song' + prefix + 'StaticNonParty');
  ThemeLoadTexts (Song.TextNonParty, 'Song' + prefix + 'TextNonParty');

  // Duet Singers
  ThemeLoadStatic (Song.Static2PlayersDuetSingerP1, 'Song' + prefix + 'Static2PlayersDuetSingerP1');
  ThemeLoadStatic (Song.Static2PlayersDuetSingerP2, 'Song' + prefix + 'Static2PlayersDuetSingerP2');
  ThemeLoadText (Song.Text2PlayersDuetSingerP1, 'Song' + prefix + 'Text2PlayersDuetSingerP1');
  ThemeLoadText (Song.Text2PlayersDuetSingerP2, 'Song' + prefix + 'Text2PlayersDuetSingerP2');

  ThemeLoadStatic (Song.Static3PlayersDuetSingerP1, 'Song' + prefix + 'Static3PlayersDuetSingerP1');
  ThemeLoadStatic (Song.Static3PlayersDuetSingerP2, 'Song' + prefix + 'Static3PlayersDuetSingerP2');
  ThemeLoadStatic (Song.Static3PlayersDuetSingerP3, 'Song' + prefix + 'Static3PlayersDuetSingerP3');
  ThemeLoadText (Song.Text3PlayersDuetSingerP1, 'Song' + prefix + 'Text3PlayersDuetSingerP1');
  ThemeLoadText (Song.Text3PlayersDuetSingerP2, 'Song' + prefix + 'Text3PlayersDuetSingerP2');
  ThemeLoadText (Song.Text3PlayersDuetSingerP3, 'Song' + prefix + 'Text3PlayersDuetSingerP3');

  // 4/6 players 1 screen
  ThemeLoadStatic (Song.Static4PlayersDuetSingerP3, 'Song' + prefix + 'Static4PlayersDuetSingerP3');
  ThemeLoadStatic (Song.Static4PlayersDuetSingerP4, 'Song' + prefix + 'Static4PlayersDuetSingerP4');

  ThemeLoadStatic (Song.Static6PlayersDuetSingerP4, 'Song' + prefix + 'Static6PlayersDuetSingerP4');
  ThemeLoadStatic (Song.Static6PlayersDuetSingerP5, 'Song' + prefix + 'Static6PlayersDuetSingerP5');
  ThemeLoadStatic (Song.Static6PlayersDuetSingerP6, 'Song' + prefix + 'Static6PlayersDuetSingerP6');

  //Party Mode
  Self.ThemeLoadStatic(Song.StaticTeamJoker, 'Song'+prefix+'StaticTeamJoker');

  ThemeLoadText (Song.TextPartyTime, 'Song' + prefix + 'TextPartyTime');

  ThemeLoadText (Song.InfoMessageText, 'Song' + prefix + 'InfoMessageText');
  ThemeLoadStatic (Song.InfoMessageBG, 'Song' + prefix + 'InfoMessageBG');
end;

{ Free the objects of the previous theme, if any }
procedure TTheme.FreeThemeObjects();
begin
  FreeAndNil(Self.Song);
  FreeAndNil(Self.Sing);
  FreeAndNil(Self.Jukebox);
  FreeAndNil(Self.Score);
end;

procedure TTheme.CreateThemeObjects();
begin
  Self.FreeThemeObjects();
  Self.Song := TThemeSong.Create();
  Self.Sing := TThemeSing.Create();
  Self.Jukebox := TThemeJukebox.Create();
  Self.Score := TThemeScore.Create();
end;

end.
