unit HtFolio;

interface

uses Classes, HtTypes;

type
  TFolio = class
  private
    FCharges: TList;
    function GetCount: Integer;
    function GetCharge(Index: Integer): TCharge;
  public
    Room: Integer;
    Guest: string;
    Company: string;
    Guests: Integer;
    Arrival: Integer;
    Departure: Integer;
    Locator: string;
    LastNight: Integer;
    constructor Create;
    destructor Destroy; override;
    procedure Add(Day: Integer; Kind: TChargeKind; const Text: string; Amount: Currency);
    function Balance: Currency;
    function TotalOf(Kind: TChargeKind): Currency;
    property Count: Integer read GetCount;
    property Charges[Index: Integer]: TCharge read GetCharge; default;
  end;

implementation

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
    Charges[I].Free;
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

{ In the order of the days; in the same day, in the order of arrival }
procedure TFolio.Add(Day: Integer; Kind: TChargeKind; const Text: string; Amount: Currency);
var
  Charge: TCharge;
  Place: Integer;
begin
  Charge := TCharge.Create;
  Charge.Day := Day;
  Charge.Kind := Kind;
  Charge.Text := Text;
  if Kind = ckPayment then
    Charge.Amount := -Amount
  else
    Charge.Amount := Amount;
  Place := FCharges.Count;
  while (Place > 0) and (Charges[Place - 1].Day > Day) do
    Dec(Place);
  FCharges.Insert(Place, Charge);
end;

function TFolio.Balance: Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Result := Result + Charges[I].Amount;
end;

function TFolio.TotalOf(Kind: TChargeKind): Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Charges[I].Kind = Kind then
      Result := Result + Charges[I].Amount;
end;

end.
