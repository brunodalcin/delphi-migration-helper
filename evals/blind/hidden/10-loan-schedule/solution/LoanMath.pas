unit LoanMath;

interface

uses LoanTypes;

function RoundCents(Value: Extended): Currency;
function Installment(Loan: TLoan): Currency;
function BalanceAfter(Loan: TLoan; Paid: Integer): Currency;

implementation

uses Math;

function RoundCents(Value: Extended): Currency;
begin
  Result := Int(Value * 100 + 0.5) / 100;
end;

function Growth(Rate: Extended; Periods: Single): Extended;
var
  Base: Single;
  WideBase, WidePeriods: Extended;
begin
  Base := 1 + Rate / 100;
  WideBase := Base;
  WidePeriods := Periods;
  Result := Power(WideBase, WidePeriods);
end;

function Installment(Loan: TLoan): Currency;
var
  Principal, Factor, Rate: Extended;
begin
  if Loan.MonthlyRate = 0 then
    Result := RoundCents(Loan.Principal / Loan.Months)
  else
  begin
    Principal := Loan.Principal;
    Rate := Loan.MonthlyRate;
    Factor := Growth(Rate, Loan.Months);
    Rate := Rate / 100;
    Result := RoundCents(Principal * Rate * Factor / (Factor - 1));
  end;
end;

function BalanceAfter(Loan: TLoan; Paid: Integer): Currency;
var
  Principal, Value, Factor, Rate: Extended;
begin
  if Paid >= Loan.Months then
    Result := 0
  else if Loan.MonthlyRate = 0 then
    Result := Loan.Principal - Installment(Loan) * Paid
  else
  begin
    Principal := Loan.Principal;
    Rate := Loan.MonthlyRate;
    Factor := Growth(Rate, Paid);
    Rate := Rate / 100;
    Value := Installment(Loan);
    Result := RoundCents(Principal * Factor - Value * (Factor - 1) / Rate);
  end;
end;

end.
