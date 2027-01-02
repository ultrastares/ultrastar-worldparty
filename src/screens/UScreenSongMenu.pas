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


unit UScreenSongMenu;

interface

{$IFDEF FPC}
  {$MODE OBJFPC}
{$ENDIF}

{$I switches.inc}

uses
  UCommon,
  UMenu,
  sdl2,
  UDisplay,
  UIni,
  UMusic,
  UFiles,
  SysUtils;

type
  TScreenSongMenu = class(TMenu)
    private
      CurMenu:         byte; // num of the cur. shown menu
      procedure ShowMenu(sMenu: byte; const Title: string; const Buttons: array of string);
    public
      Visible: boolean; // whether the menu should be drawn

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure MenuShow(sMenu: byte);
      procedure HandleReturn;
      function CountMedleySongs: integer;
  end;

const
  SM_Main = 1;

  SM_PlayList         = 64 or 1;
  SM_Playlist_Add     = 64 or 2;
  SM_Playlist_New     = 64 or 3;

  SM_Playlist_DelItem = 64 or 5;

  SM_Playlist_Load    = 64 or 8 or 1;
  SM_Playlist_Del     = 64 or 8 or 5;

  SM_Party_Main       = 128 or 1;
  SM_Party_Joker      = 128 or 2;
  SM_Party_Free_Main  = 128 or 5;

  SM_Refresh_Scores   = 64 or 6;
  SM_Song             = 64 or 8;
  SM_Medley           = 64 or 16;
  SM_Sorting = 64 or 32;
  SM_Search_new_songs = 64 or 7;

var
  SelectValue1: integer;
  SelectValue2: integer;
  SelectValue3: integer;

  vocal_remover_activated: boolean;

implementation

uses
  UDatabase,
  UGraphic,
  UMain,
  UNote,
  UTexture,
  ULanguage,
  UParty,
  UPlaylist,
  USong,
  USongQueue,
  USongs,
  UAudioPlaybackBase,
  UUnicodeUtils;

