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


unit UScreenPopup;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  sdl2,
  SysUtils,
  UDataBase,
  UDLLManager,
  ULog,
  UMenu,
  UMenuButton,
  UMusic,
  md5,
  USkins,
  USongs,
  UScreenSong,
  UNote,
  UFiles,
  UTexture,
  UThemes,
  UUpdater,
  UWebSDK;

type
  TPopupCheckHandler = procedure(Value: boolean; Data: Pointer);

  TScreenPopupCheck = class(TMenu)
    private
      fHandler: TPopupCheckHandler;
      fHandlerData: Pointer;

    public
      Visible: boolean; // whether the menu should be drawn

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure ShowPopup(const Msg: UTF8String; Handler: TPopupCheckHandler;
          HandlerData: Pointer; DefaultValue: boolean = false);
  end;

type
  TPopupInsertUserHandler = procedure(Value: boolean; Data: Pointer);

  TScreenPopupInsertUser = class(TMenu)
    private
      fHandler: TPopupInsertUserHandler;
      fHandlerData: Pointer;

    public
      Visible: boolean; // whether the menu should be drawn
      Username: UTF8String;
      Password: UTF8String;
      InteractionTmp: integer;

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure ShowPopup(const Title: UTF8String; Msg: UTF8String; Handler: TPopupInsertUserHandler;
          HandlerData: Pointer);
  end;

type
  TPopupSendScoreHandler = procedure(Value: integer; Data: Pointer);

  TScreenPopupSendScore = class(TMenu)
    private
      fHandler: TPopupSendScoreHandler;
      fHandlerData: Pointer;

      procedure UpdateUsernames;
      procedure UpdateLogin;

    public
      Visible: boolean; // whether the menu should be drawn
      IWebsite:      array of UTF8String;
      IUsername:     array of UTF8String;
      IPlayersPlay:  array of UTF8String;
      Password: UTF8String;
      Username: UTF8String;

      SelectValueP: integer;
      SelectValueW: integer;
      SelectValueU: integer;

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure ShowPopup(const Title: UTF8String; Handler: TPopupSendScoreHandler;
          HandlerData: Pointer);
  end;

type
  TScreenPopup = class(TMenu)
    {
    private
      CurMenu: byte; //Num of the cur. Shown Menu
    }
    public
      Visible: boolean; //Whether the Menu should be Drawn

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnHide; override;
      procedure ShowPopup(const Msg: UTF8String);
  end;

  TScreenPopupError = class(TScreenPopup);

  TScreenPopupInfo = class(TScreenPopup)
    public
      constructor Create; override;
  end;

type
  { Base of the popups with progress bars }
  TScreenPopupProgress = class(TMenu)
    private
      Texture_ProgressBar: TTexture;
    protected
      procedure DrawProgress(const Bar: TThemeStatic; Current: integer; Total: integer);
    public
      constructor Create(); override;
  end;

  { Downloads the installer of the last version, runs it and closes the game }
  TScreenPopupUpdate = class(TScreenPopupProgress)
    private
      Download: TInstallerDownload;
      Progress: TThemeStatic;
    public
      Visible: boolean;
      constructor Create(); override;
      destructor Destroy(); override;
      function Draw(): boolean; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure ShowPopup();
  end;

  TScreenPopupScoreDownload = class(TScreenPopupProgress)
    private
      ProgressSong: TThemeStatic;
      ProgressWeb: TThemeStatic;
    public
      Visible: boolean; // whether the menu should be drawn
      Actual_Song: integer;
      Actual_Web: integer;
      Index_Song: integer;
      Num_Songs: integer;
      Num_Webs: integer;
      CountSongsUpdate: integer;

      OpScoreFile: boolean;
      ScoreFile: TextFile;

      Download_Phase: integer;

      Text_SongSituation: UTF8String;
      Text_WebSituation: UTF8String;

      List_MD5Song: string;
      Receive_List: array[0..2] of string;
      Actual_Level: integer;
      Position_Receive_List: array[0..2] of integer;

      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure ShowPopup(optmode: integer; optsong: integer; optweb: integer);
      function Draw: boolean; override;
      procedure ReadMD5FileSong();
      procedure ReceiveListScore();
      procedure SaveScoreSong();
      procedure FileSaveScoreSong();
      procedure LogSongUpdate(Artist, Title, WebName: UTF8String);
      procedure OpenFile();
  end;

