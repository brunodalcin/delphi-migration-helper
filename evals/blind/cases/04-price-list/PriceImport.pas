unit PriceImport;

interface

uses PriceTypes;

procedure ImportLines(const FileName: string; Table: TPriceTable);

implementation

uses SysUtils, Classes;

function Field(const Line: string; Index: Integer): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Line) do
    if Line[I] = '|' then
    begin
      Dec(Index);
      if Index < 0 then
        Break;
    end
    else if Index = 0 then
      Result := Result + Line[I];
  Result := Trim(Result);
end;

function ParseDate(const Text: string): TDateTime;
var
  OldFormat: string;
  OldSeparator: Char;
begin
  OldFormat := ShortDateFormat;
  OldSeparator := DateSeparator;
  ShortDateFormat := 'dd/mm/yyyy';
  DateSeparator := '/';
  try
    Result := StrToDate(Text);
  finally
    ShortDateFormat := OldFormat;
    DateSeparator := OldSeparator;
  end;
end;

function ParsePrice(const Text: string): Currency;
var
  Value: Extended;
  I: Integer;
  Clean: string;
begin
  Clean := '';
  for I := 1 to Length(Text) do
    if Text[I] = ',' then
      Clean := Clean + '.'
    else if Text[I] <> '.' then
      Clean := Clean + Text[I];
  Val(Clean, Value, I);
  if (I <> 0) or (Value < 0) then
    raise EPriceError.CreateFmt('Invalid price %s', [Text]);
  Result := Value;
end;

procedure ImportLines(const FileName: string; Table: TPriceTable);
var
  Lines: TStringList;
  I: Integer;
  Item: TPriceItem;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
      if Trim(Lines[I]) <> '' then
      begin
        Item := Table.Obtain(Field(Lines[I], 0));
        Item.Description := Field(Lines[I], 1);
        Item.Price := ParsePrice(Field(Lines[I], 2));
        Item.ValidFrom := ParseDate(Field(Lines[I], 3));
      end;
  finally
    Lines.Free;
  end;
end;

end.
