unit LibLoans;

interface

uses Classes, LibTypes;

type
  TLoanList = class
  private
    FLoans: TList;
    function GetCount: Integer;
    function GetLoan(Index: Integer): TLoan;
    function OpenLoan(Book: TBook; Reader: TReader): TLoan;
    function DueDay(Reader: TReader; From: TDateTime): TDateTime;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function CopiesInUse(Book: TBook): Integer;
    function LoansOf(Reader: TReader): Integer;
    function Lend(Book: TBook; Reader: TReader; Day: TDateTime): TLoan;
    procedure Renew(Book: TBook; Reader: TReader; Day: TDateTime);

    { Returns the fine, that is added to the debt of the reader }
    function TakeBack(Book: TBook; Reader: TReader; Day: TDateTime): Currency;
    property Count: Integer read GetCount;
    property Loans[Index: Integer]: TLoan read GetLoan; default;
  end;

implementation

uses SysUtils, LibFines;

const
  LoanDays: array[Boolean] of Integer = (14, 28);
  LoanLimit: array[Boolean] of Integer = (3, 6);
  RenewalLimit = 2;

constructor TLoanList.Create;
begin
  inherited Create;
  FLoans := TList.Create;
end;

destructor TLoanList.Destroy;
begin
  Clear;
  FLoans.Free;
  inherited Destroy;
end;

procedure TLoanList.Clear;
var
  I: Integer;
begin
  for I := 0 to FLoans.Count - 1 do
    TLoan(FLoans[I]).Free;
  FLoans.Clear;
end;

function TLoanList.GetCount: Integer;
begin
  Result := FLoans.Count;
end;

function TLoanList.GetLoan(Index: Integer): TLoan;
begin
  Result := TLoan(FLoans[Index]);
end;

function TLoanList.OpenLoan(Book: TBook; Reader: TReader): TLoan;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Loans[I];
    if (Result.Book = Book) and (Result.Reader = Reader) then
      Exit;
  end;
  Result := nil;
end;

{ The library does not open on Sundays. }
function TLoanList.DueDay(Reader: TReader; From: TDateTime): TDateTime;
begin
  Result := Trunc(From) + LoanDays[Reader.Teacher];
  if DayOfWeek(Result) = 1 then
    Result := Result + 1;
end;

function TLoanList.CopiesInUse(Book: TBook): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Loans[I].Book = Book then
      Inc(Result);
end;

function TLoanList.LoansOf(Reader: TReader): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Loans[I].Reader = Reader then
      Inc(Result);
end;

function TLoanList.Lend(Book: TBook; Reader: TReader; Day: TDateTime): TLoan;
begin
  if Reader.Debt > 0 then
    raise ELibraryError.CreateFmt('%s has to pay %s first', [Reader.Name,
      MoneyText(Reader.Debt)]);
  if CopiesInUse(Book) >= Book.Copies then
    raise ELibraryError.CreateFmt('All copies of %s are lent', [Book.Title]);
  if LoansOf(Reader) >= LoanLimit[Reader.Teacher] then
    raise ELibraryError.CreateFmt('%s has %d books already', [Reader.Name, LoansOf(Reader)]);
  if OpenLoan(Book, Reader) <> nil then
    raise ELibraryError.CreateFmt('%s has this book already', [Reader.Name]);
  Result := TLoan.Create;
  Result.Book := Book;
  Result.Reader := Reader;
  Result.Lent := Trunc(Day);
  Result.Due := DueDay(Reader, Day);
  FLoans.Add(Result);
end;

procedure TLoanList.Renew(Book: TBook; Reader: TReader; Day: TDateTime);
var
  Loan: TLoan;
begin
  Loan := OpenLoan(Book, Reader);
  if Loan = nil then
    raise ELibraryError.CreateFmt('%s does not have this book', [Reader.Name]);
  if (Trunc(Day) > Loan.Due) or (Loan.Renewals >= RenewalLimit) then
    raise ELibraryError.CreateFmt('%s cannot renew this book', [Reader.Name]);
  Inc(Loan.Renewals);
  Loan.Due := DueDay(Reader, Day);
end;

function TLoanList.TakeBack(Book: TBook; Reader: TReader; Day: TDateTime): Currency;
var
  Loan: TLoan;
begin
  Loan := OpenLoan(Book, Reader);
  if Loan = nil then
    raise ELibraryError.CreateFmt('%s does not have this book', [Reader.Name]);
  Result := FineFor(Loan.Due, Day, Reader.Teacher);
  Reader.Debt := Reader.Debt + Result;
  FLoans.Remove(Loan);
  Loan.Free;
end;

end.
