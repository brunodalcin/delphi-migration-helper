unit FleetPlans;

interface

uses FleetModel, FleetStore;

type
  { When a service has to be done again }
  TPlan = record
    Distance: Integer;       { km, 0 when it does not depend on it }
    Days: Integer;
  end;

  TDue = record
    Kind: TServiceKind;
    Odometer: Integer;       { 0 when only the day counts }
    Day: TDateTime;          { 0 when only the distance counts }
    Late: Boolean;
  end;

  TDues = array of TDue;

function PlanFor(Vehicle: TVehicle; Kind: TServiceKind): TPlan;

{ What is late or falls due in the next Ahead days or, by the average of each day since the
  vehicle was bought, in the distance it runs in them }
function DuesOf(Store: TFleetStore; Vehicle: TVehicle; Today: TDateTime; Ahead: Integer): TDues;

{ km in each day since the vehicle was bought }
function DailyDistance(Vehicle: TVehicle; Today: TDateTime): Double;

implementation

const
  Plans: array[TServiceKind] of TPlan = (
    (Distance: 10000; Days: 180),
    (Distance: 45000; Days: 0),
    (Distance: 30000; Days: 0),
    (Distance: 20000; Days: 365),
    (Distance: 0; Days: 0));

{ Diesel vehicles run more between two changes of oil, electric ones have none. }
function PlanFor(Vehicle: TVehicle; Kind: TServiceKind): TPlan;
begin
  Result := Plans[Kind];
  if Kind = skOil then
    case Vehicle.Fuel of
      fuDiesel: Result.Distance := 15000;
      fuElectric:
        begin
          Result.Distance := 0;
          Result.Days := 0;
        end;
    end;
end;

function DailyDistance(Vehicle: TVehicle; Today: TDateTime): Double;
var
  Days: Integer;
begin
  Days := Trunc(Today) - Trunc(Vehicle.Bought);
  if (Vehicle.Bought = 0) or (Days <= 0) then
    Result := 0
  else
    Result := Vehicle.Odometer / Days;
end;

function DuesOf(Store: TFleetStore; Vehicle: TVehicle; Today: TDateTime; Ahead: Integer): TDues;
var
  Kind: TServiceKind;
  Plan: TPlan;
  Last: TService;
  Due: TDue;
  Reach: Integer;
  Included: Boolean;
begin
  SetLength(Result, 0);
  if Vehicle.Situation = siSold then
    Exit;
  Reach := Vehicle.Odometer + Trunc(DailyDistance(Vehicle, Today) * Ahead);
  for Kind := Low(TServiceKind) to High(TServiceKind) do
  begin
    Plan := PlanFor(Vehicle, Kind);
    if (Plan.Distance = 0) and (Plan.Days = 0) then
      Continue;
    Last := Store.LastService(Vehicle, Kind);
    Due.Kind := Kind;
    Due.Odometer := 0;
    Due.Day := 0;
    if Plan.Distance > 0 then
    begin
      Due.Odometer := Plan.Distance;
      if Last <> nil then
        Due.Odometer := Last.Odometer + Plan.Distance;
    end;
    if Plan.Days > 0 then
    begin
      Due.Day := Trunc(Vehicle.Bought) + Plan.Days;
      if Last <> nil then
        Due.Day := Trunc(Last.Day) + Plan.Days;
    end;
    Due.Late := ((Due.Odometer > 0) and (Vehicle.Odometer > Due.Odometer)) or
      ((Due.Day > 0) and (Trunc(Today) > Due.Day));
    Included := Due.Late or ((Due.Odometer > 0) and (Reach >= Due.Odometer)) or
      ((Due.Day > 0) and (Trunc(Today) + Ahead >= Due.Day));
    if Included then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Due;
    end;
  end;
end;

end.
