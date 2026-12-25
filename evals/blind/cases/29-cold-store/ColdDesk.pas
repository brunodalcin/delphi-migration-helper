unit ColdDesk;

interface

{ Folder is where the files of the days are; empty is the current one. }
procedure OpenStore(const Folder: string);
procedure AddPlace(Address: Integer; const Name: string; Lowest, Highest: Double;
  ToleranceMinutes: Integer);
procedure SavePlaces(const FileName: string);
procedure LoadPlaces(const FileName: string);
function PlaceName(Address: Integer): string;

{ What the gateway received. Returns a text with the numbers of readings, names and frames
  with errors. }
function ImportCapture(const FileName: string): string;

{ Adds to the file for the gateway. Clock can be zero. }
procedure RequestReadings(const FileName: string; Clock: TDateTime);

function DaySummary(Address: Integer; Day: TDateTime): string;
function DayChartText(Address: Integer; Day: TDateTime): string;

{ The alarms of all places on a day. The command runs once, with the first of them. }
function AlarmsOf(Day: TDateTime; const Command: string): string;

implementation

uses SysUtils, Classes, ColdTypes, ColdPlaces, ColdReadings, ColdImport, ColdStats,
  ColdAlarms, ColdChart, AlarmRun;

const
  Eol = #13#10;

var
  Places: TPlaceList;
  StoreFolder: string;

procedure OpenStore(const Folder: string);
begin
  Places.Clear;
  StoreFolder := Folder;
  while (StoreFolder <> '') and (StoreFolder[Length(StoreFolder)] = '\') do
    SetLength(StoreFolder, Length(StoreFolder) - 1);
end;

procedure AddPlace(Address: Integer; const Name: string; Lowest, Highest: Double;
  ToleranceMinutes: Integer);
begin
  Places.Add(Address, Name, Round(Lowest * 10), Round(Highest * 10), ToleranceMinutes);
end;

procedure SavePlaces(const FileName: string);
begin
  Places.SaveToFile(FileName);
end;

procedure LoadPlaces(const FileName: string);
begin
  Places.LoadFromFile(FileName);
end;

function PlaceName(Address: Integer): string;
begin
  Result := Places.Find(Address).Name;
end;

function ImportCapture(const FileName: string): string;
var
  Done: TImportResult;
begin
  Done := ImportLine(Places, FileName, StoreFolder);
  Result := Format('%d readings, %d names, %d damaged', [Done.Readings, Done.Names, Done.Damaged]);
end;

procedure RequestReadings(const FileName: string; Clock: TDateTime);
begin
  WriteRequests(Places, FileName, Clock);
end;

function TenthsOf(Degrees: Double): Integer;
begin
  Result := Round(Degrees * 10);
end;

function DaySummary(Address: Integer; Day: TDateTime): string;
var
  Readings: TDayReadings;
  Stats: TDayStats;
begin
  Readings := TDayReadings.Create(Places.Find(Address), Day, StoreFolder);
  try
    Stats := StatsOf(Readings);
    Result := Readings.Place.Name + ' ' + Copy(StampText(Day), 1, 10) + Eol;
    if Stats.Good = 0 then
      Result := Result + 'No readings' + Eol
    else
      Result := Result + Format('Readings %d, faults %d', [Stats.Good, Stats.Faults]) + Eol +
        'Lowest ' + DegreesText(Stats.Lowest) + ', highest ' + DegreesText(Stats.Highest) + Eol +
        'Average ' + DegreesText(TenthsOf(Stats.Average)) + ', kinetic ' +
        DegreesText(TenthsOf(Stats.Kinetic)) + Eol +
        Format('Outside %d minutes, door open %d minutes', [Stats.Outside, Stats.DoorOpen]) + Eol;
  finally
    Readings.Free;
  end;
end;

function DayChartText(Address: Integer; Day: TDateTime): string;
var
  Readings: TDayReadings;
begin
  Readings := TDayReadings.Create(Places.Find(Address), Day, StoreFolder);
  try
    Result := DayChart(Readings);
  finally
    Readings.Free;
  end;
end;

function AlarmsOf(Day: TDateTime; const Command: string): string;
var
  Alarms: TList;
  Readings: TDayReadings;
  I, J: Integer;
  Text: string;
begin
  Result := '';
  Alarms := TList.Create;
  try
    for I := 0 to Places.Count - 1 do
    begin
      Readings := TDayReadings.Create(Places[I], Day, StoreFolder);
      try
        FindAlarms(Readings, Alarms);
        for J := 0 to Alarms.Count - 1 do
        begin
          Text := AlarmText(Places[I].Name, TAlarm(Alarms[J]));
          if Result = '' then
            RunAlarmProgram(Command, Text);
          Result := Result + Text + Eol;
        end;
      finally
        for J := 0 to Alarms.Count - 1 do
          TAlarm(Alarms[J]).Free;
        Alarms.Clear;
        Readings.Free;
      end;
    end;
  finally
    Alarms.Free;
  end;
end;

initialization
  Places := TPlaceList.Create;

finalization
  Places.Free;

end.
