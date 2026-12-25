program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, PayRun;
const
  OldHistory = '07000000D30E030009416E6120507261646F000000000000000000000000000000000000000000D8B134' +
    '0000000000CC2932000000000000B85B4EB08C3CF00340B20200001E000000D30E03000A4272756E6F2044' +
    '6961730000000000000000000000000000000000000000805CD7050000000000506004000000000030BAE8' +
    'A28B2EB20440903300000C000000D30E03000E4A6F73E920476F6EE7616C7665730000000000000000000000' +
    '0000000000D0F254010000000078540A01000000000070D63CA30970830640FC030000';
  NewHistory = '05000000DC0E03000345766100000000000000000000000000000000000000000000000000000000' +
    '88130000000000001112000000000000000000000000800340E00100000C000000DC0E03000E4A6F73E920' +
    '476F6EE7616C7665730000000000000000000000000000000080B14F010000000078B63401000000000000' +
    '0000000000A0024090330000';

procedure WriteLines(const FileName: string; const L: array of string);
var
  F: TextFile;
  I: Integer;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  for I := 0 to High(L) do
    Writeln(F, L[I]);
  CloseFile(F);
end;

{ Each byte of the file as one character }
function FileText(const FileName: string): string;
var
  Hex: string;
  I: Integer;
begin
  Hex := ReadHex(FileName);
  Result := '';
  for I := 1 to Length(Hex) div 2 do
    Result := Result + Char(StrToInt('$' + Copy(Hex, I * 2 - 1, 2)));
end;

function Fill(const Text: string; Width: Integer): string;
begin
  Result := Text + StringOfChar(' ', Width - Length(Text));
end;

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  Check(Length(Got) = Length(Expected), What + ': length');
  for I := 1 to Length(Got) do
    Check(Got[I] = Expected[I], What + ': position ' + IntToStr(I));
end;

function SlipLine(const Left, Right: string): string;
begin
  Result := Left + StringOfChar(' ', 64 - Length(Left) - Length(Right)) + Right + #13#10;
end;

function PayLine(const Left, Reference, Earning, Deduction: string): string;
begin
  Result := Left + StringOfChar(' ', 39 - Length(Left) - Length(Reference)) + Reference;
  Result := Result + StringOfChar(' ', 52 - Length(Result) - Length(Earning)) + Earning;
  Result := Result + StringOfChar(' ', 64 - Length(Result) - Length(Deduction)) + Deduction +
    #13#10;
end;

var
  Joao, Upper, Expected: string;
  Failed: Boolean;
  Average: Double;
begin
  Joao := 'Jos' + Txt([$E9]) + ' Gon' + Txt([$E7]) + 'alves';
  Upper := 'JOS' + Char($C9) + ' GON' + Char($C7) + 'ALVES';
  WriteLines('staff.txt', ['# staff of the bakery', '12;' + Joao + ';M;2200.00;1;341;417;12345-6',
    '7;Ana Prado;H;18.75;2;33;1200;99887-1', '30;Bruno Dias;M;9800.00;0;1;88;5550-0']);
  WriteLines('clock.txt', ['000012200403010800', '000012200403011200', '000012200403011300',
    '000012200403011900', '000012200403020800', '000012200403021500', '000007200403012000',
    '000007200403012330', '000007200403020800', '000007200403021605', '000007200402020800',
    '000007200402021605', #26]);
  OpenPayroll('Padaria Sol', '12.345.678/0001-90', 2004, 3);
  LoadStaff('staff.txt');
  LoadPunches('clock.txt');
  Check(StaffCount = 3, 'staff loaded');
  AddAdvance(12, 300);
  RunPayroll;

  Check(GrossPay(12) = 2234.44, 'gross pay');
  Check(NetPay(12) = 1745.42, 'net pay');
  Check(EventAmount(12, 501) = 179.02, 'social insurance');
  Check(EventAmount(30, 502) = 1549.06, 'income tax');
  Check(EventAmount(7, 111) = 5.63, 'night work');
  Check(EventAmount(12, 120) = 4.44, 'weekly rest');

  Expected := SlipLine('Padaria Sol', 'March 2004') + SlipLine('000012 ' + Joao, '') +
    StringOfChar('=', 64) + #13#10 + PayLine('101 Salary', '30 days', '2,200.00', '') +
    PayLine('110 Overtime 50%', '2:00', '30.00', '') +
    PayLine('120 Weekly rest on overtime', '4 days', '4.44', '') +
    PayLine('520 Absences', '1:00', '', '10.00') +
    PayLine('501 Social insurance', '', '', '179.02') + PayLine('510 Advance', '', '', '300.00') +
    StringOfChar('-', 64) + #13#10 + PayLine('Totals', '', '2,234.44', '489.02') +
    PayLine('To receive on 07.04.2004', '', '', '1,745.42');
  CheckSame(SlipText(12), Expected, 'payslip');

  WriteBankFile('bank.txt');
  Expected := Fill('0PAYROLL 12345678000190PADARIA SOL', 53) + '20040407';
  Expected := Fill(Expected, 114) + '000001'#13#10 +
    Fill('103301200000000998871' + Fill('ANA PRADO', 30) + '000000003287500000007', 114) +
    '000002'#13#10 +
    Fill('100100088000000055500' + Fill('BRUNO DIAS', 30) + '000000073420800000030', 114) +
    '000003'#13#10 +
    Fill('134100417000000123456' + Fill(Upper, 30) + '000000017454200000012', 114) +
    '000004'#13#10 + Fill('9000003000000000941625' + '0001179532', 114) + '000005'#13#10;
  CheckSame(FileText('bank.txt'), Expected, 'bank file');

  WriteHex('old.dat', OldHistory);
  Average := HistoryHourAverage('old.dat', 12);
  Check(Abs(Average - 131.4376470588) < 0.0001, 'average from old history');
  Check(HistoryBestMonth('old.dat', 30) = 200403, 'month from old history');
  Check(HistoryBestMonth('old.dat', 99) = 0, 'employee without history');

  WriteLines('staff2.txt', ['12;' + Joao + ';M;2200.00;1;341;417;12345-6',
    '5;Eva;H;16.00;0;1;88;7']);
  WriteLines('clock2.txt', ['000005200412010800', '000005200412011600']);
  OpenPayroll('Padaria Sol', '12.345.678/0001-90', 2004, 12);
  LoadStaff('staff2.txt');
  LoadPunches('clock2.txt');
  RunPayroll;
  Check(Pos('December 2004'#13#10, SlipText(5)) = 52, 'title of December');
  Check(Pos('To receive on 07.01.2005', SlipText(5)) > 0, 'payment in January');
  SaveHistory('old.dat');
  Expected := ReadHex('old.dat');
  Check(Copy(Expected, 1, Length(OldHistory)) = OldHistory, 'old records kept');
  Delete(Expected, 1, Length(OldHistory));
  Check(Expected = NewHistory, 'new records of the history');
  Average := HistoryHourAverage('old.dat', 5);
  Check(Abs(Average - 16) < 0.0001, 'average of the new record');

  WriteHex('bad.dat', Copy(OldHistory, 1, 100));
  Failed := False;
  try
    HistoryBestMonth('bad.dat', 7);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'damaged history refused');
  Writeln('PASS');
end.