implementation

uses
  dglOpenGL,
  UGraphic,
  UMain,
  UIni,
  ULanguage,
  UParty,
  USong,
  UPlaylist,
  UDisplay,
  UPlatform,
  UPathUtils,
  UUnicodeUtils;

{ TScreenPopupCheck }

function TScreenPopupCheck.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  Value: boolean;
begin
  Result := true;
  Value := false;
  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE :
        begin
          Value := false;
          Visible := false;
          Result := false;
        end;

      SDLK_RETURN:
        begin
          Value := Self.IsSelected('ButtonYes');
          Visible := false;
          Result := false;
        end;

      SDLK_DOWN:  InteractNext;
      SDLK_UP:    InteractPrev;

      SDLK_RIGHT: InteractNext;
      SDLK_LEFT:  InteractPrev;
    end;
  end;

  if (not Result) then
  begin
    if (@fHandler <> nil) then
      fHandler(Value, fHandlerData);
  end;
end;

constructor TScreenPopupCheck.Create;
begin
  inherited Create;

  fHandler := nil;
  fHandlerData := nil;

  Self.LoadScreen('CheckPopup');
end;

procedure TScreenPopupCheck.ShowPopup(const Msg: UTF8String; Handler: TPopupCheckHandler;
    HandlerData: Pointer; DefaultValue: boolean);
begin
  if (DefaultValue) then
    Self.InteractionName := 'ButtonYes'
  else
    Self.InteractionName := 'ButtonNo';
  Visible := true;  //Set Visible
  fHandler := Handler;
  fHandlerData := HandlerData;

  Self.TextByName('TextMessage').Text := Language.Translate(Msg);
  Self.ButtonByName('ButtonYes').Text[0].Text := Language.Translate('SONG_MENU_YES');
  Self.ButtonByName('ButtonNo').Text[0].Text := Language.Translate('SONG_MENU_NO');

  Background.OnShow
end;

{ TScreenPopupInsertUser }

function TScreenPopupInsertUser.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  Value: boolean;
begin
  Result := true;
  Value := false;
  if (PressedDown) then
  begin // Key Down
    // check normal keys
    if (IsPrintableChar(CharCode)) then
    begin
      if Self.IsSelected('ButtonUsername') then
      begin
        Username := Username + UCS4ToUTF8String(CharCode);
        Self.ButtonByName('ButtonUsername').Text[0].Text := Username;
      end
      else if Self.IsSelected('ButtonPassword') then
      begin
        Password := Password + UCS4ToUTF8String(CharCode);
        with Self.ButtonByName('ButtonPassword').Text[0] do
          Text := Text + '*';
      end;
    end;

    // check special keys
    case PressedKey of
      SDLK_ESCAPE:
        begin
          Value := false;
          Visible := false;
          Result := false;
        end;

      SDLK_BACKSPACE :
        begin
          if Self.IsSelected('ButtonUsername') then
          begin
            Self.ButtonByName('ButtonUsername').Text[0].DeleteLastLetter;
            Username := Self.ButtonByName('ButtonUsername').Text[0].Text;
          end
          else if Self.IsSelected('ButtonPassword') then
          begin
            Self.ButtonByName('ButtonPassword').Text[0].DeleteLastLetter;
            Password := UTF8Copy(Password, 1, Length(Self.ButtonByName('ButtonPassword').Text[0].Text)); //an asterisk for each letter
          end;
        end;

      SDLK_RETURN:
        begin
          InteractionTmp := Interaction;

          Value := not Self.IsSelected('ButtonCancel');
          if Value then
            Self.InteractionName := 'ButtonAdd'
          else
            Visible := false;

          Result := false;
        end;

      SDLK_TAB:   InteractNext;

      SDLK_DOWN:  InteractNext;
      SDLK_UP:    InteractPrev;

      SDLK_RIGHT: InteractNext;
      SDLK_LEFT:  InteractPrev;
    end;
  end;

  if (not Result) then
  begin
    if (@fHandler <> nil) then
      fHandler(Value, fHandlerData);
  end;
end;

constructor TScreenPopupInsertUser.Create;
begin
  inherited Create;

  fHandler := nil;
  fHandlerData := nil;

  Self.LoadScreen('InsertUserPopup');
  Self.ButtonByName('ButtonUsername').Text[0].Writable := true;
  Self.ButtonByName('ButtonPassword').Text[0].Writable := true;
