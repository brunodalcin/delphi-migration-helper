program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, LoanSchedule;
const
  OldFile = '085350303130303031416801295CAF3F00BA1DD205000000085350303130303032530C0000000000' +
    '001BB7000000000008524A30313030303141F0000AD7633F7C08DFA72B0000000853503032303030' +
    '31411800000020409CE0F50500000000';

procedure CheckMoney(Value: Currency; const Expected, What: string);
var
  Text: string;
begin
  Str(Value:0:2, Text);
  Check(Text = Expected, What);
end;

begin
  AddLoan('SP010001', 2500000, 1.37, 360);
  AddLoan('SP010002', 1200, 0, 12);
  AddLoan('RJ010001', 18750000.55, 0.89, 240);
  AddLoan('SP020001', 9999.99, 2.5, 24);
  CheckMoney(LoanInstallment('SP010001'), '34507.34', 'large loan');
  CheckMoney(LoanInstallment('SP010002'), '100.00', 'loan without interest');
  CheckMoney(LoanInstallment('RJ010001'), '189468.47', 'larger loan');
  CheckMoney(LoanInstallment('SP020001'), '559.13', 'small loan');
  CheckMoney(LoanBalance('SP010001', 120), '2422640.30', 'balance of the large loan');
  CheckMoney(LoanBalance('RJ010001', 37), '17765093.51', 'balance of the larger loan');
  CheckMoney(LoanBalance('SP020001', 24), '0.00', 'balance at the end');
  Check(LoanSummary('SP010002') = 'SP010002 A 1200.00 100.00', 'summary');
  SettleLoan('SP010002');
  SaveLoans('new.dat');
  Check(ReadHex('new.dat') = OldFile, 'saved bytes');
  WriteHex('old.dat', OldFile);
  LoadLoans('old.dat');
  Check(LoanCount = 4, 'count from the old file');
  Check(LoanSummary('SP010002') = 'SP010002 S 1200.00 100.00', 'summary from the old file');
  CheckMoney(LoanBalance('SP010002', 3), '0.00', 'settled loan');
  CheckMoney(LoanBalance('SP010001', 120), '2422640.30', 'balance from the old file');
  Writeln('PASS');
end.
