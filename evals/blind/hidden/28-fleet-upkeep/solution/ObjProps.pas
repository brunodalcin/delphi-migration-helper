unit ObjProps;

interface

uses Classes;

{ The names of the properties that go to the file, in alphabetical order }
procedure ListProperties(Item: TPersistent; Names: TStrings);

{ A property as it is written in the file, and back }
function PropertyText(Item: TPersistent; const Name: string): string;
procedure SetPropertyText(Item: TPersistent; const Name, Text: string);

{ Copies all properties to another object of the same class }
procedure CopyProperties(Source, Target: TPersistent);

implementation

uses SysUtils, TypInfo, FleetModel, ObjText;

const
  StoredKinds = [tkInteger, tkEnumeration, tkFloat, tkString, tkLString, tkWString,
    tkUString];

procedure ListProperties(Item: TPersistent; Names: TStrings);
var
  List: PPropList;
  Count, I: Integer;
begin
  Names.Clear;
  Count := GetPropList(PTypeInfo(Item.ClassInfo), StoredKinds, nil);
  if Count = 0 then
    Exit;
  GetMem(List, Count * SizeOf(PPropInfo));
  try
    GetPropList(PTypeInfo(Item.ClassInfo), StoredKinds, List);
    for I := 0 to Count - 1 do
      Names.Add(string(List^[I]^.Name));
  finally
    FreeMem(List);
  end;
end;

{ Numbers with four decimals at most and always with a point }
function NumberText(Value: Extended): string;
begin
  Str(Value: 0: 4, Result);
  while Result[Length(Result)] = '0' do
    SetLength(Result, Length(Result) - 1);
  if Result[Length(Result)] = '.' then
    SetLength(Result, Length(Result) - 1);
end;

function TextNumber(const Text: string): Extended;
var
  Code: Integer;
begin
  Val(Text, Result, Code);
  if Code <> 0 then
    raise EFleetError.CreateFmt('Invalid number: %s', [Text]);
end;

function PropertyText(Item: TPersistent; const Name: string): string;
begin
  case PropType(Item, Name) of
    tkInteger: Result := IntToStr(GetOrdProp(Item, Name));
    tkEnumeration: Result := GetEnumProp(Item, Name);
    tkFloat: Result := NumberText(GetFloatProp(Item, Name));
  else
    Result := QuotedText(GetStrProp(Item, Name));
  end;
end;

procedure SetPropertyText(Item: TPersistent; const Name, Text: string);
begin
  if not IsPublishedProp(Item, Name) then
    raise EFleetError.CreateFmt('%s has no property %s', [Item.ClassName, Name]);
  case PropType(Item, Name) of
    tkInteger: SetOrdProp(Item, Name, StrToInt(Text));
    tkEnumeration: SetEnumProp(Item, Name, Text);
    tkFloat: SetFloatProp(Item, Name, TextNumber(Text));
  else
    SetStrProp(Item, Name, UnquotedText(Text));
  end;
end;

procedure CopyProperties(Source, Target: TPersistent);
var
  Names: TStringList;
  I: Integer;
begin
  Names := TStringList.Create;
  try
    ListProperties(Source, Names);
    for I := 0 to Names.Count - 1 do
      SetPropertyText(Target, Names[I], PropertyText(Source, Names[I]));
  finally
    Names.Free;
  end;
end;

end.
