unit RepFormat;

interface

function NumberText(Value: Double; Decimals: Integer): string;
function DateText(Value: TDateTime): string;
function ParseNumber(const Text: string): Double;
function ParseDate(const Text: string): TDateTime;

{ Width > 0 aligns to the right, Width < 0 to the left, 0 keeps the text as it is }
function Aligned(const Text: string; Width: Integer): string;

implementation

uses SysUtils, RepTypes;

function NumberText(Value: Double; Decimals: Integer): string;
var
  Point, I: Integer;
  Negative: Boolean;
begin
  Str(Abs(Value): 0: Decimals, Result);
  Negative := Value < 0;
  Point := Pos('.', Result);
  if Point = 0 then
    Point := Length(Result) + 1;
  I := Point - 3;
  while I > 1 do
  begin
    Insert(',', Result, I);
    Dec(I, 3);
  end;
  if Negative then
    Result := '-' + Result;
end;

function DateText(Value: TDateTime): string;
var
  Year, Month, Day: Word;
begin
  DecodeDate(Value, Year, Month, Day);
  Result := Format('%.2d/%.2d/%.4d', [Day, Month, Year]);
end;

function ParseNumber(const Text: string): Double;
var
  Code: Integer;
begin
  Val(Trim(Text), Result, Code);
  if Code <> 0 then
    raise EReportError.CreateFmt('"%s" is not a number', [Text]);
end;

function ParseDate(const Text: string): TDateTime;
var
  Value: Integer;
begin
  Value := StrToIntDef(Trim(Text), 0);
  if not TryEncodeDate(Value div 10000, Value div 100 mod 100, Value mod 100, Result) then
    raise EReportError.CreateFmt('"%s" is not a date', [Text]);
end;

function Aligned(const Text: string; Width: Integer): string;
begin
  Result := Text;
  if Width > 0 then
  begin
    if Length(Result) > Width then
      Result := StringOfChar('*', Width)
    else
      Result := StringOfChar(' ', Width - Length(Result)) + Result;
  end
  else if Width < 0 then
  begin
    Result := Copy(Result, 1, -Width);
    Result := Result + StringOfChar(' ', -Width - Length(Result));
  end;
end;

end.
