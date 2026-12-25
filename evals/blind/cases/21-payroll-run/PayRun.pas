unit PayRun;

interface

procedure OpenPayroll(const Company, CompanyNumber: string; Year, Month: Word);
procedure ClosePayroll;
procedure LoadStaff(const FileName: string);
procedure LoadPunches(const FileName: string);
procedure AddAdvance(EmployeeCode: Integer; Amount: Currency);
procedure RunPayroll;
function StaffCount: Integer;
function GrossPay(EmployeeCode: Integer): Currency;
function NetPay(EmployeeCode: Integer): Currency;
function EventAmount(EmployeeCode, EventCode: Integer): Currency;
function SlipText(EmployeeCode: Integer): string;
procedure WriteBankFile(const FileName: string);
procedure SaveHistory(const FileName: string);
function HistoryHourAverage(const FileName: string; EmployeeCode: Integer): Double;
function HistoryBestMonth(const FileName: string; EmployeeCode: Integer): Integer;

implementation

uses SysUtils, Classes, PayTypes, PayStaff, PayCalendar, PayTimesheet, PayEvents, PayCalc,
  PaySlipText, PayBank, PayHistory;

type
  TAdvance = class
    Code: Integer;
    Amount: Currency;
  end;

var
  CompanyName: string;
  CompanyId: string;
  RunYear, RunMonth: Word;
  Staff: TStaff;
  Timesheet: TTimesheet;
  Slips: TList;
  Advances: TList;

procedure NeedOpen;
begin
  if Staff = nil then
    raise EPayError.Create('No payroll is open');
end;

procedure FreeSlips;
var
  I: Integer;
begin
  for I := 0 to Slips.Count - 1 do
    TPaySlip(Slips[I]).Free;
  Slips.Clear;
end;

procedure ClosePayroll;
var
  I: Integer;
begin
  FreeSlips;
  for I := 0 to Advances.Count - 1 do
    TAdvance(Advances[I]).Free;
  Advances.Clear;
  FreeAndNil(Timesheet);
  FreeAndNil(Staff);
end;

procedure OpenPayroll(const Company, CompanyNumber: string; Year, Month: Word);
begin
  if (Month < 1) or (Month > 12) then
    raise EPayError.CreateFmt('Invalid month %d', [Month]);
  ClosePayroll;
  CompanyName := Company;
  CompanyId := CompanyNumber;
  RunYear := Year;
  RunMonth := Month;
  Staff := TStaff.Create;
  Timesheet := TTimesheet.Create(Year, Month);
  ClearHolidays;
  AddYearHolidays(Year);
  if Month = 12 then
    AddYearHolidays(Year + 1);
end;

procedure LoadStaff(const FileName: string);
begin
  NeedOpen;
  Staff.LoadFromFile(FileName);
end;

procedure LoadPunches(const FileName: string);
begin
  NeedOpen;
  Timesheet.LoadFromFile(FileName);
end;

procedure AddAdvance(EmployeeCode: Integer; Amount: Currency);
var
  Advance: TAdvance;
begin
  NeedOpen;
  Staff.Get(EmployeeCode);
  Advance := TAdvance.Create;
  Advance.Code := EmployeeCode;
  Advance.Amount := Amount;
  Advances.Add(Advance);
end;

function AdvanceOf(EmployeeCode: Integer): Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Advances.Count - 1 do
    if TAdvance(Advances[I]).Code = EmployeeCode then
      Result := Result + TAdvance(Advances[I]).Amount;
end;

procedure RunPayroll;
var
  I: Integer;
  Slip: TPaySlip;
  Days: TMonthDays;
begin
  NeedOpen;
  FreeSlips;
  Days := DaysOfPeriod(RunYear, RunMonth);
  for I := 0 to Staff.Count - 1 do
  begin
    Slip := TPaySlip.Create(Staff[I]);
    Slips.Add(Slip);
    Slip.Calculate(Timesheet.HoursOf(Staff[I].Code), Days, AdvanceOf(Staff[I].Code));
  end;
end;

function SlipOf(EmployeeCode: Integer): TPaySlip;
var
  I: Integer;
begin
  for I := 0 to Slips.Count - 1 do
  begin
    Result := TPaySlip(Slips[I]);
    if Result.Employee.Code = EmployeeCode then
      Exit;
  end;
  raise EPayError.CreateFmt('No payslip for employee %d', [EmployeeCode]);
end;

function StaffCount: Integer;
begin
  NeedOpen;
  Result := Staff.Count;
end;

function GrossPay(EmployeeCode: Integer): Currency;
begin
  Result := SlipOf(EmployeeCode).Events.Total(esEarning);
end;

function NetPay(EmployeeCode: Integer): Currency;
begin
  Result := SlipOf(EmployeeCode).Events.Net;
end;

function EventAmount(EmployeeCode, EventCode: Integer): Currency;
var
  Slip: TPaySlip;
  I: Integer;
begin
  Result := 0;
  Slip := SlipOf(EmployeeCode);
  for I := 0 to Slip.Events.Count - 1 do
    if Slip.Events[I].Code = EventCode then
      Result := Result + Slip.Events[I].Amount;
end;

function SlipText(EmployeeCode: Integer): string;
begin
  Result := BuildSlip(CompanyName, PeriodTitle(RunYear, RunMonth), SlipOf(EmployeeCode),
    PaymentDay(RunYear, RunMonth));
end;

procedure WriteBankFile(const FileName: string);
var
  F: TFileStream;
  Bank: TBankRemittance;
  Slip: TPaySlip;
  I: Integer;
begin
  NeedOpen;
  F := TFileStream.Create(FileName, fmCreate);
  try
    Bank := TBankRemittance.Create(F);
    try
      Bank.WriteHeader(CompanyName, CompanyId, PaymentDay(RunYear, RunMonth));
      for I := 0 to Slips.Count - 1 do
      begin
        Slip := TPaySlip(Slips[I]);
        if Slip.Events.Net > 0 then
          Bank.WritePayment(Slip.Employee, Slip.Events.Net);
      end;
      Bank.WriteTrailer;
    finally
      Bank.Free;
    end;
  finally
    F.Free;
  end;
end;

procedure SaveHistory(const FileName: string);
var
  Entries: THistoryEntries;
  Slip: TPaySlip;
  I: Integer;
begin
  NeedOpen;
  SetLength(Entries, Slips.Count);
  for I := 0 to Slips.Count - 1 do
  begin
    Slip := TPaySlip(Slips[I]);
    Entries[I].Code := Slip.Employee.Code;
    Entries[I].Period := PeriodOf(RunYear, RunMonth);
    Entries[I].Name := Slip.Employee.Name;
    Entries[I].Gross := Slip.Events.Total(esEarning);
    Entries[I].Net := Slip.Events.Net;
    Entries[I].Minutes := Slip.Hours.Normal + Slip.Hours.Overtime;
    if Entries[I].Minutes = 0 then
      Entries[I].Minutes := MonthHoursDivisor * 60;
    Entries[I].HourAverage := Entries[I].Gross * 60 / Entries[I].Minutes;
  end;
  AppendHistory(FileName, Entries);
end;

function HistoryHourAverage(const FileName: string; EmployeeCode: Integer): Double;
begin
  Result := AverageOfHour(ReadHistory(FileName, EmployeeCode));
end;

function HistoryBestMonth(const FileName: string; EmployeeCode: Integer): Integer;
begin
  Result := BestMonth(ReadHistory(FileName, EmployeeCode));
end;

initialization
  Slips := TList.Create;
  Advances := TList.Create;

finalization
  ClosePayroll;
  Slips.Free;
  Advances.Free;

end.