end;

procedure TScreenPopupInsertUser.ShowPopup(const Title: UTF8String; Msg: UTF8String; Handler: TPopupInsertUserHandler;
    HandlerData: Pointer);
begin

  Visible := true;  //Set Visible
  fHandler := Handler;
  fHandlerData := HandlerData;

  Self.TextByName('Text1').Text := Title;
  Self.TextByName('TextMessage').Text := Language.Translate(Msg);

  Password := '';
  Username := '';

  Self.ButtonByName('ButtonUsername').Text[0].Text := '';
  Self.ButtonByName('ButtonPassword').Text[0].Text := '';
  Self.ButtonByName('ButtonAdd').Text[0].Text := Language.Translate('MSG_INSERT_USER_ADD');
  Self.ButtonByName('ButtonCancel').Text[0].Text := Language.Translate('MSG_INSERT_USER_CANCEL');

  Self.InteractionName := 'ButtonUsername';

  Background.OnShow
end;

{ TScreenPopupSendScore }

function TScreenPopupSendScore.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
var
  Value: integer;
begin
  Result := true;
  Value := 0;
  if (PressedDown) then
  begin // Key Down
    // check normal keys
    if (IsPrintableChar(CharCode)) then
    begin
      if Self.IsSelected('ButtonUsername') then
      begin
        Username := Username + UCS4ToUTF8String(CharCode);
        Self.ButtonByName('ButtonUsername').Text[0].Text := Username;
      end
      else if Self.IsSelected('ButtonPassword') then
      begin
        Password := Password + UCS4ToUTF8String(CharCode);
        with Self.ButtonByName('ButtonPassword').Text[0] do
          Text := Text + '*';
      end;
    end;

    // check special keys
    case PressedKey of
      SDLK_ESCAPE:
        begin
          Value := 0;
          Visible := false;
          Result := false;
        end;

      SDLK_BACKSPACE:
        begin
          if Self.IsSelected('ButtonUsername') then
          begin
            Self.ButtonByName('ButtonUsername').Text[0].DeleteLastLetter;
            Username := Self.ButtonByName('ButtonUsername').Text[0].Text;
          end
          else if Self.IsSelected('ButtonPassword') then
          begin
            Self.ButtonByName('ButtonPassword').Text[0].DeleteLastLetter;
            Password := UTF8Copy(Password, 1, Length(Self.ButtonByName('ButtonPassword').Text[0].Text)); //an asterisk for each letter
          end
          else
          begin
            Value := 0;
            Visible := false;
            Result := false;
          end;
        end;

      SDLK_RETURN:
        begin
          if Self.IsSelected('ButtonSend') then
            Value := 1
          else if Self.IsSelected('ButtonSave') then
            Value := 2;

          if Value <> 0 then
            Visible := false;

          Result := false;
        end;

      SDLK_DOWN: InteractNext;
      SDLK_UP:   InteractPrev;

      SDLK_TAB:  InteractNext;

      SDLK_RIGHT,
      SDLK_LEFT:
        if Self.ChangeSelect(PressedKey = SDLK_RIGHT) then
        begin
          if Self.IsSelected('SelectWebsite') then
            Self.UpdateUsernames();

          Self.UpdateLogin();
        end;
    end;
  end;

  if (not Result) then
  begin
    if (@fHandler <> nil) then
      fHandler(Value, fHandlerData);
  end;

end;

{ Show the users of the selected website and the option to write other one }
procedure TScreenPopupSendScore.UpdateUsernames;
var
  I: integer;
  OtherUser: boolean;
begin
  OtherUser := SelectValueU = High(IUsername); //keep it when the website changes
  SetLength(IUsername, Length(DataBase.NetworkUser[SelectValueW].UserList) + 1);
  for I := 0 to High(IUsername) - 1 do
    IUsername[I] := DataBase.NetworkUser[SelectValueW].UserList[I].Username;

  IUsername[High(IUsername)] := Language.Translate('SCORE_SEND_OTHER_USER');
  if OtherUser then
    SelectValueU := High(IUsername)
  else
    SelectValueU := 0;

  Self.BindSelect('SelectUsername', SelectValueU, IUsername);
end;

