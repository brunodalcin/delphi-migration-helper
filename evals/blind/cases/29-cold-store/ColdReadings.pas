unit ColdReadings;

interface

uses ColdTypes, ColdPlaces;

type
  { The readings of one place on one day, as in its file }
  TDayReadings = class
  private
    FPlace: TPlace;
    FDay: TDateTime;
    FItems: array of TReading;
    FCount: Integer;
    function GetItem(Index: Integer): TReading;
  public
    constructor Create(APlace: TPlace; ADay: TDateTime; const Folder: string);
    procedure Add(const Reading: TReading);

    { Minutes from a reading to the next one, at most an hour }
    function MinutesAfter(Index: Integer): Integer;
    property Place: TPlace read FPlace;
    property Day: TDateTime read FDay;
    property Count: Integer read FCount;
    property Items[Index: Integer]: TReading read GetItem; default;
  end;

{ Puts a reading at the end of the file of its day }
procedure AppendReading(Place: TPlace; const Folder: string; const Reading: TReading);

implementation

uses SysUtils, LogNames;

const
  DoorTexts: array[Boolean] of string = ('-', 'open');

procedure AppendReading(Place: TPlace; const Folder: string; const Reading: TReading);
var
  F: TextFile;
  FileName, Value: string;
begin
  FileName := DayFileName(Folder, Place.Name, Place.Address, Reading.Moment);
  AssignFile(F, FileName);
  if FileExists(FileName) then
    Append(F)
  else
    Rewrite(F);
  try
    if Reading.Fault then
      Value := 'fault'
    else
      Value := IntToStr(Reading.Tenths);
    Writeln(F, StampText(Reading.Moment), ';', Value, ';', DoorTexts[Reading.DoorOpen]);
  finally
    CloseFile(F);
  end;
end;

constructor TDayReadings.Create(APlace: TPlace; ADay: TDateTime; const Folder: string);
var
  F: TextFile;
  FileName, Line, Value: string;
  Reading: TReading;
begin
  inherited Create;
  FPlace := APlace;
  FDay := Trunc(ADay);
  FileName := DayFileName(Folder, FPlace.Name, FPlace.Address, FDay);
  if not FileExists(FileName) then
    Exit;
  AssignFile(F, FileName);
  FileMode := fmOpenRead;
  Reset(F);
  try
    while not Eof(F) do
    begin
      Readln(F, Line);
      if Trim(Line) = '' then
        Continue;
      Reading.Moment := ParseStampText(TakeField(Line, ';'));
      Value := TakeField(Line, ';');
      Reading.Fault := Value = 'fault';
      Reading.Tenths := 0;
      if not Reading.Fault then
        Reading.Tenths := StrToInt(Value);
      Reading.DoorOpen := TakeField(Line, ';') = DoorTexts[True];
      Add(Reading);
    end;
  finally
    CloseFile(F);
  end;
end;

{ Kept in the order of the hours, although a logger may send them again later }
procedure TDayReadings.Add(const Reading: TReading);
const
  HalfSecond = 0.5 / SecsPerDay;
var
  I, Place: Integer;
begin
  Place := FCount;
  while (Place > 0) and (FItems[Place - 1].Moment > Reading.Moment + HalfSecond) do
    Dec(Place);
  if (Place > 0) and (Abs(FItems[Place - 1].Moment - Reading.Moment) < HalfSecond) then
  begin
    FItems[Place - 1] := Reading;
    Exit;
  end;
  if FCount = Length(FItems) then
    SetLength(FItems, FCount * 2 + 32);
  for I := FCount downto Place + 1 do
    FItems[I] := FItems[I - 1];
  FItems[Place] := Reading;
  Inc(FCount);
end;

function TDayReadings.GetItem(Index: Integer): TReading;
begin
  Result := FItems[Index];
end;

function TDayReadings.MinutesAfter(Index: Integer): Integer;
begin
  if Index >= FCount - 1 then
    Result := 0
  else
    Result := Round((FItems[Index + 1].Moment - FItems[Index].Moment) * MinsPerDay);
  if Result > 60 then
    Result := 60;
end;

end.
