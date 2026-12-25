unit PhDates;

interface

function ParseDay(const S: string): TDateTime;
function ParseBirth(const S: string): TDateTime;
function ParseExpiry(const S: string): TDateTime;
function DayText(Day: TDateTime): string;
function LongDayText(Day: TDateTime): string;
function ExpiryText(Day: TDateTime): string;
function DayNumber(Day: TDateTime): Integer;
function DayFromNumber(Number: Integer): TDateTime;
function AgeOn(Birth, Day: TDateTime): Integer;

implementation

uses SysUtils, PhTypes;

const
  { A date of birth with two digits is always in the last hundred years }
  BirthWindow = 99;

procedure UsePharmacyFormat;
begin
  FormatSettings.DateSeparator := '/';
  FormatSettings.ShortDateFormat := 'dd/mm/yyyy';
end;

function ParseDay(const S: string): TDateTime;
begin
  UsePharmacyFormat;
  try
    Result := StrToDate(Trim(S));
  except
    on EConvertError do
      raise EPharmacyError.CreateFmt('Wrong date: %s', [S]);
  end;
end;

function ParseBirth(const S: string): TDateTime;
var
  Saved: Word;
begin
  Saved := FormatSettings.TwoDigitYearCenturyWindow;
  FormatSettings.TwoDigitYearCenturyWindow := BirthWindow;
  try
    Result := ParseDay(S);
  finally
    FormatSettings.TwoDigitYearCenturyWindow := Saved;
  end;
end;

{ mm/yy: valid until the last day of the month }
function ParseExpiry(const S: string): TDateTime;
var
  Year, Month: Integer;
begin
  if (Length(S) <> 5) or (S[3] <> '/') then
    raise EPharmacyError.CreateFmt('Wrong expiry: %s', [S]);
  Month := StrToIntDef(Copy(S, 1, 2), 0);
  Year := StrToIntDef(Copy(S, 4, 2), -1);
  if (Month < 1) or (Month > 12) or (Year < 0) then
    raise EPharmacyError.CreateFmt('Wrong expiry: %s', [S]);
  Result := IncMonth(EncodeDate(2000 + Year, Month, 1), 1) - 1;
end;

function DayText(Day: TDateTime): string;
begin
  UsePharmacyFormat;
  Result := DateToStr(Day);
end;

function LongDayText(Day: TDateTime): string;
const
  Months: array[1..12] of string = ('January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December');
var
  Y, M, D: Word;
begin
  DecodeDate(Day, Y, M, D);
  Result := Format('%s %d, %d', [Months[M], D, Y]);
end;

function ExpiryText(Day: TDateTime): string;
var
  Y, M, D: Word;
begin
  DecodeDate(Day, Y, M, D);
  Result := Format('%.2d/%.2d', [M, Y mod 100]);
end;

function DayNumber(Day: TDateTime): Integer;
var
  Y, M, D: Word;
begin
  DecodeDate(Day, Y, M, D);
  Result := Y * 10000 + M * 100 + D;
end;

function DayFromNumber(Number: Integer): TDateTime;
begin
  Result := EncodeDate(Number div 10000, Number div 100 mod 100, Number mod 100);
end;

function AgeOn(Birth, Day: TDateTime): Integer;
begin
  Result := (DayNumber(Day) - DayNumber(Birth)) div 10000;
end;

end.
