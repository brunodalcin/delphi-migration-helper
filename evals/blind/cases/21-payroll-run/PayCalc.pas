unit PayCalc;

interface

uses Classes, PayTypes, PayEvents, PayCalendar;

type
  TPaySlip = class
  private
    FEmployee: TEmployee;
    FEvents: TEventList;
    FHours: TMonthHours;
  public
    constructor Create(AEmployee: TEmployee);
    destructor Destroy; override;
    procedure Calculate(const AHours: TMonthHours; const Days: TMonthDays; Advance: Currency);
    property Employee: TEmployee read FEmployee;
    property Events: TEventList read FEvents;
    property Hours: TMonthHours read FHours;
  end;

function HoursText(Minutes: Integer): string;

implementation

uses SysUtils, PayMoney, PayTables;

function HoursText(Minutes: Integer): string;
begin
  Result := Format('%d:%.2d', [Minutes div 60, Minutes mod 60]);
end;

constructor TPaySlip.Create(AEmployee: TEmployee);
begin
  inherited Create;
  FEmployee := AEmployee;
  FEvents := TEventList.Create;
end;

destructor TPaySlip.Destroy;
begin
  FEvents.Free;
  inherited Destroy;
end;

procedure TPaySlip.Calculate(const AHours: TMonthHours; const Days: TMonthDays;
  Advance: Currency);
var
  Rate, Overtime, Insurance, Base: Currency;
  Missing: Integer;
begin
  FHours := AHours;
  FEvents.Clear;
  Rate := FEmployee.HourRate;
  if FEmployee.Kind = pkMonthly then
    FEvents.Add(evSalary, '30 days', FEmployee.Rate)
  else
    FEvents.Add(evSalary, HoursText(FHours.Normal), PerHour(Rate, FHours.Normal, 100));

  Overtime := PerHour(Rate, FHours.Overtime, 150);
  FEvents.Add(evOvertime, HoursText(FHours.Overtime), Overtime);
  FEvents.Add(evNight, HoursText(FHours.Night), PerHour(Rate, FHours.Night, 20));
  if Days.WorkDays > 0 then
    FEvents.Add(evWeeklyRest, IntToStr(Days.RestDays) + ' days',
      RoundCents(Overtime / Days.WorkDays * Days.RestDays));

  if (FEmployee.Kind = pkMonthly) and (FHours.DaysWorked > 0) then
  begin
    Missing := FHours.DaysWorked * DayMinutes - FHours.Normal;
    FEvents.Add(evAbsence, HoursText(Missing), PerHour(Rate, Missing, 100));
  end;

  Base := FEvents.InsuranceBase;
  Insurance := SocialInsurance(Base);
  FEvents.Add(evInsurance, '', Insurance);
  FEvents.Add(evIncomeTax, '', IncomeTax(Base - Insurance, FEmployee.Dependants));
  FEvents.Add(evFamily, IntToStr(FEmployee.Dependants),
    FamilyAllowance(Base, FEmployee.Dependants));
  FEvents.Add(evAdvance, '', Advance);
  if FEvents.Net < 0 then
    raise EPayError.CreateFmt('Employee %d would receive less than nothing',
      [FEmployee.Code]);
end;

end.
