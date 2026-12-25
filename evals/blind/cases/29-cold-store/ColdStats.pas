unit ColdStats;

interface

uses ColdReadings;

type
  TDayStats = record
    Good: Integer;             { readings without a fault }
    Faults: Integer;
    Lowest: Integer;
    Highest: Integer;
    Average: Double;           { degrees, by the minutes that each reading was valid }
    Kinetic: Double;           { mean kinetic temperature, for medicines }
    Outside: Integer;          { minutes }
    DoorOpen: Integer;         { minutes }
  end;

function StatsOf(Readings: TDayReadings): TDayStats;

implementation

const
  Zero = 273.15;
  HeatOverGas = 10000;         { activation energy by the constant of gases }

function StatsOf(Readings: TDayReadings): TDayStats;
var
  I, Minutes, Total: Integer;
  Sum, Rates: Double;
begin
  FillChar(Result, SizeOf(Result), 0);
  Sum := 0;
  Rates := 0;
  Total := 0;
  for I := 0 to Readings.Count - 1 do
  begin
    Minutes := Readings.MinutesAfter(I);
    if Readings[I].DoorOpen then
      Inc(Result.DoorOpen, Minutes);
    if Readings[I].Fault then
    begin
      Inc(Result.Faults);
      Continue;
    end;
    if (Result.Good = 0) or (Readings[I].Tenths < Result.Lowest) then
      Result.Lowest := Readings[I].Tenths;
    if (Result.Good = 0) or (Readings[I].Tenths > Result.Highest) then
      Result.Highest := Readings[I].Tenths;
    Inc(Result.Good);
    if not Readings.Place.IsInside(Readings[I].Tenths) then
      Inc(Result.Outside, Minutes);
    { The last reading of the day counts as one minute. }
    if Minutes = 0 then
      Minutes := 1;
    Inc(Total, Minutes);
    Sum := Sum + Readings[I].Tenths / 10 * Minutes;
    Rates := Rates + Exp(-HeatOverGas / (Readings[I].Tenths / 10 + Zero)) * Minutes;
  end;
  if Total > 0 then
  begin
    Result.Average := Sum / Total;
    Result.Kinetic := HeatOverGas / -Ln(Rates / Total) - Zero;
  end;
end;

end.
