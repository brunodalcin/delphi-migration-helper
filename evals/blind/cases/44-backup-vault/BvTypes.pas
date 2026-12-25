unit BvTypes;

interface

uses SysUtils;

type
  EVaultError = class(Exception);
  EWrongPassword = class(EVaultError);

  TPackMethod = (meStored, mePacked);

  TEntry = class
  public
    Path: string;
    Day: Integer;
    Size: Integer;
    PackedSize: Integer;
    Crc: Cardinal;
    Method: TPackMethod;
    Offset: Integer;
    Deleted: Boolean;
  end;

const
  MethodNames: array[TPackMethod] of string = ('stored', 'packed');

function DayNumber(const S: string): Integer;
function DayText(Day: Integer): string;

implementation

{ yyyy-mm-dd becomes a number of 8 digits }
function DayNumber(const S: string): Integer;
var
  Y, M, D: Integer;
  Day: TDateTime;
begin
  Y := StrToIntDef(Copy(S, 1, 4), 0);
  M := StrToIntDef(Copy(S, 6, 2), 0);
  D := StrToIntDef(Copy(S, 9, 2), 0);
  if (Length(S) <> 10) or not TryEncodeDate(Y, M, D, Day) then
    raise EVaultError.CreateFmt('Wrong day: %s', [S]);
  Result := Y * 10000 + M * 100 + D;
end;

function DayText(Day: Integer): string;
begin
  Result := Format('%.4d-%.2d-%.2d', [Day div 10000, Day div 100 mod 100, Day mod 100]);
end;

end.