{ The username and the password only can be written with the option of other user }
procedure TScreenPopupSendScore.UpdateLogin;

  procedure EnableButton(Button: TButton);
  begin
    Button.Selectable := SelectValueU = High(IUsername);
    if Button.Selectable then
    begin
      Button.Text[1].ColR := Button.SelectColR;
      Button.Text[1].ColG := Button.SelectColG;
      Button.Text[1].ColB := Button.SelectColB;
    end
    else
    begin
      Button.Text[1].ColR := Button.DeselectColR;
      Button.Text[1].ColG := Button.DeselectColG;
      Button.Text[1].ColB := Button.DeselectColB;
    end;
  end;

begin
  EnableButton(Self.ButtonByName('ButtonUsername'));
  EnableButton(Self.ButtonByName('ButtonPassword'));
end;

constructor TScreenPopupSendScore.Create;
var
  I: integer;
begin
  inherited Create;

  fHandler := nil;
  fHandlerData := nil;
  SelectValueP := 0;
  SelectValueW := 0;
  SelectValueU := 0;

  Self.LoadScreen('SendScorePopup');
  SetLength(IWebsite, Length(DataBase.NetworkUser));
  for I := 0 to High(IWebsite) do
    IWebsite[I] := DataBase.NetworkUser[I].Website;

  Self.BindSelect('SelectWebsite', SelectValueW, IWebsite);
end;

procedure TScreenPopupSendScore.ShowPopup(const Title: UTF8String; Handler: TPopupSendScoreHandler;
    HandlerData: Pointer);
var
  I: integer;
begin

  Visible := true;  //Set Visible
  fHandler := Handler;
  fHandlerData := HandlerData;
  Password := '';
  Username := '';

  SelectValueP := 0;
  SelectValueW := 0;
  SelectValueU := 0;

  Self.TextByName('Text1').Text := Language.Translate(Title);
  Self.ButtonByName('ButtonUsername').Text[0].Text := '';
  Self.ButtonByName('ButtonPassword').Text[0].Text := '';
  Self.ButtonByName('ButtonSend').Text[0].Text := Language.Translate('SCORE_SEND');
  Self.ButtonByName('ButtonSave').Text[0].Text := Language.Translate('SCORE_SAVE');

  SetLength(IPlayersPlay, PlayersPlay);
  for I := 0 to High(IPlayersPlay) do
    IPlayersPlay[I] := Ini.Name[I];

  Self.BindSelect('SelectPlayer', SelectValueP, IPlayersPlay);
  Self.BindSelect('SelectWebsite', SelectValueW, IWebsite);
  SetLength(IUsername, 0); //to start with the first user
  Self.UpdateUsernames();
  Self.UpdateLogin();

  Self.InteractionName := 'SelectPlayer';

  Background.OnShow
end;

{ TScreenPopupProgress }

constructor TScreenPopupProgress.Create();
begin
  inherited Create();
  Self.Texture_ProgressBar := Texture.LoadTexture(Skin.GetTextureFileName('ProgressBar'));
end;

procedure TScreenPopupProgress.DrawProgress(const Bar: TThemeStatic; Current: integer; Total: integer);
var
  Width: real;
begin
  if Current <= 0 then
    Exit;

  Width := Bar.W * Current / Total;
  glColor4f(Bar.ColR, Bar.ColG, Bar.ColB, 1); //Set Color

  glEnable(GL_TEXTURE_2D);
  glEnable(GL_BLEND);

  glBindTexture(GL_TEXTURE_2D, Texture_ProgressBar.TexNum);

  glBegin(GL_QUADS);
    glTexCoord2f(0, 0);
    glVertex2f(Bar.X, Bar.Y);
    glTexCoord2f(Width / 8, 0);
    glVertex2f(Bar.X + Width, Bar.Y);
    glTexCoord2f(Width / 8, 1);
    glVertex2f(Bar.X + Width, Bar.Y + Bar.H);
    glTexCoord2f(0, 1);
    glVertex2f(Bar.X, Bar.Y + Bar.H);
  glEnd;

  glDisable(GL_TEXTURE_2D);
  glDisable(GL_BLEND);
  glColor4f(1, 0, 0, 1);
end;

{ TScreenPopupUpdate }

