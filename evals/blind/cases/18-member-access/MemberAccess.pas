unit MemberAccess;

interface

procedure ClearMembers;
procedure AddMember(Number: Integer; const Name, Password, Note: string);
function MemberCount: Integer;
function MemberName(Number: Integer): string;
function MemberNote(Number: Integer): string;
function CanEnter(Number: Integer; const Password: string): Boolean;
function IsBlocked(Number: Integer): Boolean;
procedure ChangePassword(Number: Integer; const OldPassword, NewPassword: string);
procedure Unblock(Number: Integer);
procedure SaveMembers(const FileName: string);
procedure LoadMembers(const FileName: string);

implementation

uses SysUtils, MemberTypes, MemberFile, PasswordSeal;

const
  MinPassword = 4;

var
  Members: TMemberList;

procedure ClearMembers;
begin
  Members.Clear;
end;

procedure SetPassword(Member: TMember; const Password: string);
begin
  if Length(Password) < MinPassword then
    raise EMemberError.Create('Password is too short');
  Member.Seal := SealOf(Member.Number, Password);
end;

procedure AddMember(Number: Integer; const Name, Password, Note: string);
var
  Member: TMember;
begin
  Member := TMember.Create(Number, Name);
  Members.Add(Member);
  SetPassword(Member, Password);
  Member.Note := Note;
end;

function MemberCount: Integer;
begin
  Result := Members.Count;
end;

function MemberName(Number: Integer): string;
begin
  Result := Members.Find(Number).Name;
end;

function MemberNote(Number: Integer): string;
begin
  Result := Members.Find(Number).Note;
end;

function CanEnter(Number: Integer; const Password: string): Boolean;
var
  Member: TMember;
begin
  Member := Members.Find(Number);
  Result := False;
  if Member.Blocked then
    Exit;
  Result := SameSeal(Member.Seal, SealOf(Number, Password));
  if Result then
    Member.Failures := 0
  else
    Member.Failures := Member.Failures + 1;
end;

function IsBlocked(Number: Integer): Boolean;
begin
  Result := Members.Find(Number).Blocked;
end;

procedure ChangePassword(Number: Integer; const OldPassword, NewPassword: string);
begin
  if not CanEnter(Number, OldPassword) then
    raise EMemberError.Create('Wrong password');
  SetPassword(Members.Find(Number), NewPassword);
end;

procedure Unblock(Number: Integer);
begin
  Members.Find(Number).Failures := 0;
end;

procedure SaveMembers(const FileName: string);
begin
  WriteMembers(FileName, Members);
end;

procedure LoadMembers(const FileName: string);
begin
  Members.Clear;
  ReadMembers(FileName, Members);
end;

initialization
  Members := TMemberList.Create;

finalization
  Members.Free;

end.
