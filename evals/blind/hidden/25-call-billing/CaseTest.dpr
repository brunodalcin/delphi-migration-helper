program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, CallDesk;
const
  RateFile: array[0..11] of string = ('P;0800;Free call;Free', 'P;0;Other city;National',
    'P;00;Abroad;International', 'P;00351;Portugal;International', 'P;9;Mobile phone;Mobile',
    'P;3;City;Local', 'P;4;City;Local', 'R;Local;0.08;50;60;60', 'R;National;0.4521;50;30;6',
    'R;Mobile;0.78;70;30;6', 'R;International;2.1;100;60;30', '');

procedure SaveLines(const FileName: string; const L: array of string);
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

{ One line of the exchange, with its check, in hexadecimal }
function Wire(const Text: string): string;
var
  I: Integer;
  Sum: Byte;
begin
  Sum := 0;
  Result := '02';
  for I := 1 to Length(Text) do
  begin
    Sum := Sum xor Ord(Text[I]);
    Result := Result + IntToHex(Ord(Text[I]), 2);
  end;
  Result := Result + '03' + IntToHex(Sum or $20, 2) + '0D0A';
end;

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    Check((I <= Length(Expected)) and (Got[I] = Expected[I]), What + ' near: ' + Copy(Got, I, 60));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

var
  Owner, Rule, Expected, Archive: string;
begin
  Owner := 'Jos' + Txt([$E9]) + ' Concei' + Txt([$E7, $E3]) + 'o';
  Rule := StringOfChar('-', 72) + #13#10;
  SaveLines('rates.txt', RateFile);
  WriteHex('calls.dat', '00FF' + Wire('0104 170305 083015 00325 01 01155667788') +
    Wire('0104 170305 091500 00002 01 34445555') + Wire('0203 170305 212000 00061 02 99887766') +
    Copy(Wire('0203 170305 100000 00061 02 99887766'), 1, 40) +
    Wire('0203 180305 100000 00010 02 34445555') + Wire('0104 200305 100000 00100 01 0035121555') +
    Wire('0104 200305 110000 03725 01 08001234') + Wire('0104 180305 235959 00045 02 0119') +
    Wire('0777 180305 120000 00030 02 44445555') + Wire('0104 990305 120000 00030 02 44445555') +
    Wire('0104 180305 120000 030') + '0231320321' + Wire('0104 170305 083015 00325 01 01155667788'));
  OpenPeriod(2005, 3);
  AddExtension('0104', Owner);
  AddExtension('0203', 'Laboratory of the second floor');
  LoadRates('rates.txt');
  LoadCalls('calls.dat');
  Check(CallCount = 8, 'calls read');
  Check(RejectedLines = 4, 'lines refused');
  Check(RepeatedCalls = 1, 'repeated calls');
  CloseBills;
  Check(CallsAfterHours = 4, 'calls after hours');
  Check(ExtensionCost('0104') = 6.88, 'cost of the extension');

  Expected := 'Extension 0104    ' + Owner + #13#10 + Rule +
    '17/03/05 08:30 00:05:25 01155667788    Other city          55       2.49'#13#10 +
    '17/03/05 09:15 00:00:02 34445555       City                 0       0.00'#13#10 +
    '18/03/05 23:59 00:00:45 0119           Other city           8       0.19'#13#10 +
    '20/03/05 10:00 00:01:40 0035121555     Portugal             4       4.20'#13#10 +
    '20/03/05 11:00 01:02:05 08001234       Free call            0       0.00'#13#10 + Rule +
    'Local          00:00:02                                     1       0.00'#13#10 +
    'National       00:06:10                                     2       2.68'#13#10 +
    'International  00:01:40                                     1       4.20'#13#10 +
    'Free           01:02:05                                     1       0.00'#13#10 +
    'Total          01:09:57                                     5       6.88'#13#10 +
    'Longest call: 08001234, 01:02:05'#13#10;
  CheckSame(PrintBill('0104'), Expected, 'bill');
  Expected := '0104    ' + Owner + '                  5       6.88'#13#10 +
    '0203    Laboratory of the second f      2       0.69'#13#10 +
    '0777    Not registered                  1       0.08'#13#10 +
    'Total      3 extensions                 8       7.65'#13#10;
  CheckSame(PrintSummary, Expected, 'summary');
  Expected := ' 8h     1       2.49'#13#10' 9h     1       0.00'#13#10'10h     2       4.28'#13#10 +
    '11h     1       0.00'#13#10'12h     1       0.08'#13#10'21h     1       0.61'#13#10 +
    '23h     1       0.19'#13#10;
  CheckSame(PrintHours, Expected, 'hours');

  Archive := '043031303400000E4A6F73E920436F6E636569E7E36F0000000000000000000000370F03000500000065100000' +
    'C00C01000000000004303230330000194C61626F7261746F7279206F6620746865207365636F6E6420370F0300' +
    '0200000047000000F41A000000000000043037373700000E4E6F74207265676973746572656400000000000000' +
    '00000000370F0300010000001E0000002003000000000000';
  SaveArchive('new.dat');
  CheckSame(ReadHex('new.dat'), Archive, 'archive');
  WriteHex('old.dat', Archive);
  SaveArchive('old.dat');
  Check(ReadHex('old.dat') = Archive + Archive, 'records added to the old archive');
  Expected := '200503;' + Owner + ';5;4197;6.88'#13#10;
  CheckSame(ArchiveText('old.dat', '0104'), Expected + Expected, 'old archive');
  Check(ArchiveText('old.dat', '0999') = '', 'extension that is not in the archive');
  ClosePeriod;
  Writeln('PASS');
end.
