unit LoanSchedule;

interface

procedure ClearLoans;
procedure AddLoan(const Code: string; Principal: Currency; Rate: Single; Months: Integer);
procedure SettleLoan(const Code: string);
function LoanCount: Integer;
function LoanInstallment(const Code: string): Currency;
function LoanBalance(const Code: string; Paid: Integer): Currency;
function LoanSummary(const Code: string): string;
procedure SaveLoans(const FileName: string);
procedure LoadLoans(const FileName: string);

implementation

uses LoanTypes, LoanMath, LoanKeys, LoanFile;

var
  Book: TLoanBook;

function Need(const Code: string): TLoan;
begin
  Result := FindLoan(Book, Code);
  if Result = nil then
    raise ELoanError.CreateFmt('Loan %s not found', [Code]);
end;

function MoneyText(Value: Currency): string;
begin
  Str(Value:0:2, Result);
end;

procedure ClearLoans;
begin
  Book.Clear;
end;

procedure AddLoan(const Code: string; Principal: Currency; Rate: Single; Months: Integer);
begin
  if FindLoan(Book, Code) <> nil then
    raise ELoanError.CreateFmt('Loan %s already exists', [Code]);
  Book.Add(Code, Principal, Rate, Months);
end;

procedure SettleLoan(const Code: string);
begin
  Need(Code).Status := stSettled;
end;

function LoanCount: Integer;
begin
  Result := Book.Count;
end;

function LoanInstallment(const Code: string): Currency;
begin
  Result := Installment(Need(Code));
end;

function LoanBalance(const Code: string; Paid: Integer): Currency;
var
  Loan: TLoan;
begin
  Loan := Need(Code);
  if Loan.Status = stSettled then
    Result := 0
  else
    Result := BalanceAfter(Loan, Paid);
end;

function LoanSummary(const Code: string): string;
var
  Loan: TLoan;
begin
  Loan := Need(Code);
  Result := Loan.Code + ' ' + Loan.Status + ' ' + MoneyText(Loan.Principal) + ' ' +
    MoneyText(Installment(Loan));
end;

procedure SaveLoans(const FileName: string);
begin
  WriteLoans(FileName, Book);
end;

procedure LoadLoans(const FileName: string);
begin
  ReadLoans(FileName, Book);
end;

initialization
  Book := TLoanBook.Create;

finalization
  Book.Free;

end.
