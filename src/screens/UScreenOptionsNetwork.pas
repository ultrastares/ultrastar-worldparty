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


unit UScreenOptionsNetwork;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  sdl2,
  //curlobj,
  UMenu,
  UDataBase,
  UDisplay,
  UDLLManager,
  UWebSDK,
  ULog,
  UMusic,
  UFiles,
  UIni;

type
  TScreenOptionsNetwork = class(TMenu)
    CurrentUserIndex: integer;
    CurrentWebsiteIndex: integer;
    CurrentUserSendNameIndex: integer;
    CurrentUserModeIndex: integer;
    CurrentUserPlayerIndex: integer;
    CurrentUserScoreEasyIndex: integer;
    CurrentUserScoreMediumIndex: integer;
    CurrentUserScoreHardIndex: integer;
    IWebsite:  array of UTF8String;
    IUsername: array of UTF8String;

    NewUser_Username: UTF8String;
    EncryptPassword: UTF8String;

    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      procedure OnShow; override;
      procedure UpdateUsernameList(ResetIndex: boolean);
      procedure UpdateUsernameSettings;
      procedure UpdateSettings;
      procedure DeleteUser;
      procedure ShowElements(HasUsers: boolean);
      procedure ChangeScore(Increase: boolean);
      procedure ShowInsertUser;
      procedure ShowDeleteUser;
  end;

implementation

uses
  lazutf8,
  Math,
  StrUtils,
  SysUtils,
  UGraphic,
  ULanguage,
  UMenuSelectSlide,
  UScreenPopup,
  UUnicodeUtils;

var
  Receive_String: widestring;

// My   *silly*   write function just counts the number of "<" characters.
// Your *serious* write function will probably want to do something else...
function MyWriteFunction (IncomingData: pChar; ItemSize, ItemCount:LongWord; UserData:pointer):LongWord; cdecl;
var I:LongInt;
begin
  Result:= ( ItemSize * ItemCount );
  for I:=0 to Result-1 do
    Receive_String := Receive_String + widechar(IncomingData[I]);
end;

procedure OnDeleteUser(Value: boolean; Data: Pointer);
begin
  if (Value) then
  begin
    DataBase.UpdateUsers;
    ScreenOptionsNetwork.DeleteUser;
  end;
end;

procedure SaveNewUser(Value: boolean; Data: Pointer);
var
  I: integer;
begin
  if (Value) then
  begin
    DataBase.NewUser(ScreenOptionsNetwork.SelectByName('SelectWebsite').TextOpt[0].Text, ScreenOptionsNetwork.NewUser_Username, ScreenOptionsNetwork.EncryptPassword);
    ScreenPopupInsertUser.Visible := false;

    DataBase.ReadUsers;

    for I := 0 to High(DataBase.NetworkUser[ScreenOptionsNetwork.CurrentWebsiteIndex].UserList) do
    begin
      if (DataBase.NetworkUser[ScreenOptionsNetwork.CurrentWebsiteIndex].UserList[I].Username = ScreenOptionsNetwork.NewUser_Username) then
        ScreenOptionsNetwork.CurrentUserIndex := I;
    end;

    ScreenOptionsNetwork.UpdateUsernameList(false);
  end;
end;

procedure OnNewUser(Value: boolean; Data: Pointer);
var
  ExistUser, CorrectLogin: boolean;
  I: integer;
  NewUser_Password: UTF8String;
  LoginInfo: TLoginInfo;
  LoginStatus: byte;