constructor TScreenPopupUpdate.Create();
begin
  inherited Create();
  Self.LoadScreen('UpdatePopup');
  UThemes.Theme.ThemeLoadStatic(Self.Progress, 'UpdatePopupProgress');
end;

destructor TScreenPopupUpdate.Destroy();
begin
  if Assigned(Self.Download) then
  begin
    Self.Download.Terminate();
    Self.Download.Free(); //it waits for the thread
  end;
  inherited Destroy();
end;

function TScreenPopupUpdate.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if PressedDown then
    case PressedKey of
      SDLK_ESCAPE, SDLK_BACKSPACE, SDLK_RETURN: //the only button is to cancel
      begin
        Self.Download.Terminate();
        Self.Visible := false;
        Result := false;
      end;
    end;
end;

procedure TScreenPopupUpdate.ShowPopup();
begin
  if Assigned(Self.Download) then //cancelled before
  begin
    Self.Download.Terminate();
    FreeAndNil(Self.Download);
  end;
  Self.Download := UUpdater.TInstallerDownload.Create();
  Self.InteractionName := 'ButtonClose';
  Self.Visible := true;
  Self.Background.OnShow();
end;

function TScreenPopupUpdate.Draw(): boolean;
const
  MEGABYTE = 1024 * 1024;
begin
  Self.TextByName('TextProgress').Text := Format(
    '%d / %d MB',
    [Self.Download.GetBytesRead() div MEGABYTE, UUpdater.TUpdater.InstallerSize div MEGABYTE]
  );
  Result := inherited Draw();
  Self.DrawProgress(Self.Progress, Self.Download.GetBytesRead() div 1024, UUpdater.TUpdater.InstallerSize div 1024);
  if Self.Download.Finished then
  begin
    Self.Visible := false;
    if Self.Download.GetError() <> '' then
    begin
      ULog.Log.LogError('Could not download the update: '+Self.Download.GetError(), 'TScreenPopupUpdate.Draw');
      UGraphic.ScreenPopupError.ShowPopup(Language.Translate('ERROR_UPDATE_DOWNLOAD'));
    end
    else if UPlatform.Platform().RunInstaller(Self.Download.GetInstaller(), UIni.LanguageIso[UIni.Ini.Language]) then
    begin //exit without asking, the installer needs the game closed
      UDisplay.Display.NextScreenWithCheck := nil;
      UDisplay.Display.CheckOK := true;
    end
    else
      ULog.Log.LogWarn('The installer was not executed', 'TScreenPopupUpdate.Draw');
  end;
end;

{ TScreenPopupScoreDownload }

function TScreenPopupScoreDownload.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE :
        begin
          Visible := false;
          Result := false;
        end;

      SDLK_RETURN:
        begin
          if Self.IsSelected('ButtonClose') then
          begin
            Visible := false;
            Result := false;
          end;
        end;

      SDLK_DOWN:  Interaction := -1;
      SDLK_UP:    Interaction := -1;

      SDLK_RIGHT: InteractNext;
      SDLK_LEFT:  InteractPrev;
    end;
  end;

end;

constructor TScreenPopupScoreDownload.Create;
begin
  inherited Create;

  Self.LoadScreen('ScoreDownloadPopup');
  UThemes.Theme.ThemeLoadStatic(Self.ProgressSong, 'ScoreDownloadPopupProgressSong');
  UThemes.Theme.ThemeLoadStatic(Self.ProgressWeb, 'ScoreDownloadPopupProgressWeb');
end;

procedure TScreenPopupScoreDownload.LogSongUpdate(Artist, Title, WebName: UTF8String);
var
  UpdateFile: TextFile;
begin
  AssignFile(UpdateFile, WebScoresPath.Append(WebName + ' [Song Update].txt').ToNative);

  if FileExists(WebScoresPath.Append(WebName + ' [Song Update].txt').ToNative) then
    Append(UpdateFile)
  else
    Rewrite(UpdateFile);

  WriteLn(UpdateFile, Artist + ' - ' + Title);

  Flush(UpdateFile);
  Close(UpdateFile);
end;

procedure TScreenPopupScoreDownload.SaveScoreSong();
var
  String_Text, User_Score, Max_Score, Media_Score: string;
  J, Update: integer;
  DeleteSongLevel: array [0..2] of boolean;
