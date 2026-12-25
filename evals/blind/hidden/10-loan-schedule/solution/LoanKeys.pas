unit LoanKeys;

interface

uses LoanTypes;

function FindLoan(Book: TLoanBook; const Code: string): TLoan;

implementation

function FindLoan(Book: TLoanBook; const Code: string): TLoan;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Book.Count - 1 do
    if Book[I].Code = Code then
    begin
      Result := Book[I];
      Break;
    end;
end;

end.
