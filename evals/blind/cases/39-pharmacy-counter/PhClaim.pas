unit PhClaim;

interface

uses Classes;

type
  TClaimFile = class
  private
    FLines: TStringList;
    FTotal: Currency;
    FPharmacyNumber: string;
    procedure Emit(const Line: string);
  public
    constructor Create(const PharmacyNumber: string);
    destructor Destroy; override;
    procedure AddClaim(const Card, Licence: string; DrugCode, Quantity: Integer; Day: TDateTime;
      Amount: Currency);
    procedure SaveToFile(const FileName: string);
    property Total: Currency read FTotal;
  end;

function CardIsValid(const Card: string): Boolean;

implementation

uses SysUtils, PhTypes, PhText, PhMoney, PhDates;

const
  ClaimWidth = 60;

{ Check digit of the card, every second digit from the right counts twice }
function CardIsValid(const Card: string): Boolean;
var
  I, Digit, Sum: Integer;
  Twice: Boolean;
begin
  Sum := 0;
  Twice := False;
  for I := Length(Card) downto 1 do
  begin
    Digit := Ord(Card[I]) - Ord('0');
    if Twice then
    begin
      Digit := Digit * 2;
      if Digit > 9 then
        Dec(Digit, 9);
    end;
    Inc(Sum, Digit);
    Twice := not Twice;
  end;
  Result := (Length(Card) >= 8) and (Sum mod 10 = 0);
end;

constructor TClaimFile.Create(const PharmacyNumber: string);
begin
  inherited Create;
  FLines := TStringList.Create;
  FPharmacyNumber := OnlyDigits(PharmacyNumber);
end;

destructor TClaimFile.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TClaimFile.Emit(const Line: string);
begin
  FLines.Add(PadRight(Line, ClaimWidth - 5) + ZeroFill(FLines.Count + 1, 5));
end;

procedure TClaimFile.AddClaim(const Card, Licence: string; DrugCode, Quantity: Integer;
  Day: TDateTime; Amount: Currency);
begin
  if not CardIsValid(Card) then
    raise EPharmacyError.CreateFmt('Wrong card of the plan: %s', [Card]);
  if FLines.Count = 0 then
    Emit('H' + ZeroFill(StrToInt64(FPharmacyNumber), 14));
  Emit('C' + ZeroFill(StrToInt64(Card), 16) + PadLeft(Licence, 8) + ZeroFill(DrugCode, 6) +
    ZeroFill(Quantity, 3) + IntToStr(DayNumber(Day)) + ZeroFill(MoneyCents(Amount), 9));
  FTotal := FTotal + Amount;
end;

procedure TClaimFile.SaveToFile(const FileName: string);
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    Lines.Assign(FLines);
    if Lines.Count > 0 then
      Lines.Add(PadRight('T' + ZeroFill(Lines.Count - 1, 6) + ZeroFill(MoneyCents(FTotal), 12),
        ClaimWidth - 5) + ZeroFill(Lines.Count + 1, 5));
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

end.
