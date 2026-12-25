program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, CsBook;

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

procedure SameText(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    Check((I <= Length(Expected)) and (Got[I] = Expected[I]),
      What + ': position ' + IntToStr(I));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

procedure SameFile(const FileName, Expected: string);
begin
  SameText(FileText(FileName), Expected, FileName);
end;

procedure SaveText(const FileName, Text: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  Write(F, Text);
  CloseFile(F);
end;

function Near(A, B: Double): Boolean;
begin
  Result := Abs(A - B) < 0.0001;
end;

function Lotus(Code, Col, Row: Integer; const Data: string): string;
var
  Size: Integer;
begin
  Size := 5 + Length(Data) div 2;
  Result := IntToHex(Code, 2) + '00' + IntToHex(Size, 2) + '0000' + IntToHex(Col, 2) + '00' +
    IntToHex(Row, 2) + '00' + Data;
end;

var
  Before: Integer;
begin
  NewSheet('P' + Char($E3) + 'o franc' + Char($EA) + 's');
  DefineColumn('A', 'Mat' + Char($E9) + 'ria-prima e m' + Char($E3) + 'o de obra', 14, 0);
  DefineColumn('B', 'Quantity', 9, 3);
  DefineColumn('C', 'Price', 8, 2);
  DefineColumn('D', 'Cost', 10, 2);
  DefineName('hours', 7.5);
  Enter('A1', 'Flour');
  Enter('B1', '12.5');
  Enter('C1', '2.40');
  Enter('D1', '=B1*C1');
  Enter('A2', 'Fermento biol' + Char($F3) + 'gico fresco');
  Enter('B2', '0.45');
  Enter('C2', '18');
  Enter('D2', '=round(b2*c2;1)');
  Enter('A3', 'Labour');
  Enter('B3', '=Hours');
  Enter('C3', '160');
  Enter('D3', '=B3*C3');
  Enter('A5', 'Total');
  Enter('D5', '=SUM(D1:D3)');
  Enter('A6', 'Each');
  Enter('B6', '250');
  Enter('D6', '=D5/B6');
  Check(TextOf('D5') = '1 238.10', 'total');
  Check(TextOf('D6') = '4.95', 'cost of each');
  Before := CalculationCount;
  Enter('B1', '25');
  Check(TextOf('D6') = '5.07', 'cost after a change');
  Check(CalculationCount = Before + 3, 'only the formulas that depend on the change');
  DefineName('hours', 10);
  Check(TextOf('D5') = '1 668.10', 'total after a change of a name');
  Enter('B6', '0');
  Check(TextOf('D6') = '#DIV/0!', 'division by zero');
  Enter('D7', '=D6+1');
  Check(TextOf('D7') = '#DIV/0!', 'formula that uses a division by zero');
  Enter('D8', '=SQRT(-4)');
  Check(TextOf('D8') = '#NUM!', 'root of a number below zero');
  Enter('D9', '=1E200*1E200');
  Check(TextOf('D9') = '#NUM!', 'number too large');
  Check(ErrorCount = 4, 'number of errors');
  Enter('B6', '100');
  Check((TextOf('D7') = '17.68') and (ErrorCount = 2), 'errors go away');
  Enter('D8', '=IF(D5>1000;MAX(D1:D3;5);-1)');
  Check(TextOf('D8') = '1 600.00', 'condition');
  Enter('D9', '=PMT(0.02;12;1000)');
  Check(Near(NumberOf('D9'), 94.5596), 'payment');
  Enter('C9', '=2^3^1-(4-1)*-2');
  Check(Near(NumberOf('C9'), 14), 'order of the operations');
  Enter('C8', '=C7');
  Enter('C7', '=C8*2');
  Check(TextOf('C7') = '#CYCLE!', 'cycle');
  Enter('C7', '=A1+1');
  Check(TextOf('C8') = '#VALUE!', 'text as a number');
  Enter('C7', '=COUNT(A1:D3)+AVG(C1:C2)');
  Check(TextOf('C8') = '19.20', 'count and average');
  Enter('C8', '=ROOT(4)');
  Check(TextOf('C8') = '#NAME?', 'unknown function');
  Enter('C8', '=(4');
  Check(TextOf('C8') = '#ERROR!', 'wrong formula');
  SaveText('report.txt', Report);
  SameFile('report.txt', 'P' + Char($E3) + 'o franc' + Char($EA) + 's'#13#10 +
    '     Mat' + Char($E9) + 'ria-prima  Quantity  Price    Cost'#13#10 +
    '   1 Flour             25.000     2.40      60.00'#13#10 +
    '   2 Fermento biol' + Char($F3) + '     0.450    18.00       8.10'#13#10 +
    '   3 Labour            10.000   160.00   1 600.00'#13#10 +
    '   4'#13#10 +
    '   5 Total                               1 668.10'#13#10 +
    '   6 Each             100.000               16.68'#13#10 +
    '   7                             19.20      17.68'#13#10 +
    '   8                           #ERROR!   1 600.00'#13#10 +
    '   9                             14.00      94.56'#13#10);
  SaveToFile('sheet.csb');
  Check(ReadHex('sheet.csb') = '435342311700040F4D6174E97269612D7072696D6120650E00085175616E746974790000000000000009030550' +
    '7269636500000000000000000000080204436F737400000000000000000000000A020000000500466C6F757201' +
    '0000020032350200000400322E343003000006003D42312A433100010019004665726D656E746F2062696F6CF3' +
    '6769636F2066726573636F0101000400302E3435020100020031380301000F003D726F756E642862322A63323B' +
    '312900020006004C61626F757201020006003D486F757273020200030031363003020006003D42332A43330004' +
    '000500546F74616C0304000B003D53554D2844313A443329000500040045616368010500030031303003050006' +
    '003D44352F423602060018003D434F554E542841313A4433292B4156472843313A43322903060005003D44362B' +
    '3102070003003D28340307001C003D49462844353E313030303B4D41582844313A44333B35293B2D3129020800' +
    '0F003D325E335E312D28342D31292A2D3203080012003D504D5428302E30323B31323B3130303029', 'file of the sheet');
  NewSheet('P' + Char($E3) + 'o franc' + Char($EA) + 's');
  DefineName('hours', 10);
  LoadFromFile('sheet.csb');
  Check(SourceOf('A2') = 'Fermento biol' + Char($F3) + 'gico fresco', 'text from the file');
  Check(Report = FileText('report.txt'), 'report after loading');

  NewSheet('Lotus');
  WriteHex('old.wk1', '000002000604' + '0600080000000000020003' + '00' +
    Lotus(15, 0, 0, '27416CE76100') + Lotus(13, 1, 0, 'F4FF') + Lotus(14, 1, 1, '0000000000000A40') +
    Lotus(15, 0, 1, '5E546F74616C00') + Lotus(13, 40, 0, '0100') + '01000000');
  Check(ImportWk1('old.wk1') = 4, 'cells from Lotus');
  Check(SourceOf('A1') = 'Al' + Char($E7) + 'a', 'label from Lotus');
  Check(SourceOf('A2') = 'Total', 'centered label from Lotus');
  Enter('B3', '=B1*B2');
  Check(TextOf('B3') = '-39.00', 'numbers from Lotus');
  Writeln('PASS');
end.
