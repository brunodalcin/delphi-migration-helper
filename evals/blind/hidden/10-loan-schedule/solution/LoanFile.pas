unit LoanFile;

interface

uses LoanTypes;

procedure WriteLoans(const FileName: string; Book: TLoanBook);
procedure ReadLoans(const FileName: string; Book: TLoanBook);

implementation

uses SysUtils;

type
  TLoanRec = packed record
    Code: TLoanCode;
    Status: AnsiChar;
    Months: SmallInt;
    Rate: Single;
    Principal: Currency;
  end;

  TLoanDataFile = file of TLoanRec;

procedure WriteLoans(const FileName: string; Book: TLoanBook);
var
  F: TLoanDataFile;
  Rec: TLoanRec;
  I: Integer;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  try
    for I := 0 to Book.Count - 1 do
    begin
      FillChar(Rec, SizeOf(Rec), 0);
      Rec.Code := TLoanCode(Book[I].Code);
      Rec.Status := AnsiChar(Book[I].Status);
      Rec.Months := Book[I].Months;
      Rec.Rate := Book[I].MonthlyRate;
      Rec.Principal := Book[I].Principal;
      Write(F, Rec);
    end;
  finally
    CloseFile(F);
  end;
end;

procedure ReadLoans(const FileName: string; Book: TLoanBook);
var
  F: TLoanDataFile;
  Rec: TLoanRec;
begin
  Book.Clear;
  AssignFile(F, FileName);
  Reset(F);
  try
    while not Eof(F) do
    begin
      Read(F, Rec);
      Book.Add(string(Rec.Code), Rec.Principal, Rec.Rate, Rec.Months).Status := Char(Rec.Status);
    end;
  finally
    CloseFile(F);
  end;
end;

end.
