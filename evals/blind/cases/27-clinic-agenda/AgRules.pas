unit AgRules;

interface

uses Classes, AgGrid;

type
  { When each doctor works: day of the week (1 is Sunday) and two moments }
  TWorkRules = class
  private
    FHours: TStringList;
    FHolidays: TList;
    function HoursOf(const Doctor: string; WeekDay: Integer; Index: Integer;
      var FromSlot, ToSlot: Integer): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure AddHours(const Doctor: string; WeekDay: Integer; const Start, Finish: string);
    procedure AddHoliday(Day: TDateTime);
    function IsHoliday(Day: TDateTime): Boolean;
    function Knows(const Doctor: string): Boolean;
    procedure Apply(Grid: TDayGrid);
    function Doctors: string;
  end;

implementation

uses SysUtils, AgTypes, AgTime;

constructor TWorkRules.Create;
begin
  inherited Create;
  FHours := TStringList.Create;
  FHolidays := TList.Create;
end;

destructor TWorkRules.Destroy;
begin
  FHolidays.Free;
  FHours.Free;
  inherited Destroy;
end;

procedure TWorkRules.Clear;
begin
  FHours.Clear;
  FHolidays.Clear;
end;

function ParseClock(const Text: string): Integer;
var
  P: Integer;
begin
  P := Pos(':', Text);
  Result := StrToIntDef(Copy(Text, 1, P - 1), -1) * 60 + StrToIntDef(Copy(Text, P + 1, 2), -1);
  if (P = 0) or (Result < 0) or (Result > MinsPerDay) then
    raise EAgendaError.CreateFmt('Invalid hour "%s"', [Text]);
  Result := Result div SlotMinutes;
end;

{ Kept as doctor=weekday,first slot,last slot }
procedure TWorkRules.AddHours(const Doctor: string; WeekDay: Integer; const Start,
  Finish: string);
begin
  if (WeekDay < 1) or (WeekDay > 7) then
    raise EAgendaError.CreateFmt('Invalid day of the week %d', [WeekDay]);
  if ParseClock(Finish) <= ParseClock(Start) then
    raise EAgendaError.CreateFmt('Hours of %s end before they begin', [Doctor]);
  FHours.Add(Format('%s=%d,%d,%d', [Doctor, WeekDay, ParseClock(Start), ParseClock(Finish) - 1]));
end;

procedure TWorkRules.AddHoliday(Day: TDateTime);
var
  Serial: Integer;
begin
  Serial := Trunc(Day);
  FHolidays.Add(Pointer(Serial));
end;

function TWorkRules.IsHoliday(Day: TDateTime): Boolean;
var
  Serial: Integer;
begin
  Serial := Trunc(Day);
  Result := FHolidays.IndexOf(Pointer(Serial)) >= 0;
end;

function TWorkRules.Knows(const Doctor: string): Boolean;
begin
  Result := FHours.IndexOfName(Doctor) >= 0;
end;

function TWorkRules.HoursOf(const Doctor: string; WeekDay: Integer; Index: Integer;
  var FromSlot, ToSlot: Integer): Boolean;
var
  Parts: TStringList;
begin
  Result := False;
  if not SameText(FHours.Names[Index], Doctor) then
    Exit;
  Parts := TStringList.Create;
  try
    Parts.CommaText := Copy(FHours[Index], Length(FHours.Names[Index]) + 2, MaxInt);
    if StrToInt(Parts[0]) = WeekDay then
    begin
      FromSlot := StrToInt(Parts[1]);
      ToSlot := StrToInt(Parts[2]);
      Result := True;
    end;
  finally
    Parts.Free;
  end;
end;

{ Closes everything that is not inside the hours of the doctor }
procedure TWorkRules.Apply(Grid: TDayGrid);
var
  Slot, I, FromSlot, ToSlot: Integer;
  Open: Boolean;
begin
  for Slot := 0 to SlotsPerDay - 1 do
  begin
    Open := False;
    if not IsHoliday(Grid.Day) then
      for I := 0 to FHours.Count - 1 do
        if HoursOf(Grid.Doctor, DayOfWeek(Grid.Day), I, FromSlot, ToSlot) and
          (Slot >= FromSlot) and (Slot <= ToSlot) then
          Open := True;
    if not Open then
      Grid.CloseRange(Slot, Slot);
  end;
end;

function TWorkRules.Doctors: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to FHours.Count - 1 do
    if FHours.IndexOfName(FHours.Names[I]) = I then
      Result := Result + FHours.Names[I] + #13#10;
end;

end.
