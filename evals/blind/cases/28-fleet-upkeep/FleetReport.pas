unit FleetReport;

interface

uses FleetStore;

function MoneyText(Value: Currency): string;
function DayText(Day: TDateTime): string;

{ What each vehicle cost in the period, with the cost of each km }
function CostReport(Store: TFleetStore; FromDay, ToDay: TDateTime): string;
function DueReport(Store: TFleetStore; Today: TDateTime; Ahead: Integer): string;

implementation

uses SysUtils, FleetModel, FleetPlans;

const
  Eol = #13#10;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

function DayText(Day: TDateTime): string;
begin
  if Day = 0 then
    Result := '-'
  else
    Result := FormatDateTime('dd"."mm"."yyyy', Day);
end;

function CostReport(Store: TFleetStore; FromDay, ToDay: TDateTime): string;
var
  I, J, Services, First, Last: Integer;
  Vehicle: TVehicle;
  Service: TService;
  Sum, All: Currency;
begin
  Result := 'Costs from ' + DayText(FromDay) + ' to ' + DayText(ToDay) + Eol;
  All := 0;
  for I := 0 to Store.Count - 1 do
  begin
    if not (Store[I] is TVehicle) then
      Continue;
    Vehicle := TVehicle(Store[I]);
    Sum := 0;
    Services := 0;
    First := 0;
    Last := 0;
    for J := 0 to Store.Count - 1 do
      if Store[J] is TService then
      begin
        Service := TService(Store[J]);
        if (Service.Vehicle <> Vehicle.Id) or (Trunc(Service.Day) < Trunc(FromDay)) or
          (Trunc(Service.Day) > Trunc(ToDay)) then
          Continue;
        Inc(Services);
        Sum := Sum + Service.Cost;
        if (Services = 1) or (Service.Odometer < First) then
          First := Service.Odometer;
        if Service.Odometer > Last then
          Last := Service.Odometer;
      end;
    if Services = 0 then
      Continue;
    Result := Result + Format('%s %-22s %3d %12s', [Vehicle.Plate, Copy(Vehicle.Model, 1, 22),
      Services, MoneyText(Sum)]);
    if Last > First then
      Result := Result + ' ' + MoneyText(Sum / (Last - First)) + '/km';
    Result := Result + Eol;
    All := All + Sum;
  end;
  Result := Result + 'Total ' + MoneyText(All) + Eol;
end;

function DueReport(Store: TFleetStore; Today: TDateTime; Ahead: Integer): string;
var
  I, J: Integer;
  Vehicle: TVehicle;
  Dues: TDues;
begin
  Result := '';
  for I := 0 to Store.Count - 1 do
  begin
    if not (Store[I] is TVehicle) then
      Continue;
    Vehicle := TVehicle(Store[I]);
    Dues := DuesOf(Store, Vehicle, Today, Ahead);
    for J := 0 to High(Dues) do
    begin
      Result := Result + Vehicle.Plate + ' ' + Format('%-9s', [KindTexts[Dues[J].Kind]]);
      if Dues[J].Odometer > 0 then
        Result := Result + Format('%8d km', [Dues[J].Odometer])
      else
        Result := Result + Format('%11s', ['-']);
      Result := Result + ' ' + DayText(Dues[J].Day);
      if Dues[J].Late then
        Result := Result + ' LATE';
      Result := Result + Eol;
    end;
  end;
  if Result = '' then
    Result := 'Nothing to do' + Eol;
end;

end.
