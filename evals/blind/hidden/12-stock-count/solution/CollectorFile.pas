unit CollectorFile;

interface

uses SortedItems;

function ReadCollectorFile(const FileName: string; Items: TSortedItems): Integer;

implementation

uses SysUtils, Classes, CountTypes;

const
  QuantitySize = 6;
  LineSize = CodeSize + PlaceSize + QuantitySize;

procedure LoadLines(const FileName: string; Lines: TStrings);
var
  Data: TMemoryStream;
  Text: AnsiString;
begin
  Data := TMemoryStream.Create;
  try
    Data.LoadFromFile(FileName);
    SetString(Text, PAnsiChar(Data.Memory), Data.Size);
    Lines.Text := StringReplace(string(Text), '|', #13#10, [rfReplaceAll]);
  finally
    Data.Free;
  end;
end;

procedure ParseLine(const Line: string; Number: Integer; Items: TSortedItems);
var
  Quantity: Integer;
begin
  if Length(Line) <> LineSize then
    raise ECountError.CreateFmt('Line %d has %d characters', [Number, Length(Line)]);
  Quantity := StrToIntDef(Trim(Copy(Line, CodeSize + PlaceSize + 1, QuantitySize)), MaxInt);
  if Quantity = MaxInt then
    raise ECountError.CreateFmt('Line %d has no quantity', [Number]);
  Items.FindOrAdd(Copy(Line, 1, CodeSize), Copy(Line, CodeSize + 1, PlaceSize)).
    AddReading(Quantity);
end;

function ReadCollectorFile(const FileName: string; Items: TSortedItems): Integer;
var
  Lines: TStringList;
  I: Integer;
begin
  Result := 0;
  Lines := TStringList.Create;
  try
    LoadLines(FileName, Lines);
    for I := 0 to Lines.Count - 1 do
      if Trim(Lines[I]) <> '' then
      begin
        ParseLine(Lines[I], I + 1, Items);
        Inc(Result);
      end;
  finally
    Lines.Free;
  end;
end;

end.
