unit MemberFile;

interface

uses MemberTypes;

procedure WriteMembers(const FileName: string; Members: TMemberList);
procedure ReadMembers(const FileName: string; Members: TMemberList);

implementation

uses SysUtils, Classes, Veil;

function TakeField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(';', Line);
  if P = 0 then
    raise EMemberError.Create('Member file is damaged');
  Result := Copy(Line, 1, P - 1);
  Delete(Line, 1, P);
end;

procedure WriteMembers(const FileName: string; Members: TMemberList);
var
  Lines: TStringList;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    for I := 0 to Members.Count - 1 do
      Lines.Add(Format('%d;%s;%s;%d;%s', [Members[I].Number, Members[I].Name, Members[I].Seal,
        Members[I].Failures, VeilText(Members[I].Note)]));
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

procedure ReadMembers(const FileName: string; Members: TMemberList);
var
  Lines: TStringList;
  Member: TMember;
  Line: string;
  Number, I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Number := StrToInt(TakeField(Line));
      Member := TMember.Create(Number, TakeField(Line));
      Members.Add(Member);
      Member.Seal := TakeField(Line);
      Member.Failures := StrToInt(TakeField(Line));
      Member.Note := UnveilText(Line);
    end;
  finally
    Lines.Free;
  end;
end;

end.
