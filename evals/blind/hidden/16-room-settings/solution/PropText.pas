unit PropText;

interface

uses Classes;

procedure ListProps(Obj: TPersistent; Names: TStrings);
function PropToText(Obj: TPersistent; const Name: string): string;
procedure TextToProp(Obj: TPersistent; const Name, Text: string);

implementation

uses SysUtils, TypInfo;

const
  TextKinds = [tkString, tkLString, tkWString, tkUString];

procedure ListProps(Obj: TPersistent; Names: TStrings);
var
  List: PPropList;
  Count, I: Integer;
begin
  Names.Clear;
  Count := GetPropList(Obj.ClassInfo, tkProperties, nil);
  if Count = 0 then
    Exit;
  GetMem(List, Count * SizeOf(PPropInfo));
  try
    GetPropList(Obj.ClassInfo, tkProperties, List);
    for I := 0 to Count - 1 do
      if List^[I]^.SetProc <> nil then
        Names.Add(string(List^[I]^.Name));
  finally
    FreeMem(List);
  end;
end;

function FloatText(Value: Double): string;
begin
  Str(Value:0:2, Result);
end;

function TextFloat(const Text: string): Double;
var
  Code: Integer;
begin
  Val(Text, Result, Code);
  if Code <> 0 then
    raise EConvertError.CreateFmt('Invalid number %s', [Text]);
end;

function PropToText(Obj: TPersistent; const Name: string): string;
var
  Kind: TTypeKind;
begin
  Result := '';
  Kind := PropType(Obj, Name);
  if Kind in TextKinds then
    Result := GetStrProp(Obj, Name)
  else
    case Kind of
      tkInteger: Result := IntToStr(GetOrdProp(Obj, Name));
      tkChar, tkWChar: Result := Chr(GetOrdProp(Obj, Name));
      tkEnumeration: Result := GetEnumProp(Obj, Name);
      tkSet: Result := GetSetProp(Obj, Name, True);
      tkFloat: Result := FloatText(GetFloatProp(Obj, Name));
    end;
end;

procedure TextToProp(Obj: TPersistent; const Name, Text: string);
var
  Kind: TTypeKind;
begin
  Kind := PropType(Obj, Name);
  if Kind in TextKinds then
    SetStrProp(Obj, Name, Text)
  else if Text <> '' then
    case Kind of
      tkInteger: SetOrdProp(Obj, Name, StrToInt(Text));
      tkChar, tkWChar: SetOrdProp(Obj, Name, Ord(Text[1]));
      tkEnumeration: SetEnumProp(Obj, Name, Text);
      tkSet: SetSetProp(Obj, Name, Text);
      tkFloat: SetFloatProp(Obj, Name, TextFloat(Text));
    end;
end;

end.
