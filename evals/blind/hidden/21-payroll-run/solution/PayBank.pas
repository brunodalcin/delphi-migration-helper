unit PayBank;

interface

uses Classes, PayTypes;

type
  TBankRemittance = class
  private
    FStream: TStream;
    FSequence: Integer;
    FCount: Integer;
    FTotal: Currency;
    FHash: Int64;
    procedure WriteLine(const Line: string);
  public
    constructor Create(AStream: TStream);
    procedure WriteHeader(const Company, CompanyNumber: string; PayDay: TDateTime);
    procedure WritePayment(Employee: TEmployee; Amount: Currency);
    procedure WriteTrailer;
    property Count: Integer read FCount;
    property Total: Currency read FTotal;
  end;

function DigitsOnly(const Text: string): string;

implementation

uses SysUtils, PayMoney;

const
  LineSize = 120;
  LineEnd: string = #13#10;

function DigitsOnly(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    if (Text[I] >= '0') and (Text[I] <= '9') then
      Result := Result + Text[I];
end;

constructor TBankRemittance.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

procedure TBankRemittance.WriteLine(const Line: string);
var
  Full: AnsiString;
begin
  Inc(FSequence);
  Full := AnsiString(PadRight(Line, LineSize - 6) + PadZero(FSequence, 6) + LineEnd);
  FStream.WriteBuffer(Full[1], Length(Full));
end;

procedure TBankRemittance.WriteHeader(const Company, CompanyNumber: string;
  PayDay: TDateTime);
begin
  FSequence := 0;
  FCount := 0;
  FTotal := 0;
  FHash := 0;
  WriteLine('0' + 'PAYROLL ' + PadZero(StrToInt64(DigitsOnly(CompanyNumber)), 14) +
    PadRight(AnsiUpperCase(Company), 30) + FormatDateTime('yyyymmdd', PayDay));
end;

procedure TBankRemittance.WritePayment(Employee: TEmployee; Amount: Currency);
var
  Account: string;
begin
  Account := DigitsOnly(Employee.Account);
  if Account = '' then
    raise EPayError.CreateFmt('Employee %d has no bank account', [Employee.Code]);
  WriteLine('1' + PadZero(Employee.Bank, 3) + PadZero(Employee.Branch, 5) +
    PadZero(StrToInt64(Account), 12) + PadRight(AnsiUpperCase(Employee.Name), 30) +
    PadZero(CentsOf(Amount), 13) + PadZero(Employee.Code, 8));
  Inc(FCount);
  FTotal := FTotal + Amount;
  { The bank adds branch and account of all payments and keeps ten digits. }
  FHash := (FHash + Employee.Branch + StrToInt64(Account)) mod 10000000000;
end;

procedure TBankRemittance.WriteTrailer;
begin
  WriteLine('9' + PadZero(FCount, 6) + PadZero(CentsOf(FTotal), 15) + PadZero(FHash, 10));
end;

end.
