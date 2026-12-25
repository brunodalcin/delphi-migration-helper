unit EdiDates;

interface

{ Date formats of the DTM segment: 102 yyyymmdd, 203 yyyymmddhhmm, 616 yyyyww (Monday) }
function DecodeEdiDate(const Text, Format: string): TDateTime;
function EncodeEdiDate(Value: TDateTime): string;
function DateLabel(Value: TDateTime): string;

implementation

uses SysUtils, EdiTypes;

function Digits(const Text: string; Start, Count: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := Start to Start + Count - 1 do
  begin
    if (I > Length(Text)) or (Text[I] < '0') or (Text[I] > '9') then
      EdiFail('Invalid date "%s"', [Text]);
    Result := Result * 10 + Ord(Text[I]) - Ord('0');
  end;
end;

function MondayOfWeek(Year, Week: Integer): TDateTime;
var
  FourthOfJanuary: TDateTime;
begin
  FourthOfJanuary := EncodeDate(Year, 1, 4);
  Result := FourthOfJanuary - (DayOfWeek(FourthOfJanuary) + 5) mod 7 + (Week - 1) * 7;
end;

function DecodeEdiDate(const Text, Format: string): TDateTime;
begin
  Result := 0;
  if Format = '616' then
  begin
    if (Digits(Text, 5, 2) < 1) or (Digits(Text, 5, 2) > 53) then
      EdiFail('Invalid week "%s"', [Text]);
    Result := MondayOfWeek(Digits(Text, 1, 4), Digits(Text, 5, 2));
  end
  else if (Format = '102') or (Format = '203') then
  begin
    if not TryEncodeDate(Digits(Text, 1, 4), Digits(Text, 5, 2), Digits(Text, 7, 2), Result) then
      EdiFail('Invalid date "%s"', [Text]);
    if Format = '203' then
      Result := Result + EncodeTime(Digits(Text, 9, 2), Digits(Text, 11, 2), 0, 0);
  end
  else
    EdiFail('Date format %s is not known', [Format]);
end;

function EncodeEdiDate(Value: TDateTime): string;
begin
  Result := FormatDateTime('yyyymmdd', Value);
end;

function DateLabel(Value: TDateTime): string;
begin
  if Value = 0 then
    Result := '-'
  else
    Result := FormatDateTime('yyyy"-"mm"-"dd', Value);
end;

end.
