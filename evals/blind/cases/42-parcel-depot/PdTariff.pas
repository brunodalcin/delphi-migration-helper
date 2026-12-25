unit PdTariff;

interface

uses PdTypes;

function ChargedGrams(Parcel: TParcel): Integer;
function PriceOf(Parcel: TParcel): Currency;

implementation

const
  { Up to these grams, in cents }
  Steps: array[0..4, 0..1] of Integer = ((500, 690), (1000, 850), (5000, 1420), (10000, 2150),
    (30000, 3990));
  VolumeDivisor = 6;
  CashPercent = 2;
  LowestCash = 2.50;

{ Light and big parcels pay for the space: 6 cubic centimetres count as one gram }
function ChargedGrams(Parcel: TParcel): Integer;
var
  Volume: Int64;
begin
  Volume := Int64(Parcel.Depth) * Parcel.Width * Parcel.Height div VolumeDivisor;
  Result := Parcel.Grams;
  if Volume > Result then
    Result := Volume;
end;

function PriceOf(Parcel: TParcel): Currency;
var
  I, Grams: Integer;
  Cash: Currency;
begin
  Grams := ChargedGrams(Parcel);
  Result := 0;
  for I := High(Steps) downto Low(Steps) do
    if Grams <= Steps[I, 0] then
      Result := Steps[I, 1];
  if Result = 0 then
    raise EDepotError.CreateFmt('Parcel %s is too heavy', [Parcel.Code]);
  Result := Result / 100;
  if Parcel.CashOnDelivery > 0 then
  begin
    Cash := Round(Parcel.CashOnDelivery * CashPercent);
    Cash := Cash / 100;
    if Cash < LowestCash then
      Cash := LowestCash;
    Result := Result + Cash;
  end;
end;

end.