begin
  DeleteSongLevel[0] := false;
  DeleteSongLevel[1] := false;
  DeleteSongLevel[2] := false;
  if not(CatSongs.Song[Index_Song].Main) then
  begin
    Actual_Song := Actual_Song + 1;
    Text_SongSituation := Language.Translate('SCORE_DOWNLOAD_SONG') + ' ' + IntToStr(Actual_Song) + '/' + IntToStr(Num_Songs);
    Text_WebSituation := IntToStr(Actual_Web) + '/' + IntToStr(Num_Webs);

    for J := 0 to High(Receive_List) do //for each difficulty level with online scores
    begin

      if (Position_Receive_List[J] <= Length(Receive_List[J])) then
      begin

        String_Text := '';

        while (Receive_List[J][Position_Receive_List[J]] <> #10) and (Position_Receive_List[J] <= Length(Receive_List[J])) do
        begin
          String_Text := String_Text + Receive_List[J][Position_Receive_List[J]];
          if((Position_Receive_List[J] < Length(Receive_List[J]))) then
          begin
            Position_Receive_List[J] := Position_Receive_List[J] + 1;
          end
          else
          begin
            Break;
          end;
        end;

        // E -> Error song no exist in web
        if (String_Text <> 'ERROR') then
        begin
          DeleteSongLevel[J] := false;

          DataBase.AddSong(CatSongs.Song[Index_Song]);

          Max_Score := Copy(String_Text, 0, 5);
          Media_Score := Copy(String_Text, 6, 5);
          User_Score := Copy(String_Text, 11, Length(String_Text) - 10);

          DataBase.AddMax_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID, StrToInt(Max_Score), J);
          DataBase.AddMedia_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID, StrToInt(Media_Score), J);
          DataBase.AddUser_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID, User_Score, J);
        end
        else
          DeleteSongLevel[J] := true;

        Position_Receive_List[J] := Position_Receive_List[J] + 1;
      end;
    end;

    if (DeleteSongLevel[0]) and (DeleteSongLevel[1]) and (DeleteSongLevel[2]) then
    begin
      Update := DataBase.Delete_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID);

      if (Update <> 0) then
      begin
        LogSongUpdate(CatSongs.Song[Index_Song].Artist, CatSongs.Song[Index_Song].Title, DllMan.Websites[Actual_Web - 1].Name);
        CountSongsUpdate := CountSongsUpdate + 1;
      end;
    end;

  end;

  if Self.Index_Song = UGraphic.ScreenSong.Interaction then
    UGraphic.ScreenSong.SetScores();

  Index_Song := Index_Song + 1;

end;

procedure TScreenPopupScoreDownload.FileSaveScoreSong();
var
  String_Text, User_Score, Max_Score, Media_Score, MD5_Song: string;
  Level: byte;
  Update: integer;
  SongExist: boolean;
begin

  if not(CatSongs.Song[Index_Song].Main) then
  begin
    Actual_Song := Actual_Song + 1;
    Text_SongSituation := Language.Translate('SCORE_DOWNLOAD_SONG') + ' ' + IntToStr(Actual_Song) + '/' + IntToStr(Num_Songs);
    Text_WebSituation := IntToStr(Actual_Web) + '/' + IntToStr(Num_Webs);

    SongExist := false;

    while not (EOF(ScoreFile)) do
    begin
      ReadLn(ScoreFile, String_Text);

      MD5_Song := Copy(String_Text, 0, 32);

      if (CatSongs.Song[Index_Song].MD5 = MD5_Song) then
      begin
        SongExist := true;
        DataBase.AddSong(CatSongs.Song[Index_Song]);

        Level := StrToInt(Copy(String_Text, 33, 1)) - 1;
        Max_Score := Copy(String_Text, 34, 5);
        Media_Score := Copy(String_Text, 39, 5);
        User_Score := Copy(String_Text, 44, Length(String_Text) - 43);

        DataBase.AddMax_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID, StrToInt(Max_Score), Level);
        DataBase.AddMedia_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID, StrToInt(Media_Score), Level);
        DataBase.AddUser_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID, User_Score, Level);
      end;
    end;

    if not(SongExist) then
    begin
      Update := DataBase.Delete_Score(CatSongs.Song[Index_Song], DllMan.Websites[Actual_Web - 1].ID);

      if (Update <> 0) then
      begin
        LogSongUpdate(CatSongs.Song[Index_Song].Artist, CatSongs.Song[Index_Song].Title, DllMan.Websites[Actual_Web - 1].Name);
        CountSongsUpdate := CountSongsUpdate + 1;
      end;
    end;

    Reset(ScoreFile);
  end;

  if Self.Index_Song = UGraphic.ScreenSong.Interaction then
    UGraphic.ScreenSong.SetScores();

  Index_Song := Index_Song + 1;

