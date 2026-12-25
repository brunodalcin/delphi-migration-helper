unit PayTypes;

interface

uses SysUtils, Classes;

type
  EPayError = class(Exception);

  TPayKind = (pkMonthly, pkHourly);

  TEmployee = class
  private
    FCode: Integer;
    FName: string;
    FKind: TPayKind;
    FRate: Currency;
    FDependants: Integer;
    FBank: Integer;
    FBranch: Integer;
    FAccount: string;
  public
    constructor Create(ACode: Integer; const AName: string; AKind: TPayKind; ARate: Currency);
    function HourRate: Currency;
    procedure SetBankAccount(ABank, ABranch: Integer; const AAccount: string);
    property Code: Integer read FCode;
    property Name: string read FName;
    property Kind: TPayKind read FKind;
    property Rate: Currency read FRate;
    property Dependants: Integer read FDependants write FDependants;
    property Bank: Integer read FBank;
    property Branch: Integer read FBranch;
    property Account: string read FAccount;
  end;

  { Minutes of one employee in the month, already split by kind of hour }
  TMonthHours = record
    Normal: Integer;
    Overtime: Integer;
    Night: Integer;
    DaysWorked: Integer;
  end;

const
  MonthHoursDivisor = 220;
  DayMinutes = 480;

function PeriodOf(Year, Month: Word): Integer;

implementation

constructor TEmployee.Create(ACode: Integer; const AName: string; AKind: TPayKind;
  ARate: Currency);
begin
  inherited Create;
  if ACode <= 0 then
    raise EPayError.CreateFmt('Invalid employee code %d', [ACode]);
  if Trim(AName) = '' then
    raise EPayError.CreateFmt('Employee %d has no name', [ACode]);
  if ARate <= 0 then
    raise EPayError.CreateFmt('Employee %d has no salary', [ACode]);
  FCode := ACode;
  FName := Trim(AName);
  FKind := AKind;
  FRate := ARate;
end;

function TEmployee.HourRate: Currency;
begin
  if FKind = pkHourly then
    Result := FRate
  else
    Result := FRate / MonthHoursDivisor;
end;

procedure TEmployee.SetBankAccount(ABank, ABranch: Integer; const AAccount: string);
begin
  FBank := ABank;
  FBranch := ABranch;
  FAccount := AAccount;
end;

function PeriodOf(Year, Month: Word): Integer;
begin
  Result := Year * 100 + Month;
end;

end.
