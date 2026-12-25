unit ColdTypes;

interface

uses SysUtils;

type
  EColdError = class(Exception);

  TReading = record
    Moment: TDateTime;
    Tenths: SmallInt;         { temperature in tenths of a degree }
    DoorOpen: Boolean;
    Fault: Boolean;           { the probe is broken or not connected }
  end;

const
  MaxAddress = 99;
  FaultTenths = -32768;

function DegreesText(Tenths: Integer): string;
function StampText(Moment: TDateTime): string;
function ParseStampText(const Text: string): TDateTime;

{ The next field of a line, that leaves the line }
function TakeField(var Line: string; Separator: Char): string;

implementation

function DegreesText(Tenths: Integer): string;
begin
  Result := Format('%d.%d', [Abs(Tenths) div 10, Abs(Tenths) mod 10]);
  if Tenths < 0 then
    Result := '-' + Result;
end;

function StampText(Moment: TDateTime): string;
begin
  Result := FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', Moment);
end;

function ParseStampText(const Text: string): TDateTime;

  function Part(Start, Count: Integer): Integer;
  begin
    Result := StrToIntDef(Copy(Text, Start, Count), -1);
    if Result < 0 then
      raise EColdError.CreateFmt('Invalid moment "%s"', [Text]);
  end;

begin
  Result := EncodeDate(Part(1, 4), Part(6, 2), Part(9, 2)) +
    EncodeTime(Part(12, 2), Part(15, 2), Part(18, 2), 0);
end;

function TakeField(var Line: string; Separator: Char): string;
var
  P: Integer;
begin
  P := Pos(Separator, Line);
  if P = 0 then
  begin
    Result := Line;
    Line := '';
  end
  else
  begin
    Result := Copy(Line, 1, P - 1);
    Delete(Line, 1, P);
  end;
  Result := Trim(Result);
end;

end.
