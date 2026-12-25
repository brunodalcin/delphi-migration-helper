program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, LabLink;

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

{ One character for each byte; (8A) is the byte 8A. }
function Raw(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(Text) do
    if Text[I] = '(' then
    begin
      Result := Result + Char(StrToInt('$' + Copy(Text, I + 1, 2)));
      Inc(I, 4);
    end
    else
    begin
      Result := Result + Text[I];
      Inc(I);
    end;
end;

function HexOf(const Bytes: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Bytes) do
    Result := Result + IntToHex(Ord(Bytes[I]), 2);
end;

function Frame(Number: Integer; const Text: string; Finish: Char): string;
var
  I, Sum: Integer;
  Body: string;
begin
  Body := IntToStr(Number) + Raw(Text) + Finish;
  Sum := 0;
  for I := 1 to Length(Body) do
    Inc(Sum, Ord(Body[I]));
  Result := #2 + Body + IntToHex(Sum mod 256, 2) + #13#10;
end;

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    if I <= Length(Expected) then
      Check(Got[I] = Expected[I], What + ': position ' + IntToStr(I));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

function Fill(const Text: string; Width: Integer): string;
begin
  Result := Text + StringOfChar(' ', Width - Length(Text));
end;

var
  SCaron, Bad, Data, Expected: string;
  Failed: Boolean;
begin
  if SizeOf(Char) = 2 then
    SCaron := Txt([$160])
  else
    SCaron := Txt([$8A]);
  WriteLines('tests.csv', ['GLU;Glucose;mmol/L;1;3.9;5.8;2.2;25;0.0555',
    'NA;Sodium;mmol/L;0;136;145;120;160', 'CL;Chloride;mmol/L;0;98;107',
    'HCO3;Bicarbonate;mmol/L;0;22;29', 'AGAP;Anion gap;mmol/L;0;8;16', '',
    'FE;Iron;' + Txt([$B5]) + 'mol/L;1;11;28', 'CHOL;Cholesterol;mmol/L;2;0;5.2',
    'HDL;HDL cholesterol;mmol/L;2;1;3', 'TRIG;Triglycerides;mmol/L;2;0;1.7',
    'LDL;LDL cholesterol;mmol/L;2;0;3.4']);
  OpenLab('tests.csv');

  Bad := Frame(3, 'O|1|4711'#13, #3);
  Bad[4] := '0';
  Data := #0#5 + Frame(1, 'H|\^&|||AU480'#13, #3) +
    Frame(2, 'P|1|P-88||(8A)imek^Ren(E9)'#13, #3) + Bad + Frame(3, 'O|1|4711'#13, #3) +
    Frame(3, 'O|1|4711'#13, #3) + Frame(4, 'R|1|^^^GLU|95'#13'R|2|^^^NA|11', #23) +
    Frame(5, '8'#13'R|3|^^^CL|80'#13, #3) + Frame(6, 'R|4|^^^HCO3|22'#13, #3) +
    Frame(7, 'R|5|^^^XYZ|1'#13'R|6|^^^CHOL|5.9'#13'R|7|^^^HDL|1.2'#13, #3) +
    Frame(0, 'R|8|^^^TRIG|1.32'#13'R|9|^^^FE|----'#13'R|10|^^^GLU|101'#13, #3) +
    Frame(1, 'L|1|N'#13, #3) + #4;
  Data := Data + #5 + Frame(1, 'P|1|P-90||'#13'O|1|4712'#13'R|1|^^^FE|30.25'#13'L|1|N'#13, #3) + #4;
  WriteHex('capture.bin', HexOf(Data));
  Check(ImportCapture('capture.bin') = 2, 'closed samples');
  Check(RejectedFrames = 1, 'rejected frames');
  Check(SampleCount = 2, 'samples');
  Check(ResultText('4711', 'glu') = '5.6', 'glucose');
  Check(ResultText('4711', 'NA') = '118 LL', 'sodium');
  Check(ResultText('4711', 'LDL') = '4.10 H', 'calculated value');
  Check(ResultText('4711', 'FE') = '', 'no value of iron');

  Expected := 'Sample 4711  ' + SCaron + 'imek, Ren' + Txt([$E9]) + ' (P-88)'#13#10 +
    Fill('Glucose', 25) + '5.6    mmol/L    3.9 - 5.8 (repeated)'#13#10 +
    Fill('Sodium', 25) + '118 LL mmol/L    136 - 145'#13#10 +
    Fill('Chloride', 26) + '80 L  mmol/L    98 - 107'#13#10 +
    Fill('Bicarbonate', 26) + '22    mmol/L    22 - 29'#13#10 +
    Fill('Cholesterol', 24) + '5.90 H  mmol/L    0.00 - 5.20'#13#10 +
    Fill('HDL cholesterol', 24) + '1.20    mmol/L    1.00 - 3.00'#13#10 +
    Fill('Triglycerides', 24) + '1.32    mmol/L    0.00 - 1.70'#13#10 +
    Fill('LDL cholesterol', 24) + '4.10 H  mmol/L    0.00 - 3.40'#13#10 +
    Fill('Anion gap', 26) + '16    mmol/L    8 - 16'#13#10'Review: panic value'#13#10;
  CheckSame(SampleReport('4711'), Expected, 'report');
  Check(Pos('Review: patient without name', SampleReport('4712')) > 0, 'reason to review');

  ExportSample('4712', 'iron.hl7');
  Expected := 'MSH|^~\&|LABLINK|LAB|||||ORU^R01|4712|P|2.4||||||UNICODE UTF-8'#13'PID|1||P-90||'#13 +
    'OBR|1||4712'#13'OBX|1|NM|FE^Iron||30.3|(C2)(B5)mol/L|11.0-28.0|H|||F'#13;
  Check(ReadHex('iron.hl7') = HexOf(Raw(Expected)), 'message with a micro sign');
  ExportSample('4711', 'simek.hl7');
  Check(Pos(HexOf(Raw('PID|1||P-88||(C5)(A0)imek^Ren(C3)(A9)'#13'OBR|')), ReadHex('simek.hl7')) > 0,
    'message with a name');

  OrderTests('4713', SCaron + 'imek & Co', 'glu,na');
  OrderTests('4714', 'Ann', 'FE');
  Failed := False;
  try
    OrderTests('4715', 'Bob', 'GLU,ABC');
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'unknown test refused');
  SendOrders('orders.bin');
  Expected := #5 + Frame(1, 'H|\^&|||HOST'#13, #3) + Frame(2, 'P|1|4713||(8A)imek &E& Co'#13, #3) +
    Frame(3, 'O|1|4713||^^^GLU\^^^NA|R'#13, #3) + Frame(4, 'L|1|N'#13, #3) + #4#5 +
    Frame(1, 'H|\^&|||HOST'#13, #3) + Frame(2, 'P|1|4714||Ann'#13, #3) +
    Frame(3, 'O|1|4714||^^^FE|R'#13, #3) + Frame(4, 'L|1|N'#13, #3) + #4;
  Check(ReadHex('orders.bin') = HexOf(Expected), 'orders for the analyzer');
  Writeln('PASS');
end.