end;

procedure TScreenPopupScoreDownload.ReadMD5FileSong();
var
  I: integer;
begin

  if (Num_Songs = 1) then
  begin
    Index_Song := ScreenSong.Interaction;
    List_MD5Song := CatSongs.Song[ScreenSong.Interaction].MD5;
  end
  else
  begin
    for I := 0 to High(CatSongs.Song) do
    begin
      if not (CatSongs.Song[I].Main) then
        List_MD5Song := List_MD5Song + CatSongs.Song[I].MD5;
    end;
  end;

  ScreenPopupScoreDownload.Download_Phase := 1;
end;

procedure TScreenPopupScoreDownload.ReceiveListScore();
begin

  Text_WebSituation := IntToStr(Actual_Web) + '/' + IntToStr(Num_Webs);
  Text_SongSituation := Language.Translate('SCORE_DOWNLOAD_RECEIVE_LIST');

  Receive_List[Actual_Level] := DllMan.WebsiteDownloadScore(widestring(List_MD5Song), Actual_Level + 1);

  if (Receive_List[Actual_Level] = '0') then
  begin
    ScreenPopupError.ShowPopup(Format(Language.Translate('SONG_MENU_REFRESH_SCORES_ERROR_CONNECTION'), [UTF8Encode(DllMan.Websites[Actual_Web -1].Name)]));
    Text_SongSituation := Language.Translate('WEBSITE_NO_CONNECTION');
    Actual_Song := Num_Songs;
    Actual_Level := 2;

    if (Num_Webs = 1) then
      Visible := false
  end;

  Actual_Level := Actual_Level + 1;

end;

procedure TScreenPopupScoreDownload.OpenFile;
var
  Filename: string;
begin

  Filename := WebScoresPath.Append(DataBase.NetworkUser[Actual_Web - 1].Website + ' [Download Scores].txt').ToNative;

  if (FileExists(Filename)) then
  begin
    AssignFile(ScoreFile, Filename);
    Reset(ScoreFile);
  end
  else
  begin
    ScreenPopupError.ShowPopup(Format(Language.Translate('SONG_MENU_REFRESH_SCORES_ERROR_FILE'), [UTF8Encode(DllMan.Websites[Actual_Web -1].Name)]));

    Actual_Song := Num_Songs;
    Actual_Level := 2;

    if (Num_Webs = 1) then
      Visible := false
  end;

end;

function TScreenPopupScoreDownload.Draw: boolean;
var
  I: integer;
