program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, StockDesk;
const
  Coffee = '7891000100103';
  OldStock = '53544B31050000000D00373839313030303130303130331B00436166E920746F727261646F20657370' +
    '656369616C2035303020670300000050C30000000000000300000000F7920000409C000000000000D0DD06' +
    '000000000004004E46203200FA920000A086010000000000287607000000000004004E4620330131930000' +
    'B03CFFFFFFFFFFFFCC4A07000000000006005245512031300500412D3031300E0041E7FA63617220637269' +
    '7374616C0A00000020A10700000000000300000000FF92000040420F0000000000F82A0000000000000400' +
    '4E462031001E930000483B090000000000903300000000000005004E462032320128930000BCA6EDFFFFFF' +
    'FFFF182E000000000000050052455120390500432D3435300500436F7264611400000048E8010000000000' +
    '000000000500502D3330300C00506172616675736F20332F380100000040420F0000000000010000000033' +
    '9300008096980000000000BC0200000000000005004E4620343005005A2D39303009004669746120312F32' +
    '22140000000000000000000000010000000033930000E093040000000000DC8200000000000005004E4620' +
    '3431';

function D(Month, Day: Word): TDateTime;
begin
  Result := EncodeDate(2003, Month, Day);
end;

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

function CountRec(const Code: string; Thousandths: Integer; const Clerk: string;
  Mark: Char): string;
var
  Text: string;
  I: Integer;
begin
  Text := Code + StringOfChar(' ', 13 - Length(Code));
  Result := '';
  for I := 1 to 13 do
    Result := Result + IntToHex(Ord(Text[I]), 2);
  for I := 0 to 3 do
    Result := Result + IntToHex((Thousandths shr (8 * I)) and $FF, 2);
  for I := 1 to 3 do
    Result := Result + IntToHex(Ord(Clerk[I]), 2);
  Result := Result + IntToHex(Ord(Mark), 2);
end;

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    Check((I <= Length(Expected)) and (Got[I] = Expected[I]), What + ' near: ' + Copy(Got, I, 60));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

procedure FillStock(const CoffeeName, SugarName: string);
begin
  OpenStock;
  AddItem('P-300', 'Parafuso 3/8', 'EA', 100);
  AddItem(Coffee, CoffeeName, 'BX', 5);
  AddItem('A-010', SugarName, 'KG', 50);
  AddItem('Z-900', 'Fita 1/2"', 'M', 0);
  AddItem('C-450', 'Corda', 'M', 12.5);
  Receive('A-010', D(1, 10), 100, 1.10, 'NF 1');
  Receive('A-010', D(2, 10), 60.5, 1.32, 'NF 22');
  Issue('A-010', D(2, 20), 120.25, 'REQ 9');
  Receive(Coffee, D(1, 5), 10, 48.90, 'NF 3');
  Receive(Coffee, D(1, 2), 4, 45, 'NF 2');
  Issue(Coffee, D(3, 1), 5, 'REQ 10');
  Receive('P-300', D(3, 3), 1000, 0.07, 'NF 40');
  Receive('Z-900', D(3, 3), 30, 3.35, 'NF 41');
end;

function Refused(const Code: string): Boolean;
begin
  Result := False;
  try
    RemoveItem(Code);
  except
    on Exception do
      Result := True;
  end;
end;

var
  CoffeeName, SugarName, Report, Labels: string;
  I: Integer;
