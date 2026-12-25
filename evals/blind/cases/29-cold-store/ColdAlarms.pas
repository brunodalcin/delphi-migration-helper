unit ColdAlarms;

interface

uses Classes, ColdReadings;

type
  TAlarmKind = (akTemperature, akDoor, akFault);

  TAlarm = class
  public
    Kind: TAlarmKind;
    Start: TDateTime;
    Minutes: Integer;
    Worst: Integer;            { the temperature that is farthest from the limits }
  end;

{ Puts in the list the alarms of a day, that the caller frees. Temperature: outside of the
  limits for longer than the tolerance. Door: open for longer than DoorMinutes. Fault: two
  readings or more without the probe. }
procedure FindAlarms(Readings: TDayReadings; Alarms: TList);
function AlarmText(const Place: string; Alarm: TAlarm): string;

implementation

uses SysUtils, ColdTypes;

const
  DoorMinutes = 10;

function InAlarm(Readings: TDayReadings; Index: Integer; Kind: TAlarmKind): Boolean;
begin
  case Kind of
    akTemperature:
      Result := not Readings[Index].Fault and not Readings.Place.IsInside(Readings[Index].Tenths);
    akDoor:
      Result := Readings[Index].DoorOpen;
  else
    Result := Readings[Index].Fault;
  end;
end;

function Distance(Readings: TDayReadings; Tenths: Integer): Integer;
begin
  if Tenths > Readings.Place.Highest then
    Result := Tenths - Readings.Place.Highest
  else
    Result := Readings.Place.Lowest - Tenths;
end;

procedure FindKind(Readings: TDayReadings; Kind: TAlarmKind; Alarms: TList);
var
  I, First, Minutes, Worst, Limit: Integer;
  Alarm: TAlarm;
begin
  case Kind of
    akTemperature: Limit := Readings.Place.Tolerance;
    akDoor: Limit := DoorMinutes;
  else
    Limit := 0;
  end;
  I := 0;
  while I < Readings.Count do
  begin
    if not InAlarm(Readings, I, Kind) then
    begin
      Inc(I);
      Continue;
    end;
    First := I;
    Minutes := 0;
    Worst := Readings[I].Tenths;
    while (I < Readings.Count) and InAlarm(Readings, I, Kind) do
    begin
      Inc(Minutes, Readings.MinutesAfter(I));
      if Distance(Readings, Readings[I].Tenths) > Distance(Readings, Worst) then
        Worst := Readings[I].Tenths;
      Inc(I);
    end;
    if (Minutes <= Limit) or ((Kind = akFault) and (I - First < 2)) then
      Continue;
    Alarm := TAlarm.Create;
    Alarm.Kind := Kind;
    Alarm.Start := Readings[First].Moment;
    Alarm.Minutes := Minutes;
    Alarm.Worst := Worst;
    Alarms.Add(Alarm);
  end;
end;

procedure FindAlarms(Readings: TDayReadings; Alarms: TList);
var
  Kind: TAlarmKind;
begin
  for Kind := Low(TAlarmKind) to High(TAlarmKind) do
    FindKind(Readings, Kind, Alarms);
end;

function AlarmText(const Place: string; Alarm: TAlarm): string;
begin
  case Alarm.Kind of
    akTemperature: Result := DegreesText(Alarm.Worst) + ' degrees';
    akDoor: Result := 'door open';
  else
    Result := 'probe without signal';
  end;
  Result := Format('%s: %s for %d minutes since %s', [Place, Result, Alarm.Minutes,
    StampText(Alarm.Start)]);
end;

end.
