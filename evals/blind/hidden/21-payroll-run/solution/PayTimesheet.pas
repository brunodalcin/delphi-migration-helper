unit PayTimesheet;

interface

uses Classes, PayTypes;

type
  TTimesheet = class
  private
    FLines: TStringList;
    FYear: Word;
    FMonth: Word;
    procedure AddPunch(const Line: string; Number: Integer);
    procedure SplitDay(const Punches: string; var Hours: TMonthHours);
  public
    constructor Create(AYear, AMonth: Word);
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function HoursOf(EmployeeCode: Integer): TMonthHours;
    function PunchCount: Integer;
  end;

implementation

uses SysUtils, PayMoney;

const
  PunchSize = 18;      { EEEEEEYYYYMMDDHHMM }
  Tolerance = 10;      { minutes a day that change nothing }
  NightStart = 22 * 60;
  NightEnd = 5 * 60;

constructor TTimesheet.Create(AYear, AMonth: Word);
begin
  inherited Create;
  FYear := AYear;
  FMonth := AMonth;
  FLines := TStringList.Create;
  FLines.Sorted := True;
  FLines.Duplicates := dupIgnore;
end;

destructor TTimesheet.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TTimesheet.AddPunch(const Line: string; Number: Integer);
var
  I: Integer;
begin
  if Length(Line) < PunchSize then
    raise EPayError.CreateFmt('Time clock file, line %d: too short', [Number]);
  for I := 1 to PunchSize do
    if (Line[I] < '0') or (Line[I] > '9') then
      raise EPayError.CreateFmt('Time clock file, line %d: digit expected', [Number]);
  if Copy(Line, 7, 6) = PadZero(PeriodOf(FYear, FMonth), 6) then
    FLines.Add(Copy(Line, 1, PunchSize));
end;

{ The clock writes one punch per line and ends the file with Ctrl+Z. }
procedure TTimesheet.LoadFromFile(const FileName: string);
var
  Memory: TMemoryStream;
  Raw: AnsiString;
  Text, Line: string;
  P, Number: Integer;
begin
  Memory := TMemoryStream.Create;
  try
    Memory.LoadFromFile(FileName);
    SetString(Raw, PAnsiChar(Memory.Memory), Memory.Size);
    Text := string(Raw);
  finally
    Memory.Free;
  end;
  P := Pos(#26, Text);
  if P > 0 then
    SetLength(Text, P - 1);
  Number := 0;
  while Text <> '' do
  begin
    P := Pos(#13#10, Text);
    if P = 0 then
      P := Length(Text) + 1;
    Line := Trim(Copy(Text, 1, P - 1));
    Delete(Text, 1, P + 1);
    Inc(Number);
    if Line <> '' then
      AddPunch(Line, Number);
  end;
end;

function TTimesheet.PunchCount: Integer;
begin
  Result := FLines.Count;
end;

function OverlapOf(Start, Finish, From, Till: Integer): Integer;
begin
  if Start < From then
    Start := From;
  if Finish > Till then
    Finish := Till;
  Result := Finish - Start;
  if Result < 0 then
    Result := 0;
end;

function MinuteOfDay(const HourText: string): Integer;
begin
  Result := StrToInt(Copy(HourText, 1, 2)) * 60 + StrToInt(Copy(HourText, 3, 2));
end;

{ Punches holds groups of four digits, HHMM, in the order of the day. }
procedure TTimesheet.SplitDay(const Punches: string; var Hours: TMonthHours);
var
  Pair, Start, Finish, Worked, Extra: Integer;
begin
  Worked := 0;
  for Pair := 0 to Length(Punches) div 8 - 1 do
  begin
    Start := MinuteOfDay(Copy(Punches, Pair * 8 + 1, 4));
    Finish := MinuteOfDay(Copy(Punches, Pair * 8 + 5, 4));
    Inc(Worked, Finish - Start);
    Inc(Hours.Night, OverlapOf(Start, Finish, 0, NightEnd));
    Inc(Hours.Night, OverlapOf(Start, Finish, NightStart, 24 * 60));
  end;
  if Worked = 0 then
    Exit;
  Inc(Hours.DaysWorked);
  Extra := Worked - DayMinutes;
  if Extra > Tolerance then
  begin
    Inc(Hours.Overtime, Extra);
    Inc(Hours.Normal, DayMinutes);
  end
  else if Extra < -Tolerance then
    Inc(Hours.Normal, Worked)
  else
    Inc(Hours.Normal, DayMinutes);
end;

function TTimesheet.HoursOf(EmployeeCode: Integer): TMonthHours;
var
  I: Integer;
  Prefix, Day, Punches: string;
begin
  FillChar(Result, SizeOf(Result), 0);
  Prefix := PadZero(EmployeeCode, 6);
  Day := '';
  Punches := '';
  for I := 0 to FLines.Count - 1 do
  begin
    if Copy(FLines[I], 1, 6) <> Prefix then
      Continue;
    if Copy(FLines[I], 7, 8) <> Day then
    begin
      SplitDay(Punches, Result);
      Day := Copy(FLines[I], 7, 8);
      Punches := '';
    end;
    Punches := Punches + Copy(FLines[I], 15, 4);
  end;
  SplitDay(Punches, Result);
end;

end.