begin
  DataBase.UpdateUsers;

  ExistUser := false;
  ScreenOptionsNetwork.NewUser_Username := ScreenPopupInsertUser.Username;
  NewUser_Password := ScreenPopupInsertUser.Password;

  if (Value) then
  begin

    if (ScreenOptionsNetwork.NewUser_Username = '') or (NewUser_Password = '') then
    begin
      ScreenPopupInsertUser.TextByName('TextMessage').Text := Language.Translate('WEBSITE_BLANK_LOGIN');
      ScreenPopupInsertUser.Interaction := ScreenPopupInsertUser.InteractionTmp;
    end
    else
    begin

      for I := 0 to High(DataBase.NetworkUser[ScreenOptionsNetwork.CurrentWebsiteIndex].UserList) do
      begin
        if (DataBase.NetworkUser[ScreenOptionsNetwork.CurrentWebsiteIndex].UserList[I].Username = ScreenOptionsNetwork.NewUser_Username) then
          ExistUser := true;
      end;

      if (ExistUser = true) then
      begin
        ScreenPopupInsertUser.TextByName('TextMessage').Text := Language.Translate('WEBSITE_EXIST_USER');
        ScreenPopupInsertUser.Interaction := ScreenPopupInsertUser.InteractionTmp;
      end
      else
      begin


        CorrectLogin := false;

        {
          *****************************
          ** 100: NOT A VALID DLL :p
          ** 0: ERROR_CONNECT
          ** 1: OK_LOGIN
          ** 2: ERROR_LOGIN
          *****************************
        }

        DllMan.LoadWebsite(ScreenOptionsNetwork.CurrentWebsiteIndex);

        LoginInfo.Username := ScreenOptionsNetwork.NewUser_Username;
        LoginInfo.Password := NewUser_Password;
        {
        log.LogError('_User: ' + LoginInfo.Username);
        log.LogError('_Pass: ' + LoginInfo.Password);
         }
        // Encrypt Password (with username and password)
        ScreenOptionsNetwork.EncryptPassword := DllMan.WebsiteEncryptPassword(LoginInfo);
        LoginInfo.Password := ScreenOptionsNetwork.EncryptPassword;
        LoginStatus := DllMan.WebsiteLogin(LoginInfo);

        if (LoginStatus = 1) then
          CorrectLogin := true
        else
        begin
          if (LoginStatus = 0) then
          begin
            ScreenPopupInsertUser.Visible := false;
            ScreenPopupCheck.ShowPopup('WEBSITE_NO_CONNECTION_SAVE', SaveNewUser, nil);
          end
          else
          begin
            ScreenPopupInsertUser.TextByName('TextMessage').Text := Language.Translate('WEBSITE_LOGIN_ERROR');
            ScreenPopupInsertUser.Interaction := ScreenPopupInsertUser.InteractionTmp;
          end;
        end;

        if (CorrectLogin = true) then
          SaveNewUser(true, nil);
      end;
    end;
  end;

end;

function TScreenOptionsNetwork.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;

  if (PressedDown) then
  begin // Key Down
    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE:
        begin
          DataBase.UpdateUsers;
          AudioPlayback.PlaySound(SoundLib.Back);
          FadeTo(@ScreenOptions);
        end;
      SDLK_INSERT:
        Self.ShowInsertUser();
      SDLK_DELETE:
        Self.ShowDeleteUser();
      SDLK_RETURN:
        if Self.IsSelected('ButtonExit') then
          Self.ParseInput(SDLK_ESCAPE, 0, true)
        else if Self.IsSelected('ButtonInsert') then
          Self.ShowInsertUser()
        else if Self.IsSelected('ButtonDelete') then
          Self.ShowDeleteUser();
      SDLK_DOWN:
        if Self.IsSelected('ButtonExit') then
          Self.InteractionName := 'SelectWebsite'
        else
          Self.InteractNext();
      SDLK_UP:
        if Self.IsSelected('SelectWebsite') then
          Self.InteractionName := 'ButtonExit'
        else
          Self.InteractPrev();
      SDLK_LEFT, SDLK_RIGHT:
        if Self.IsSelected('ButtonExit') then
        begin
          if PressedKey = SDLK_RIGHT then
            Self.InteractionName := 'ButtonInsert';
        end
        else if Self.IsSelected('ButtonInsert') or Self.IsSelected('ButtonDelete') then
        begin
          if PressedKey = SDLK_LEFT then
            Self.InteractionName := 'ButtonExit';
        end
        else
        begin
          if StartsText('SelectAutoScore', Self.InteractionName) then
            Self.ChangeScore(PressedKey = SDLK_RIGHT)
          else
            Self.ChangeSelect(PressedKey = SDLK_RIGHT);

          if Self.IsSelected('SelectWebsite') then
          begin
            if High(DataBase.NetworkUser) > 0 then
              Self.UpdateUsernameList(true);
          end
          else if Self.IsSelected('SelectUsername') then
            Self.UpdateUsernameSettings()
          else // options of the user
          begin
            Self.UpdateSettings();
            DataBase.NetworkUser[CurrentWebsiteIndex].UserList[CurrentUserIndex].Save := true;
          end;
        end;
    end;
  end;
end;

