unit AgTime;

interface

{ The slot of the day where a moment falls, from 0 on }
function SlotOf(Moment: TDateTime): Integer;
function MomentOf(Day: TDateTime; Slot: Integer): TDateTime;
function MinuteOfDay(Moment: TDateTime): Integer;
function ClockText(Moment: TDateTime): string;
function DayText(Day: TDateTime): string;
function DayName(Day: TDateTime): string;

{ 20040315T143000 }
function CompactStamp(Moment: TDateTime): string;
function ParseStamp(const Text: string): TDateTime;

{ PT45M, PT1H, PT1H30M, P1D }
function DurationMinutes(const Text: string): Integer;

implementation

uses SysUtils, AgTypes;

const
  DayNames: array[1..7] of string = ('Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday');

function MinuteOfDay(Moment: TDateTime): Integer;
begin
  Result := Round(Frac(Moment) * MinsPerDay);
end;

function SlotOf(Moment: TDateTime): Integer;
begin
  Result := MinuteOfDay(Moment) div SlotMinutes;
end;

function MomentOf(Day: TDateTime; Slot: Integer): TDateTime;
begin
  Result := Trunc(Day) + Slot * SlotMinutes / MinsPerDay;
end;

function ClockText(Moment: TDateTime): string;
var
  Minute: Integer;
begin
  Minute := MinuteOfDay(Moment);
  Result := Format('%.2d:%.2d', [Minute div 60, Minute mod 60]);
end;

function DayText(Day: TDateTime): string;
var
  Year, Month, DayNumber: Word;
begin
  DecodeDate(Day, Year, Month, DayNumber);
  Result := Format('%.4d-%.2d-%.2d', [Year, Month, DayNumber]);
end;

function DayName(Day: TDateTime): string;
begin
  Result := DayNames[DayOfWeek(Day)];
end;

function CompactStamp(Moment: TDateTime): string;
var
  Year, Month, Day: Word;
  Minute: Integer;
begin
  DecodeDate(Moment, Year, Month, Day);
  Minute := MinuteOfDay(Moment);
  Result := Format('%.4d%.2d%.2dT%.2d%.2d00', [Year, Month, Day, Minute div 60, Minute mod 60]);
end;

function NumberAt(const Text: string; Start, Count: Integer): Integer;
begin
  Result := StrToIntDef(Copy(Text, Start, Count), -1);
  if Result < 0 then
    raise EAgendaError.CreateFmt('Invalid date and time "%s"', [Text]);
end;

function ParseStamp(const Text: string): TDateTime;
begin
  if (Length(Text) < 8) or not TryEncodeDate(NumberAt(Text, 1, 4), NumberAt(Text, 5, 2),
    NumberAt(Text, 7, 2), Result) then
    raise EAgendaError.CreateFmt('Invalid date and time "%s"', [Text]);
  if Length(Text) > 8 then
    Result := Result + (NumberAt(Text, 10, 2) * 60 + NumberAt(Text, 12, 2)) / MinsPerDay;
end;

function DurationMinutes(const Text: string): Integer;
var
  I, Value: Integer;
begin
  Result := 0;
  Value := 0;
  if Copy(Text, 1, 1) <> 'P' then
    raise EAgendaError.CreateFmt('Invalid duration "%s"', [Text]);
  for I := 2 to Length(Text) do
    case Text[I] of
      '0'..'9': Value := Value * 10 + Ord(Text[I]) - Ord('0');
      'T': Value := 0;
      'D': begin Inc(Result, Value * MinsPerDay); Value := 0; end;
      'H': begin Inc(Result, Value * 60); Value := 0; end;
      'M': begin Inc(Result, Value); Value := 0; end;
      'S': Value := 0;
    else
      raise EAgendaError.CreateFmt('Invalid duration "%s"', [Text]);
    end;
end;

end.
