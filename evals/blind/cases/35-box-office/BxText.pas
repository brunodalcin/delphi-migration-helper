unit BxText;

interface

function NextField(var Line: string): string;
function CentsText(Cents: Integer): string;
function DateText(Day: TDateTime): string;
function ParseDate(const Text: string): TDateTime;
function PadRight(const Text: string; Width: Integer): string;
function PadLeft(const Text: string; Width: Integer): string;

implementation

uses SysUtils, BxTypes;

const
  DayNames: array[1..7] of string = ('Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat');
  MonthNames: array[1..12] of string = ('Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug',
    'Sep', 'Oct', 'Nov', 'Dec');

function NextField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(';', Line + ';');
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

function CentsText(Cents: Integer): string;
begin
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

{ Sat 14 Oct 2006 }
function DateText(Day: TDateTime): string;
var
  Y, M, D: Word;
begin
  DecodeDate(Day, Y, M, D);
  Result := Format('%s %d %s %d', [DayNames[DayOfWeek(Day)], D, MonthNames[M], Y]);
end;

{ 2006-10-14 }
function ParseDate(const Text: string): TDateTime;
begin
  if (Length(Text) <> 10) or (Text[5] <> '-') or (Text[8] <> '-') then
    raise EBoxError.CreateFmt('"%s" is not a date', [Text]);
  Result := EncodeDate(StrToInt(Copy(Text, 1, 4)), StrToInt(Copy(Text, 6, 2)),
    StrToInt(Copy(Text, 9, 2)));
end;

function PadRight(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function PadLeft(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(Text)) + Text;
end;

end.