{ Change the selected score by 100, by 1000 with shift or by 10 with control }
procedure TScreenOptionsNetwork.ChangeScore(Increase: boolean);
var
  Select: TSelectSlide;
  ModState: word;
  Step: integer;

  function Fits(Value: integer): boolean;
  begin
    Result := InRange(Select.SelectOptInt + Math.IfThen(Increase, Value, -Value), 0, High(Select.TextOptT) - 1);
  end;

begin
  Select := Self.SelectByName(Self.InteractionName);
  ModState := SDL_GetModState;
  Step := 99; // the last unit is changed by the select
  if ((ModState and (KMOD_LSHIFT or KMOD_RSHIFT)) <> 0) and Fits(999) then
    Step := 999
  else if ((ModState and (KMOD_LCTRL or KMOD_RCTRL)) <> 0) and Fits(9) then
    Step := 9;

  if not Fits(Step) then
    Exit;

  if Increase then
  begin
    Select.SelectOptInt := Select.SelectOptInt + Step;
    Self.InteractInc();
  end
  else
  begin
    Select.SelectOptInt := Select.SelectOptInt - Step;
    Self.InteractDec();
  end;
end;

procedure TScreenOptionsNetwork.ShowInsertUser;
begin
  ScreenPopupInsertUser.ShowPopup(Format(Language.Translate('MSG_INSERT_USER_TITLE'), [DataBase.NetworkUser[CurrentWebsiteIndex].Website]), Language.Translate('MSG_INSERT_USER_DESC'), OnNewUser, nil);
end;

procedure TScreenOptionsNetwork.ShowDeleteUser;
begin
  if (High(DataBase.NetworkUser[CurrentWebsiteIndex].UserList) >= 0) then
    ScreenPopupCheck.ShowPopup(Format(Language.Translate('SING_OPTIONS_NETWORK_DELETE_PLAYER'), [DataBase.NetworkUser[CurrentWebsiteIndex].UserList[CurrentUserIndex].Username,DataBase.NetworkUser[CurrentWebsiteIndex].Website]), OnDeleteUser, nil, false);
end;

constructor TScreenOptionsNetwork.Create;
var
  I:  integer;
  Scores: array[0..9999] of UTF8String;
  AutoMode: array[0..2] of UTF8String = ('Off', 'Send', 'Save');
  AutoPlayer: array[0..6] of UTF8String = ('1', '2', '3', '4', '5', '6', 'all');
begin
  inherited Create;
  Self.LoadScreen('OptionsNetwork');
  SetLength(IWebsite, Length(DataBase.NetworkUser));
  for I := 0 to High(DataBase.NetworkUser) do
    IWebsite[I] := DataBase.NetworkUser[I].Website;

  for I := 0 to High(Scores) do
    Scores[I] := '+' + UTF8PadLeft(IntToStr(I), 4, '0');

  // the usernames are filled when the screen is shown
  Self.BindSelect('SelectWebsite', Self.CurrentWebsiteIndex, Self.IWebsite);
  Self.BindSelect('SelectSendSaveName', Self.CurrentUserSendNameIndex, UIni.Switch, 'OPTION_VALUE_');
  Self.BindSelect('SelectAutoMode', Self.CurrentUserModeIndex, AutoMode, 'OPTION_VALUE_');
  Self.BindSelect('SelectAutoPlayer', Self.CurrentUserPlayerIndex, AutoPlayer, 'OPTION_PLAYER_');
  Self.BindSelect('SelectAutoScoreEasy', Self.CurrentUserScoreEasyIndex, Scores);
  Self.BindSelect('SelectAutoScoreMedium', Self.CurrentUserScoreMediumIndex, Scores);
  Self.BindSelect('SelectAutoScoreHard', Self.CurrentUserScoreHardIndex, Scores);
end;

procedure TScreenOptionsNetwork.OnShow;
var
  I, J: integer;
begin
  inherited;
  if not Assigned(UGraphic.ScreenPopupInsertUser) then //load the screen only the first time
    UGraphic.ScreenPopupInsertUser := TScreenPopupInsertUser.Create();

  Self.SelectByName('SelectWebsite').SetSelectOpt(0);
  Self.UpdateUsernameList(true);

  // reset save
  for I := 0 to High(DataBase.NetworkUser) do
    for J := 0 to High(DataBase.NetworkUser[I].UserList) do
      DataBase.NetworkUser[I].UserList[J].Save := false;

  Interaction := 0;
