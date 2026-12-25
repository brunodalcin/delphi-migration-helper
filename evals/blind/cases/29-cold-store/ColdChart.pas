unit ColdChart;

interface

uses ColdReadings;

{ A line for each hour: the average is '#' between the coldest and the warmest limit of the
  paper, and the limits of the place are '|' }
function DayChart(Readings: TDayReadings): string;

implementation

uses SysUtils, ColdTypes;

const
  Eol = #13#10;
  ChartWidth = 41;             { one degree each }
  Coldest = -30;

function ColumnOf(Tenths: Integer): Integer;
begin
  if Tenths >= 0 then
    Result := (Tenths + 5) div 10
  else
    Result := -((5 - Tenths) div 10);
  Result := Result - Coldest + 1;
  if Result < 1 then
    Result := 1;
  if Result > ChartWidth then
    Result := ChartWidth;
end;

function HourLine(Readings: TDayReadings; Hour: Integer): string;
var
  I, Count, Sum, Average: Integer;
  Paper: string;
begin
  Count := 0;
  Sum := 0;
  for I := 0 to Readings.Count - 1 do
    if not Readings[I].Fault and
      (Trunc(Frac(Readings[I].Moment) * 24 + 0.0001) = Hour) then
    begin
      Inc(Count);
      Inc(Sum, Readings[I].Tenths);
    end;
  SetLength(Paper, ChartWidth);
  FillChar(Paper[1], ChartWidth, '.');
  Paper[ColumnOf(Readings.Place.Lowest)] := '|';
  Paper[ColumnOf(Readings.Place.Highest)] := '|';
  Result := Format('%.2d %s', [Hour, Paper]);
  if Count = 0 then
    Exit;
  Average := Sum div Count;
  Paper[ColumnOf(Average)] := '#';
  Result := Format('%.2d %s %6s', [Hour, Paper, DegreesText(Average)]);
end;

function DayChart(Readings: TDayReadings): string;
var
  Hour: Integer;
begin
  Result := Readings.Place.Name + ' ' + Copy(StampText(Readings.Day), 1, 10) + Eol;
  for Hour := 0 to 23 do
    Result := Result + HourLine(Readings, Hour) + Eol;
end;

end.
