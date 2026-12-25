unit PayCalendar;

interface

type
  TMonthDays = record
    Total: Integer;
    WorkDays: Integer;
    RestDays: Integer;
  end;

procedure ClearHolidays;
procedure AddHoliday(Year, Month, Day: Word);
procedure AddYearHolidays(Year: Word);
function EasterSunday(Year: Word): TDateTime;
function IsRestDay(Day: TDateTime): Boolean;
function DaysOfPeriod(Year, Month: Word): TMonthDays;
function PeriodTitle(Year, Month: Word): string;
function PaymentDay(Year, Month: Word): TDateTime;
function ParseCompactDate(const Text: string): TDateTime;

implementation

uses SysUtils, Classes, PayTypes;

const
  EnglishMonths: array[1..12] of string = ('January', 'February', 'March', 'April', 'May',
    'June', 'July', 'August', 'September', 'October', 'November', 'December');
  FixedHolidays: array[0..6] of Integer = (0101, 0421, 0501, 0907, 1012, 1102, 1225);

var
  Holidays: TList;

procedure ClearHolidays;
begin
  Holidays.Clear;
end;

function HolidayIndex(Day: TDateTime): Integer;
var
  Serial: Integer;
begin
  Serial := Trunc(Day);
  Result := Holidays.IndexOf(Pointer(Serial));
end;

procedure AddHolidayDate(Day: TDateTime);
var
  Serial: Integer;
begin
  Serial := Trunc(Day);
  if HolidayIndex(Day) < 0 then
    Holidays.Add(Pointer(Serial));
end;

procedure AddHoliday(Year, Month, Day: Word);
begin
  AddHolidayDate(EncodeDate(Year, Month, Day));
end;

function EasterSunday(Year: Word): TDateTime;
var
  A, B, C, D, E, F, G, H, I, K, L, M: Integer;
begin
  A := Year mod 19;
  B := Year div 100;
  C := Year mod 100;
  D := B div 4;
  E := B mod 4;
  F := (B + 8) div 25;
  G := (B - F + 1) div 3;
  H := (19 * A + B - D - G + 15) mod 30;
  I := C div 4;
  K := C mod 4;
  L := (32 + 2 * E + 2 * I - H - K) mod 7;
  M := (A + 11 * H + 22 * L) div 451;
  Result := EncodeDate(Year, (H + L - 7 * M + 114) div 31, (H + L - 7 * M + 114) mod 31 + 1);
end;

procedure AddYearHolidays(Year: Word);
var
  I: Integer;
  Easter: TDateTime;
begin
  for I := Low(FixedHolidays) to High(FixedHolidays) do
    AddHoliday(Year, FixedHolidays[I] div 100, FixedHolidays[I] mod 100);
  Easter := EasterSunday(Year);
  AddHolidayDate(Easter - 2);
  AddHolidayDate(Easter + 60);
end;

function IsRestDay(Day: TDateTime): Boolean;
begin
  Result := (DayOfWeek(Day) = 1) or (HolidayIndex(Day) >= 0);
end;

function DaysOfPeriod(Year, Month: Word): TMonthDays;
var
  Day: Integer;
begin
  Result.Total := MonthDays[IsLeapYear(Year), Month];
  Result.WorkDays := 0;
  for Day := 1 to Result.Total do
    if not IsRestDay(EncodeDate(Year, Month, Day)) then
      Inc(Result.WorkDays);
  Result.RestDays := Result.Total - Result.WorkDays;
end;

function PeriodTitle(Year, Month: Word): string;
begin
  Result := FormatDateTime('mmmm yyyy', EncodeDate(Year, Month, 1));
end;

{ Salaries are paid until the fifth work day of the next month. }
function PaymentDay(Year, Month: Word): TDateTime;
var
  Count: Integer;
begin
  Result := IncMonth(EncodeDate(Year, Month, 1), 1);
  Count := 0;
  repeat
    if not IsRestDay(Result) and (DayOfWeek(Result) <> 7) then
      Inc(Count);
    if Count < 5 then
      Result := Result + 1;
  until Count = 5;
end;

function ParseCompactDate(const Text: string): TDateTime;
var
  Value: Integer;
begin
  if Length(Text) <> 8 then
    raise EPayError.CreateFmt('Invalid date "%s"', [Text]);
  Value := StrToIntDef(Text, 0);
  if not TryEncodeDate(Value div 10000, Value div 100 mod 100, Value mod 100, Result) then
    raise EPayError.CreateFmt('Invalid date "%s"', [Text]);
end;

procedure SetEnglishMonths;
var
  I: Integer;
begin
  for I := 1 to 12 do
    LongMonthNames[I] := EnglishMonths[I];
end;

initialization
  Holidays := TList.Create;
  SetEnglishMonths;

finalization
  Holidays.Free;

end.