end;

procedure TScreenOptionsNetwork.UpdateUsernameList(ResetIndex: boolean);
var
  I: integer;
begin
  if ResetIndex then
    CurrentUserIndex := 0;

  SetLength(IUsername, Length(DataBase.NetworkUser[CurrentWebsiteIndex].UserList));
  for I := 0 to High(IUsername) do
    IUsername[I] := DataBase.NetworkUser[CurrentWebsiteIndex].UserList[I].Username;

  Self.BindSelect('SelectUsername', Self.CurrentUserIndex, Self.IUsername);
  Self.ShowElements(Length(IUsername) > 0);
  if Length(IUsername) > 0 then
    Self.UpdateUsernameSettings();
end;

procedure TScreenOptionsNetwork.UpdateUsernameSettings;
begin
  with DataBase.NetworkUser[CurrentWebsiteIndex].UserList[CurrentUserIndex] do
  begin
    Self.SelectByName('SelectSendSaveName').SetSelectOpt(SendSavePlayer);
    Self.SelectByName('SelectAutoMode').SetSelectOpt(AutoMode);
    Self.SelectByName('SelectAutoPlayer').SetSelectOpt(AutoPlayer);
    Self.SelectByName('SelectAutoScoreEasy').SetSelectOpt(AutoScoreEasy);
    Self.SelectByName('SelectAutoScoreMedium').SetSelectOpt(AutoScoreMedium);
    Self.SelectByName('SelectAutoScoreHard').SetSelectOpt(AutoScoreHard);
  end;
  Self.UpdateSettings();
end;

{ Store the selected options in the user and hide the ones that don't have sense without auto mode }
procedure TScreenOptionsNetwork.UpdateSettings;
var
  HasAutoMode: boolean;
begin
  with DataBase.NetworkUser[CurrentWebsiteIndex].UserList[CurrentUserIndex] do
  begin
    SendSavePlayer := Self.CurrentUserSendNameIndex;
    AutoMode := Self.CurrentUserModeIndex;
    AutoPlayer := Self.CurrentUserPlayerIndex;
    AutoScoreEasy := Self.CurrentUserScoreEasyIndex;
    AutoScoreMedium := Self.CurrentUserScoreMediumIndex;
    AutoScoreHard := Self.CurrentUserScoreHardIndex;
  end;

  HasAutoMode := Self.CurrentUserModeIndex <> 0;
  Self.SelectByName('SelectAutoPlayer').Visible := HasAutoMode;
  Self.SelectByName('SelectAutoScoreEasy').Visible := HasAutoMode;
  Self.SelectByName('SelectAutoScoreMedium').Visible := HasAutoMode;
  Self.SelectByName('SelectAutoScoreHard').Visible := HasAutoMode;
  Self.TextByName('TextAutoPlayer').Visible := HasAutoMode;
  Self.TextByName('TextAutoScoreEasy').Visible := HasAutoMode;
end;

procedure TScreenOptionsNetwork.DeleteUser;
begin
  DataBase.DeleteUser(DataBase.NetworkUser[CurrentWebsiteIndex].Website, DataBase.NetworkUser[CurrentWebsiteIndex].UserList[CurrentUserIndex].Username);
  DataBase.ReadUsers;
  CurrentUserIndex := Max(CurrentUserIndex - 1, 0);
  Self.UpdateUsernameList(false);
  if Length(IUsername) = 0 then
    Self.Interaction := 0;
end;

{ Without registered users only the website and the information to insert one are shown }
procedure TScreenOptionsNetwork.ShowElements(HasUsers: boolean);
var
  I: integer;
begin
  for I := 0 to High(Self.SelectsS) do
    Self.SelectsS[I].Visible := HasUsers or SameText(Self.SelectsS[I].Name, 'SelectWebsite');

  Self.ButtonByName('ButtonDelete').Visible := HasUsers;
  Self.TextByName('TextInsertUser').Visible := not HasUsers;
  Self.TextByName('TextWebsite').Visible := HasUsers;
  Self.TextByName('TextUsername').Visible := HasUsers;
  Self.TextByName('TextSendSaveName').Visible := HasUsers;
  Self.TextByName('TextAutoMode').Visible := HasUsers;
  Self.TextByName('TextAutoPlayer').Visible := HasUsers;
  Self.TextByName('TextAutoScoreEasy').Visible := HasUsers;
end;

end.