function TScreenSongMenu.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // key down
    if (CurMenu = SM_Playlist_New) and Self.IsSelected('Button2') then
    begin
      // check normal keys
      if IsAlphaNumericChar(CharCode) or
         (CharCode in [Ord(' '), Ord('-'), Ord('_'), Ord('!'),
                       Ord(','), Ord('<'), Ord('/'), Ord('*'),
                       Ord('?'), Ord(''''), Ord('"')]) then
      begin
        with Self.ButtonByName('Button2').Text[0] do
          Text := Text + UCS4ToUTF8String(CharCode);

        exit;
      end;

      // check special keys
      case PressedKey of
        SDLK_BACKSPACE:
          begin
            Self.ButtonByName('Button2').Text[0].DeleteLastLetter;
            exit;
          end;
      end;
    end;

    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE:
        begin
          AudioPlayback.PlaySound(SoundLib.Back);
          Visible := false;
        end;

      SDLK_RETURN:
        begin
          HandleReturn;
        end;

      SDLK_DOWN: InteractNext;
      SDLK_UP:   InteractPrev;

      SDLK_RIGHT,
      SDLK_LEFT:
        Self.ChangeSelect(PressedKey = SDLK_RIGHT);
      SDLK_F10:
        Self.Visible := false;
    end;
  end;
end;

constructor TScreenSongMenu.Create;
begin
  inherited Create;

  Self.LoadScreen('SongMenu');
end;

function TScreenSongMenu.CountMedleySongs: integer;
var
  Count, I: integer;
begin

  Count := 0;

  for I:= 0 to High(CatSongs.Song) do
  begin

    if (CatSongs.Song[I].Visible) and (CatSongs.Song[I].Medley.Source <> msNone) then
      Count := Count + 1;

    if (Count = 5) then
      break;

  end;

  Result := Count;
end;

{ Show only the buttons with a text and hide all selects, that appear again with BindSelect }
procedure TScreenSongMenu.ShowMenu(sMenu: byte; const Title: string; const Buttons: array of string);
const
  Icons: array[0..5] of string = ('SelectSong', 'SortSongs', 'UpdateScore', 'Refresh', 'Playlist', 'Removal');
var
  I: integer;
begin
  Self.CurMenu := sMenu;
  Self.TextByName('TextMenu').Text := ULanguage.Language.Translate(Title);
  for I := 0 to High(Icons) do
    Self.StaticByName('Static'+Icons[I]).Visible := sMenu = SM_Main;

  for I := 0 to High(Self.SelectsS) do
    Self.SelectsS[I].Visible := false;

  for I := 0 to 5 do
    with Self.ButtonByName('Button'+IntToStr(I + 1)) do
    begin
      Selectable := true;
      Visible := (I <= High(Buttons)) and (Buttons[I] <> '');
      if Visible then
        Text[0].Text := ULanguage.Language.Translate(Buttons[I]);
    end;
end;

procedure TScreenSongMenu.MenuShow(sMenu: byte);
var
  I: integer;
  Sortings, Names: TUTF8StringDynArray;
  Tabs, Duets, YesText, NoText: UTF8String;

  { Show the playlists or a message if there are none }
  procedure ShowPlaylists;
  begin
    SetLength(Names, Length(PlaylistMan.Playlists));
    if Length(Names) = 0 then
    begin
      Self.ButtonByName('Button3').Text[0].Text := ULanguage.Language.Translate('SONG_MENU_PLAYLIST_NOEXISTING');
      Self.ButtonByName('Button3').Visible := true;
      Self.ButtonByName('Button3').Selectable := false;
      Self.ButtonByName('Button4').Visible := false;
      Exit;
    end;

    PlaylistMan.GetNames(Names);
    if SelectValue3 > High(Names) then
      SelectValue3 := High(Names);

    Self.BindSelect('SelectSlide3', SelectValue3, Names);
  end;

begin
  Interaction := 0; // reset interaction
  Visible := true;  // set visible
  case sMenu of
    SM_Main:
      begin
        Self.ShowMenu(sMenu, 'SONG_MENU_NAME_MAIN', ['C_SELECT_THIS_SONG', 'C_SORT_SONGS', 'C_REFRESH_SCORES', 'C_SEARCH_NEW_SONGS', 'C_OPEN_PLAYLIST', 'SONG_MENU_MUTE_VOICE']);
        if vocal_remover_activated then
          Self.ButtonByName('Button6').Text[0].Text := ULanguage.Language.Translate('SONG_MENU_RESUME_VOICE');
      end;

    SM_Song:
      begin
        Self.ShowMenu(sMenu, 'SONG_MENU_NAME_SONG', ['SONG_MENU_PLAY', 'SONG_MENU_CHANGEPLAYERS', 'SONG_MENU_PLAYLIST_ADD', 'C_SING_MEDLEY', 'C_BACK']);
        Self.ButtonByName('Button4').Visible := (Length(UNote.PlaylistMedley.Song) > 0)
          or (USongs.CatSongs.Song[UGraphic.ScreenSong.Interaction].Medley.Source > msNone);
      end;

    SM_Medley:
      begin
        Self.ShowMenu(sMenu, 'C_MEDLEY', ['SONG_MENU_START_MEDLEY', 'SONG_MENU_START_5_MEDLEY', 'C_BACK']);
        Self.ButtonByName('Button1').Visible := (Length(UNote.PlaylistMedley.Song) > 0)
          or (USongs.CatSongs.Song[UGraphic.ScreenSong.Interaction].Medley.Source > msNone);
        I := Self.CountMedleySongs();
        Self.ButtonByName('Button2').Visible := I > 1;
        Self.ButtonByName('Button2').Text[0].Text := Format(ULanguage.Language.Translate('SONG_MENU_START_5_MEDLEY'), [I]);
      end;

    SM_Sorting:
      begin
        Self.ShowMenu(sMenu, 'C_SORT_SONGS', ['', '', '', 'C_APPLY_CHANGES', 'C_BACK']);
        SelectValue1 := UIni.Ini.Tabs;
        SelectValue2 := UIni.Ini.Sorting;
        SelectValue3 := UIni.Ini.ShowDuets;
        Tabs := ULanguage.Language.Translate('SING_OPTIONS_GENERAL_TABS')+': ';
        Duets := ULanguage.Language.Translate('SING_OPTIONS_GENERAL_DUETS')+': ';
        NoText := ULanguage.Language.Translate('C_NO');
        YesText := ULanguage.Language.Translate('C_YES');
        Sortings := UIni.Ini.GetSortingNames();
        for I := 0 to High(Sortings) do
          Sortings[I] := ULanguage.Language.Translate('SING_OPTIONS_GENERAL_SORTING')+': '+Sortings[I];

        Self.BindSelect('SelectSlide1', SelectValue1, [Tabs+NoText, Tabs+YesText]);
        Self.BindSelect('SelectSlide2', SelectValue2, Sortings);
        Self.BindSelect('SelectSlide3', SelectValue3, [Duets+NoText, Duets+YesText, Duets+ULanguage.Language.Translate('OPTION_VALUE_BOTH_VERSIONS')]);
      end;

    SM_PlayList:
      Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PLAYLIST', ['SONG_MENU_PLAY', 'SONG_MENU_CHANGEPLAYERS', 'SONG_MENU_PLAYLIST_DEL']);

    SM_Playlist_Add:
      begin
        Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PLAYLIST_ADD', ['SONG_MENU_PLAYLIST_ADD_NEW', '', '', 'SONG_MENU_PLAYLIST_ADD_EXISTING', 'C_BACK']);
        ShowPlaylists();
      end;

    SM_Playlist_New:
      Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PLAYLIST_NEW', ['', 'SONG_MENU_PLAYLIST_NEW_UNNAMED', '', 'SONG_MENU_PLAYLIST_NEW_CREATE', 'C_BACK']);

    SM_Playlist_DelItem:
      Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PLAYLIST_DELITEM', ['SONG_MENU_YES', '', '', 'C_BACK']);

    SM_Playlist_Load:
      begin
        Self.ShowMenu(sMenu, 'C_PLAYLIST', ['SONG_MENU_PLAYLIST_DELCURRENT', '', '', 'SONG_MENU_PLAYLIST_LOAD', 'SONG_QUEUE_PLAYLIST', 'C_BACK']);
        Self.ButtonByName('Button1').Visible := USongs.CatSongs.CatNumShow = -3; //only when a playlist is opened
        ShowPlaylists();
        Self.ButtonByName('Button5').Visible := Length(Names) > 0;
        if Length(Names) > 0 then
          Self.InteractionName := 'SelectSlide3'
        else
          Self.InteractionName := 'Button6';
      end;

    SM_Playlist_Del:
      Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PLAYLIST_DEL', ['SONG_MENU_YES', '', '', 'C_BACK']);

    SM_Party_Main:
      Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PARTY_MAIN', ['SONG_MENU_PLAY', '', '', 'SONG_MENU_JOKER']);

    SM_Party_Joker:
      begin
        Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PARTY_JOKER', ['', '', '', 'C_BACK']);
        for I := 0 to High(Party.Teams) do
          if Party.Teams[I].JokersLeft > 0 then
          begin
            Self.ButtonByName('Button'+IntToStr(I + 1)).Visible := true;
            Self.ButtonByName('Button'+IntToStr(I + 1)).Text[0].Text := UTF8String(Party.Teams[I].Name);
          end;
      end;

    SM_Refresh_Scores:
      begin
        Self.ShowMenu(sMenu, 'C_REFRESH_SCORES', ['', '', '', 'SONG_MENU_REFRESH_SCORES_REFRESH', 'C_BACK']);
        SetLength(Names, 0);
        if Length(DataBase.NetworkUser) > 1 then
        begin
          SetLength(Names, 1);
          Names[0] := ULanguage.Language.Translate('SONG_MENU_REFRESH_SCORES_ALL_WEB');
        end;
        for I := 0 to High(DataBase.NetworkUser) do
        begin
          SetLength(Names, Length(Names) + 1);
          Names[High(Names)] := DataBase.NetworkUser[I].Website;
        end;

        if Length(Names) > 0 then
        begin
          Self.BindSelect('SelectSlide1', SelectValue1, [ULanguage.Language.Translate('SONG_MENU_REFRESH_SCORES_ONLINE'), ULanguage.Language.Translate('SONG_MENU_REFRESH_SCORES_FILE')]);
          Self.BindSelect('SelectSlide2', SelectValue2, [ULanguage.Language.Translate('SONG_MENU_REFRESH_SCORES_ONLY_SONG'), ULanguage.Language.Translate('SONG_MENU_REFRESH_SCORES_ALL_SONGS')]);
          Self.BindSelect('SelectSlide3', SelectValue3, Names);
        end
        else
        begin
          Self.ButtonByName('Button3').Text[0].Text := ULanguage.Language.Translate('C_NO_INTERNET_CONNECTION');
          Self.ButtonByName('Button3').Visible := true;
          Self.ButtonByName('Button3').Selectable := false;
          Self.ButtonByName('Button4').Visible := false;
        end;
      end;

    SM_Party_Free_Main:
      Self.ShowMenu(sMenu, 'SONG_MENU_NAME_PARTY_MAIN', ['SONG_MENU_PLAY']);

    SM_Search_new_songs:
      begin
        Self.FadeTo(@UGraphic.ScreenMain);
        UGraphic.ScreenMain.ReloadSongs();
      end;
  end;
  if not Self.IsSelectable(Self.Interaction) then
    Self.InteractNext();
end;

procedure TScreenSongMenu.HandleReturn;
begin
  case CurMenu of
    SM_Main:
      begin
        case Self.InteractionName of
          'Button1':
              MenuShow(SM_Song);
          'Button2':
              Self.MenuShow(SM_Sorting);
          'Button3':
              // show refresh scores menu
              MenuShow(SM_Refresh_Scores);
          'Button4':
              MenuShow(SM_Search_new_songs);
          'Button5':
              MenuShow(SM_Playlist_Load);
          'Button6':
              begin
                UAudioPlaybackBase.ToggleVoiceRemoval();
                Visible := false;
                if (vocal_remover_activated) then
                  vocal_remover_activated := false
                else 
                  vocal_remover_activated := true;
                UGraphic.ScreenSong.RefreshPreview();
              end;
        end;
      end;

      SM_Song:
      begin
        case Self.InteractionName of
          'Button1':
            begin

              //if (CatSongs.Song[ScreenSong.Interaction].isDuet and ((PlayersPlay=1) or
              //   (PlayersPlay=3) or (PlayersPlay=6))) then
              //  ScreenPopupError.ShowPopup(Language.Translate('SING_ERROR_DUET_NUM_PLAYERS'))
              //else
              //begin
                ScreenSong.StartSong;
                Visible := false;
              //end;
            end;

          'Button2':
            begin
              // select new players then sing:
              ScreenSong.SelectPlayers;
              Visible := false;
            end;

          'Button3':
            begin
              // show add to playlist menu
              MenuShow(SM_Playlist_Add);
            end;
          'Button4':
            begin
              // show Medley menu
              MenuShow(SM_Medley);
            end;

          'Button5':
            begin
              // show main menu (cancel)
              MenuShow(SM_Main);
            end;
          end;
      end;

    SM_Medley:
      case Self.InteractionName of
        'Button1':
          begin
            UGraphic.ScreenSong.StartMedley(0, msCalculated);
            Self.Visible := False;
          end;
        'Button2':
          begin
            UGraphic.ScreenSong.StartMedley(5, msCalculated);
            Self.Visible := False;
          end;
        'Button3':
          Self.MenuShow(SM_Main);
      end;
      SM_Sorting:
        begin
          case Self.InteractionName of
            'Button4':
              begin
                UIni.Ini.Sorting := SelectValue2;
                UIni.Ini.Tabs := SelectValue1;
                UIni.Ini.ShowDuets := SelectValue3;
                UIni.Ini.Save();
                UGraphic.ScreenSong.QuitSearch();
                UGraphic.ScreenSong.OnShow();
                Visible := false;
              end;
            'Button5':
              if USongs.CatSongs.Song[UGraphic.ScreenSong.Interaction].Main then
                Visible := false
              else
                Self.MenuShow(SM_Main);
          end;
        end;

    SM_PlayList:
      begin
        Visible := false;
        case Self.InteractionName of
          'Button1':
            begin
              ScreenSong.StartSong;
              Visible := false;
            end;

          'Button2':
            begin
              // select new players then sing:
              ScreenSong.SelectPlayers;
              Visible := false;
            end;

          'Button3':
            begin
              // show add to playlist menu
              MenuShow(SM_Playlist_DelItem);
            end;

        end;
      end;

    SM_Playlist_Add:
      begin
        case Self.InteractionName of
          'Button1':
            begin
              MenuShow(SM_Playlist_New);
            end;

          'Button4':
            begin
              PlaylistMan.AddItem(ScreenSong.Interaction, SelectValue3);
              Visible := false;
            end;

          'Button5':
            begin
              // show song menu
              MenuShow(SM_Song);
            end;

        end;
      end;

      SM_Playlist_New:
      begin
        case Self.InteractionName of
          'Button4':
            begin
              // create playlist and add song
              PlaylistMan.AddItem(
              ScreenSong.Interaction,
              PlaylistMan.AddPlaylist(Self.ButtonByName('Button2').Text[0].Text));
              Visible := false;
            end;

          'Button5':
            begin
              // show add song menu
              MenuShow(SM_Playlist_Add);
            end;

        end;
      end;

    SM_Playlist_DelItem:
      begin
        Visible := false;
        case Self.InteractionName of
          'Button1':
            begin
              // delete
              PlayListMan.DelItem(PlayListMan.GetIndexbySongID(ScreenSong.Interaction));
              Visible := false;
            end;

          'Button4':
            begin
              MenuShow(SM_Playlist);
            end;
        end;
      end;

    SM_Playlist_Load:
      begin
        case Self.InteractionName of
          'Button1': // delete the opened playlist
            begin
              MenuShow(SM_Playlist_Del);
            end;
          'Button4':
            begin
              // load playlist
              UGraphic.ScreenSong.SetSubselection(SelectValue3, sfPlaylist);
              Visible := false;
            end;
          'Button5': // sing all songs of the playlist one after another
            begin
              USongQueue.SongQueue.LoadPlaylist(SelectValue3);
              Self.Visible := false;
              if USongQueue.SongQueue.IsAvailable() then
                Self.FadeTo(USongQueue.SongQueue.GetNextScreen());
            end;
          'Button6':
            MenuShow(SM_Main);
        end;
      end;

    SM_Playlist_Del:
      begin
        Visible := false;
        case Self.InteractionName of
          'Button1':
            begin
              // delete
              PlayListMan.DelPlaylist(PlaylistMan.CurPlayList);
              Visible := false;
            end;

          'Button4':
            begin
              MenuShow(SM_Playlist_Load);
            end;
        end;
      end;

    SM_Party_Main:
      begin
        case Self.InteractionName of
          'Button1':
            begin
              // start singing
              Party.CallAfterSongSelect;
              Visible := false;
            end;

          'Button4':
            begin
              // joker
              MenuShow(SM_Party_Joker);
            end;
        end;
      end;

    SM_Party_Free_Main:
    begin
      case Self.InteractionName of
        'Button1':
          begin
            // start singing
            Party.CallAfterSongSelect;
            Visible := false;
          end;
      end;
    end;

    SM_Party_Joker:
      begin
        Visible := false;
        case Self.InteractionName of
          'Button1': UGraphic.ScreenSong.ParseInput(SDLK_1, 0, true);
          'Button2': UGraphic.ScreenSong.ParseInput(SDLK_2, 0, true);
          'Button3': UGraphic.ScreenSong.ParseInput(SDLK_3, 0, true);
          'Button4':
            begin
              // cancel... (go back to old menu)
              MenuShow(SM_Party_Main);
            end;
        end;
      end;

    SM_Refresh_Scores:
      begin
        case Self.InteractionName of
          'Button4':
            begin
              // Refresh Scores
              Visible := false;
              ScreenPopupScoreDownload.ShowPopup(SelectValue1, SelectValue2, SelectValue3);
            end;
          'Button5':
            Self.MenuShow(SM_Main);
        end;
      end;
  end;
end;

end.
