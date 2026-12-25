unit PayTables;

interface

{ Contribution to social insurance, progressive by brackets, with a ceiling }
function SocialInsurance(Base: Currency): Currency;

{ Income tax over the pay already without social insurance }
function IncomeTax(Base: Currency; Dependants: Integer): Currency;

function FamilyAllowance(Base: Currency; Dependants: Integer): Currency;

implementation

uses PayMoney;

type
  TBracket = record
    Limit: Currency;
    Percent: Currency;
    Deduct: Currency;
  end;

const
  InsuranceBrackets: array[0..3] of TBracket = (
    (Limit: 1412.00; Percent: 7.5; Deduct: 0),
    (Limit: 2666.68; Percent: 9; Deduct: 0),
    (Limit: 4000.03; Percent: 12; Deduct: 0),
    (Limit: 7786.02; Percent: 14; Deduct: 0));
  TaxBrackets: array[0..4] of TBracket = (
    (Limit: 2259.20; Percent: 0; Deduct: 0),
    (Limit: 2826.65; Percent: 7.5; Deduct: 169.44),
    (Limit: 3751.05; Percent: 15; Deduct: 381.44),
    (Limit: 4664.68; Percent: 22.5; Deduct: 662.77),
    (Limit: 99999999; Percent: 27.5; Deduct: 896.00));
  DependantDeduction = 189.59;
  AllowanceLimit = 1819.26;
  AllowanceValue = 62.04;

function SocialInsurance(Base: Currency): Currency;
var
  I: Integer;
  Floor, Part: Currency;
begin
  Result := 0;
  Floor := 0;
  for I := Low(InsuranceBrackets) to High(InsuranceBrackets) do
  begin
    if Base <= Floor then
      Break;
    if Base > InsuranceBrackets[I].Limit then
      Part := InsuranceBrackets[I].Limit - Floor
    else
      Part := Base - Floor;
    Result := Result + PercentOf(Part, InsuranceBrackets[I].Percent);
    Floor := InsuranceBrackets[I].Limit;
  end;
end;

function IncomeTax(Base: Currency; Dependants: Integer): Currency;
var
  I: Integer;
begin
  Base := Base - DependantDeduction * Dependants;
  Result := 0;
  for I := Low(TaxBrackets) to High(TaxBrackets) do
    if Base <= TaxBrackets[I].Limit then
    begin
      Result := PercentOf(Base, TaxBrackets[I].Percent) - TaxBrackets[I].Deduct;
      Break;
    end;
  if Result < 10 then
    Result := 0;
end;

function FamilyAllowance(Base: Currency; Dependants: Integer): Currency;
begin
  if Base <= AllowanceLimit then
    Result := AllowanceValue * Dependants
  else
    Result := 0;
end;

end.