begin
  CoffeeName := 'Caf' + Txt([$E9]) + ' torrado especial 500 g';
  SugarName := 'A' + Txt([$E7, $FA]) + 'car cristal';
  FillStock(CoffeeName, SugarName);

  Check(ItemCount = 5, 'number of items');
  Check((ItemCode(0) = Coffee) and (ItemCode(1) = 'A-010') and (ItemCode(2) = 'C-450') and
    (ItemCode(3) = 'P-300') and (ItemCode(4) = 'Z-900'), 'order of the items');
  Check(Average('A-010') = 1.18, 'average cost');
  Check(StockValue(Coffee) = 440.10, 'value of the balance');
  Check(StockDays('A-010', D(2, 1), D(2, 28)) = 9, 'days of stock');

  Report := 'Position'#13#10 + StringOfChar('-', 76) + #13#10 +
    '7891000100103 Caf' + Txt([$E9]) + ' torrado especial 50A          9 BX       47.79      440.10'#13#10 +
    'A-010         ' + SugarName + '          B     40.250 KG        1.18       53.13 *'#13#10 +
    'C-450         Corda                   C       0.00 M         0.00        0.00 *'#13#10 +
    'P-300         Parafuso 3/8            B       1000 EA        0.07       70.00'#13#10 +
    'Z-900         Fita 1/2"               A      30.00 M         3.35      100.50'#13#10 +
    StringOfChar('-', 76) + #13#10'Total' + StringOfChar(' ', 65) + '663.73'#13#10;
  CheckSame(PositionReport('Position'), Report, 'position report');

  SaveStock('new.dat');
  CheckSame(ReadHex('new.dat'), OldStock, 'stock file');
  WriteHex('old.dat', OldStock);
  OpenStock;
  LoadStock('old.dat');
  Check(Description('A-010') = SugarName, 'description from the old file');
  Check(LastDocument(Coffee) = 'REQ 10', 'document from the old file');
  Check(Balance('A-010') = 40.25, 'balance from the old file');
  CheckSame(PositionReport('Position'), Report, 'report from the old file');

  PrintLabels('label.txt', Coffee, 1);
  Labels := FileText('label.txt');
  Check(Pos('N'#13#10'A16,10,0,3,1,1,N,"Caf' + Txt([$E9]) + ' torrado especia"'#13#10 +
    'A16,34,0,2,1,1,N,"l 500 g"'#13#10'A16,58,0,1,1,1,N,"UNIT BX"'#13#10'LO16,74,2,60'#13#10,
    Labels) = 1, 'label of the coffee');
  Check(Pos('LO204,74,2,60'#13#10'A16,140,0,2,1,1,N,"7891000100103"'#13#10'P1'#13#10,
    Labels) > 0, 'bars of the coffee');
  PrintLabels('label.txt', 'P-300', 3);
  Labels := FileText('label.txt');
  Check(Pos('X16,74,"2112143131211221322211321231221231221124122331112"', Labels) > 0,
    'Code 128');
  Check(Pos('"UNIT EA"', Copy(Labels, 1, Length(Labels) div 2)) > 0, 'unit in the label');

  WriteHex('count.dat', CountRec('A-010', 44250, 'JP ', ' ') + CountRec('P-300', 600000, 'ANA', ' ') +
    CountRec('Z-900', 1000, 'ANA', '*') + CountRec('C-450', 1000, 'JP ', 'P') +
    CountRec('X-999', 7000, 'JP ', ' ') + CountRec('P-300', 380000, 'ANA', ' '));
  CheckSame(ImportCount('count.dat', D(3, 31)), 'A-010: 4.000'#13#10'P-300: -20'#13#10 +
    'C-450: count not finished'#13#10'X-999: not in the stock'#13#10 +
    '2 adjusted, 1 unknown, 1 not finished, difference 3.32'#13#10, 'count');
  Check(Balance('A-010') = 44.25, 'balance after the count');
  Check(LastDocument('P-300') = 'COUNT ANA', 'document of the count');

  Check(Refused('Z-900'), 'item with balance stays');
  RemoveItem('C-450');
  Check((ItemCount = 4) and (ItemCode(2) = 'P-300') and (ItemCode(3) = 'Z-900'), 'item removed');
  for I := 40 downto 1 do
    AddItem('M-' + IntToStr(100 + I), 'Item', 'EA', 0);
  Check(ItemCount = 44, 'many items');
  for I := 1 to 40 do
    Check(ItemCode(I + 1) = 'M-' + IntToStr(100 + I), 'order of many items');
  Check((ItemCode(1) = 'A-010') and (ItemCode(43) = 'Z-900'), 'ends of the list');
  CloseStock;
  Writeln('PASS');
end.
