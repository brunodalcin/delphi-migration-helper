unit Pricing;

interface

function LoadValue(NetKilos, PricePerTon: Extended): Currency;
function FreightValue(NetKilos: Extended; Kilometers: Integer): Currency;

implementation

const
  MinFreight = 80;
  RatePerTonKm = 0.21;

function WholeCents(Value: Extended): Currency;
begin
  Result := Trunc(Value * 100 + 0.000001) / 100;
end;

function LoadValue(NetKilos, PricePerTon: Extended): Currency;
var
  Tons: Extended;
begin
  Tons := NetKilos / 1000;
  Result := WholeCents(Tons * PricePerTon);
end;

function FreightValue(NetKilos: Extended; Kilometers: Integer): Currency;
var
  Tons, Rate: Extended;
begin
  Tons := NetKilos / 1000;
  Rate := RatePerTonKm;
  Result := WholeCents(Tons * Kilometers * Rate);
  if Result < MinFreight then
    Result := MinFreight;
end;

end.
