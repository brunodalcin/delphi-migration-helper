unit PkClock;

interface

{ A moment is the number of minutes since the first day of 2000. In texts it is YYYYMMDDHHMM. }
function MomentOf(const Stamp: string): Integer;
function StampOf(Moment: Integer): string;
function MinuteOfDay(Moment: Integer): Integer;
function DayNumber(Moment: Integer): Integer;
function DurationText(Minutes: Integer): string;
function IsWeekend(Moment: Integer): Boolean;

const
  DayMinutes = 24 * 60;

implementation

uses SysUtils, PkTypes;

function FirstDay: TDateTime;
begin
  Result := EncodeDate(2000, 1, 1);
end;

function MomentOf(const Stamp: string): Integer;
var
  Day: TDateTime;
  Hour, Minute: Integer;
begin
  if Length(Stamp) <> 12 then
    raise EGarageError.CreateFmt('Wrong time stamp %s', [Stamp]);
  Day := EncodeDate(StrToInt(Copy(Stamp, 1, 4)), StrToInt(Copy(Stamp, 5, 2)),
    StrToInt(Copy(Stamp, 7, 2)));
  Hour := StrToInt(Copy(Stamp, 9, 2));
  Minute := StrToInt(Copy(Stamp, 11, 2));
  if (Hour > 23) or (Minute > 59) then
    raise EGarageError.CreateFmt('Wrong time stamp %s', [Stamp]);
  Result := Round(Day - FirstDay) * DayMinutes + Hour * 60 + Minute;
end;

function StampOf(Moment: Integer): string;
var
  Year, Month, Day: Word;
begin
  DecodeDate(FirstDay + DayNumber(Moment), Year, Month, Day);
  Result := Format('%.4d%.2d%.2d%.2d%.2d', [Year, Month, Day, MinuteOfDay(Moment) div 60,
    MinuteOfDay(Moment) mod 60]);
end;

function MinuteOfDay(Moment: Integer): Integer;
begin
  Result := Moment mod DayMinutes;
end;

function DayNumber(Moment: Integer): Integer;
begin
  Result := Moment div DayMinutes;
end;

function DurationText(Minutes: Integer): string;
begin
  Result := Format('%d:%.2d', [Minutes div 60, Minutes mod 60]);
end;

function IsWeekend(Moment: Integer): Boolean;
begin
  Result := DayOfWeek(FirstDay + DayNumber(Moment)) in [1, 7];
end;

end.
