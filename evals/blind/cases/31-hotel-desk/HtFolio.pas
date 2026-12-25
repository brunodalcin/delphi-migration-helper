unit HtFolio;

interface

uses Classes, HtTypes;

type
  TCharge = class
    Day: TDateTime;
    Kind: TChargeKind;
    Text: string;
    Amount: Currency;
  end;

  TFolio = class
  private
    FCharges: TList;
    function GetCount: Integer;
    function GetCharge(Index: Integer): TCharge;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(Day: TDateTime; Kind: TChargeKind; const Text: string; Amount: Currency);
    function TotalOf(Kind: TChargeKind): Currency;
    function Charges: Currency;
    function Balance: Currency;
    function TouristTax(Nights, Adults: Integer): Currency;
    procedure Print(Lines: TStrings; const Title: string);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TCharge read GetCharge; default;
  end;

implementation

uses SysUtils, HtText, HtLocale;

const
  TaxPerNight = 1.35;
  TaxedNights = 7;
  VatRates: array[TChargeKind] of Integer = (7, 19, 19, 19, 7, 0);

constructor TFolio.Create;
begin
  inherited Create;
  FCharges := TList.Create;
end;

destructor TFolio.Destroy;
var
  I: Integer;
begin
  for I := 0 to FCharges.Count - 1 do
    TCharge(FCharges[I]).Free;
  FCharges.Free;
  inherited Destroy;
end;

function TFolio.GetCount: Integer;
begin
  Result := FCharges.Count;
end;

function TFolio.GetCharge(Index: Integer): TCharge;
begin
  Result := TCharge(FCharges[Index]);
end;

{ Payments and discounts are kept with a negative sign. }
procedure TFolio.Add(Day: TDateTime; Kind: TChargeKind; const Text: string; Amount: Currency);
var
  Charge: TCharge;
begin
  if Amount < 0 then
    raise EHotelError.Create('A charge cannot be negative');
  Charge := TCharge.Create;
  FCharges.Add(Charge);
  Charge.Day := Day;
  Charge.Kind := Kind;
  Charge.Text := Text;
  Charge.Amount := RoundCents(Amount);
  if Kind in [ckDiscount, ckPayment] then
    Charge.Amount := -Charge.Amount;
end;

function TFolio.TotalOf(Kind: TChargeKind): Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Items[I].Kind = Kind then
      Result := Result + Items[I].Amount;
end;

function TFolio.Charges: Currency;
begin
  Result := Balance - TotalOf(ckPayment);
end;

function TFolio.Balance: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Result := Result + Items[I].Amount;
end;

{ The city takes the tax for one week at most. }
function TFolio.TouristTax(Nights, Adults: Integer): Currency;
begin
  if Nights > TaxedNights then
    Nights := TaxedNights;
  Result := TaxPerNight * Nights * Adults;
end;

procedure TFolio.Print(Lines: TStrings; const Title: string);
var
  I: Integer;
  Kind: TChargeKind;
  Vat: Currency;
begin
  Lines.Add(Title);
  Lines.Add(StringOfChar('-', 60));
  for I := 0 to Count - 1 do
    Lines.Add(DayText(Items[I].Day) + '  ' + PadRight(Items[I].Text, 34) +
      PadLeft(AmountText(Items[I].Amount), 14));
  Lines.Add(StringOfChar('-', 60));
  Vat := 0;
  for Kind := Low(TChargeKind) to High(TChargeKind) do
    Vat := Vat + RoundCents(TotalOf(Kind) * VatRates[Kind] / (100 + VatRates[Kind]));
  Lines.Add(PadRight('VAT included', 46) + PadLeft(AmountText(Vat), 14));
  Lines.Add(PadRight('Balance', 40) + PadLeft(MoneyText(Balance), 20));
end;

end.
