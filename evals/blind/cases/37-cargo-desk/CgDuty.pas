unit CgDuty;

interface

uses CgManifest, CgTariff, CgCountries;

type
  TDutyResult = record
    Value: Int64;
    Duty: Int64;
    Tax: Int64;
  end;

{ All in cents; fractions of a cent are dropped for each kind of goods. }
function DutyOf(Container: TContainer; Tariff: TTariff; Countries: TCountries): TDutyResult;

implementation

const
  TaxRate = 160;       { tenths of a percent }
  FreeLimit = 2200;    { less than this is not worth the paper }

function DutyOf(Container: TContainer; Tariff: TTariff; Countries: TCountries): TDutyResult;
var
  I: Integer;
  Rate: Integer;
begin
  Result.Value := Container.Value;
  Result.Duty := 0;
  Result.Tax := 0;
  for I := 0 to High(Container.Goods) do
  begin
    Rate := Tariff.RateOf(Container.Goods[I].Code, Countries.AreaOf(Container.Origin));
    Inc(Result.Duty, Container.Goods[I].Value * Rate div 1000);
  end;
  if Result.Duty < FreeLimit then
    Result.Duty := 0;
  Result.Tax := (Result.Value + Result.Duty) * TaxRate div 1000;
end;

end.