begin
  Self.TextByName('TextSong').Text := Text_SongSituation;
  Self.TextByName('TextWeb').Text := Text_WebSituation;
  inherited Draw;

  Self.DrawProgress(Self.ProgressSong, Actual_Song, Num_Songs);
  if (Num_Webs > 1) then
    Self.DrawProgress(Self.ProgressWeb, Actual_Song + (Actual_Web - 1) * Num_Songs, Num_Songs * Num_Webs);

  if (Download_Phase = 0) then
  begin

    if (OpScoreFile) then
    begin
      OpenFile;
      Download_Phase := 1;
    end
    else
      ReadMD5FileSong();

  end
  else
  begin
    // ONLINE DOWNLOAD SCORE
    if not (OpScoreFile) then
    begin
      if (Download_Phase = 1) then
      begin
        if (Actual_Level <= 2) then
        begin
          DLLMan.LoadWebsite(Actual_Web - 1);
          ReceiveListScore();
        end
        else
          Download_Phase := 2;
      end
      else
      begin
        if (Actual_Song < Num_Songs) then
        begin
          SaveScoreSong();
        end
        else
        begin
          if ((Actual_Web < Num_Webs) and (Num_Webs > 1)) then
          begin
            for I:= 0 to 2 do
            begin
              Receive_List[I] := '';
              Position_Receive_List[I] := 1;
            end;

            Download_Phase := 1;
            Actual_Song := 0;
            Index_Song := 0;
            Actual_Level := 0;
            Actual_Web := Actual_Web + 1;
          end
          else
          begin
            Self.ButtonByName('ButtonClose').Text[0].Text := Language.Translate('SCORE_DOWNLOAD_OK');
            if (CountSongsUpdate > 0) then
            begin
              Visible := false;
              ScreenPopupInfo.ShowPopup(Format(Language.Translate('SCORE_DOWNLOAD_SONG_UPDATE'), [CountSongsUpdate]));
            end
            else
              Self.InteractionName := 'ButtonClose';
          end;
        end;
      end;
    end
    else
    begin
      // FILE DOWNLOAD
      if (Actual_Song < Num_Songs) then
      begin
        FileSaveScoreSong();
      end
      else
      begin
        if ((Actual_Web < Num_Webs) and (Num_Webs > 1)) then
        begin
          //Download_Phase := 1;
          Actual_Song := 0;
          Index_Song := 0;
          Actual_Level := 0;
          Actual_Web := Actual_Web + 1;
          OpenFile;
        end
        else
        begin
          Self.ButtonByName('ButtonClose').Text[0].Text := Language.Translate('SCORE_DOWNLOAD_OK');

          if (CountSongsUpdate > 0) then
          begin
            Visible := false;
            ScreenPopupInfo.ShowPopup(Format(Language.Translate('SCORE_DOWNLOAD_SONG_UPDATE'), [CountSongsUpdate]));
          end
          else
            Self.InteractionName := 'ButtonClose';
        end;

      end;
    end;
  end;

  Result := true;

end;

procedure TScreenPopupScoreDownload.ShowPopup(optmode: integer; optsong: integer; optweb: integer);
var
  I: integer;
begin
  Background.OnShow;

  //reset vars
  Actual_Song := 0;
  Actual_Web := 1;
  Actual_Level := 0;
  Index_Song := 0;
  Download_Phase := 0;
  List_MD5Song := '';
  OpScoreFile := false;
  CountSongsUpdate := 0;

  if (optmode = 1) then
    OpScoreFile := true;

  for I:= 0 to 2 do
  begin
    Receive_List[I] := '';
    Position_Receive_List[I] := 1;
  end;

  Text_SongSituation := Language.Translate('SCORE_DOWNLOAD_CREATE_LIST');
  Text_WebSituation := '';

  if (optsong = 0) then
    Num_Songs := 1
  else
    Num_Songs := Songs.SongList.Count;

  if (optweb = 0) then
    Num_Webs := High(DataBase.NetworkUser) + 1
  else
  begin
    Num_Webs := 1;
    Actual_Web := optweb;
  end;

  //second progress bar
  Self.TextByName('TextWeb').Visible := Num_Webs > 1;
  Self.StaticByName('Static3').Visible := Num_Webs > 1;

  Visible := true;  //Set Visible
  Self.ButtonByName('ButtonClose').Text[0].Text := Language.Translate('SCORE_DOWNLOAD_CANCEL');

  Interaction := -1;

end;

{ TScreenPopup }

function TScreenPopup.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down

    case PressedKey of
      SDLK_Q:
        begin
          Result := false;
        end;

      SDLK_ESCAPE,
      SDLK_BACKSPACE :
        begin
          Visible := false;
          Result := false;
        end;

      SDLK_RETURN:
        begin
          Visible := false;
          Result := false;
        end;

      SDLK_DOWN:    InteractNext;
      SDLK_UP:      InteractPrev;

      SDLK_RIGHT: InteractNext;
      SDLK_LEFT: InteractPrev;
    end;
  end;
end;

constructor TScreenPopup.Create;
begin
  inherited Create;

  Self.LoadScreen('ErrorPopup');
end;

procedure TScreenPopup.OnHide;
begin
end;

procedure TScreenPopup.ShowPopup(const Msg: UTF8String);
begin
  Interaction := 0; //Reset Interaction
  Visible := true;  //Set Visible
  Background.OnShow;

  Self.TextByName('TextMessage').Text := Msg;
  Self.ButtonByName('ButtonOK').Text[0].Text := 'OK';
end;

{ TScreenPopupInfo }

constructor TScreenPopupInfo.Create;
begin
  inherited;
  Self.TextByName('Text1').Text := Language.Translate('MSG_INFO_TITLE');
end;

end.
