unit LoanTypes;

interface

uses SysUtils, Classes;

type
  ELoanError = class(Exception);

  TLoanCode = string[8];

  TLoan = class
  public
    Code: string;
    Principal: Currency;
    MonthlyRate: Single;
    Months: Integer;
    Status: Char;
  end;

  TLoanBook = class
  private
    FLoans: TList;
    function GetCount: Integer;
    function GetLoan(Index: Integer): TLoan;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Add(const Code: string; Principal: Currency; Rate: Single; Months: Integer): TLoan;
    property Count: Integer read GetCount;
    property Loans[Index: Integer]: TLoan read GetLoan; default;
  end;

const
  stActive = 'A';
  stSettled = 'S';

implementation

constructor TLoanBook.Create;
begin
  inherited Create;
  FLoans := TList.Create;
end;

destructor TLoanBook.Destroy;
begin
  Clear;
  FLoans.Free;
  inherited Destroy;
end;

procedure TLoanBook.Clear;
var
  I: Integer;
begin
  for I := 0 to FLoans.Count - 1 do
    TLoan(FLoans[I]).Free;
  FLoans.Clear;
end;

function TLoanBook.GetCount: Integer;
begin
  Result := FLoans.Count;
end;

function TLoanBook.GetLoan(Index: Integer): TLoan;
begin
  Result := TLoan(FLoans[Index]);
end;

function TLoanBook.Add(const Code: string; Principal: Currency; Rate: Single;
  Months: Integer): TLoan;
begin
  if Length(Code) <> 8 then
    raise ELoanError.CreateFmt('Invalid loan code %s', [Code]);
  if (Months < 1) or (Rate < 0) then
    raise ELoanError.Create('Invalid loan terms');
  Result := TLoan.Create;
  Result.Code := Code;
  Result.Principal := Principal;
  Result.MonthlyRate := Rate;
  Result.Months := Months;
  Result.Status := stActive;
  FLoans.Add(Result);
end;

end.
