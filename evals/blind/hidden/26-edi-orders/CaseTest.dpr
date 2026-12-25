program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, EdiDesk;
const
  Eol = #13#10;

procedure SaveText(const FileName, Text: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  Write(F, Text);
  CloseFile(F);
end;

{ The file in hexadecimal, against a text in the same codes }
function FileIs(const FileName, Expected: string): Boolean;
begin
  SaveText('expected.edi', Expected);
  Result := ReadHex(FileName) = ReadHex('expected.edi');
end;

function Refused(const Text: string): Boolean;
begin
  Result := False;
  SaveText('bad.edi', Text);
  try
    ImportOrders('bad.edi');
  except
    on Exception do
      Result := True;
  end;
end;

function Interchange(const Lines, Count: string): string;
begin
  Result := 'UNB+UNOC:3+7890001:14+7890002:14+040315:1030+REF9''UNH+A+ORDERS:D:96A:UN''' +
    'BGM+220+777+9''' + Lines + 'UNT+' + Count + '+A''UNZ+1+REF9''';
end;

var
  Order, Answer, Cafe, Contract, Lines, Document: string;
  I: Integer;
begin
  Cafe := 'Caf' + Txt([$E9]);
  Order := 'UNA:+,? ''' + Eol + 'UNB+UNOC:3+7890001:14+7890002:14+040315:1030+REF77''' + Eol +
    'UNH+M1+ORDERS:D:96A:UN''' + Eol + 'BGM+220+000451+9''' + Eol +
    'DTM+137:200403151030:203''' + Eol + 'DTM+2:200413:616''' + Eol +
    'FTX+AAI+++Entregar at' + Txt([$E9]) + ' 18h?+30''' + Eol +
    'FTX+AAI+++Port' + Txt([$E3]) + 'o 2''' + Eol +
    'NAD+BY+7890001::9++Padaria Jos' + Txt([$E9]) + '?''s++S' + Txt([$E3]) + 'o Paulo''' + Eol +
    'NAD+DP+7890003::9''' + Eol + 'EFI+Contrato.txt+UHJh524gliBwcmXnbw==''' + Eol +
    'EFI+CONTRATO.TXT+IDEwMIA=''' + Eol + 'LIN+1++7891000100103:EN''' + Eol +
    'IMD+F++:::' + Cafe + ' torrado especial 500 g''' + Eol + 'QTY+21:120:PCE''' + Eol +
    'PRI+AAA:4,185''' + Eol + 'LIN+2++200:EN''' + Eol + 'IMD+F++:::Brinde''' + Eol +
    'QTY+21:3''' + Eol + 'QTY+192:3''' + Eol + 'PRI+AAA:9,9''' + Eol + 'UNT+20+M1''' + Eol +
    'UNZ+1+REF77''' + Eol;
  SaveText('order.edi', Order);
  Check(ImportOrders('order.edi') = 1, 'orders read');
  Check(OrderNumber(0) = '000451', 'number of the order');
  Check(OrderTotal('000451') = 502.2, 'total of the order');
  Check(OrderSummary('000451') = 'Order 451 of 2004-03-15 for 2004-03-22' + Eol +
    'Buyer: Padaria Jos' + Txt([$E9]) + '''s, S' + Txt([$E3]) + 'o Paulo' + Eol +
    '  1 7891000100103  ' + Cafe + ' torrado especia     502.20' + Eol +
    '  2 200            Brinde                     0.00' + Eol + 'Total BRL 502.20' + Eol,
    'summary');
  Check(OrderNotes('000451') = 'Entregar at' + Txt([$E9]) + ' 18h+30' + Eol + 'Port' +
    Txt([$E3]) + 'o 2', 'notes');
  Contract := 'Pra' + Txt([$E7]) + 'n ' + Txt([$2013]) + ' pre' + Txt([$E7]) + 'o 100' + Txt([$20AC]);
  Check(OrderDocument('000451', 'contrato.TXT') = Contract, 'document of the order');
  Check(DocumentControl('000451', 'Contrato.txt') = 6803002, 'control number');

  Document := 'Pre' + Txt([$E7]) + 'o ' + Txt([$20AC]) + ' 10 ' + Txt([$2013]) + ' fim';
  WriteAnswer('answer.edi', '7890002', EncodeDate(2004, 3, 16) + EncodeTime(8, 5, 0, 0),
    'Entrega de ' + Cafe + ' ok?', 'Nota', Document + StringOfChar('.', 45));
  Answer := 'UNA:+.? ''' + Eol + 'UNB+UNOC:3+7890002+7890001+040316:0805+RREF77''' + Eol +
    'UNH+1+ORDRSP:D:96A:UN''' + Eol + 'BGM+231+000451+29''' + Eol + 'DTM+2:20040322:102''' + Eol +
    'FTX+AAI+++Entrega de ' + Cafe + ' ok??''' + Eol +
    'NAD+BY+7890001::9++Padaria Jos' + Txt([$E9]) + '?''s''' + Eol +
    'LIN+1+5+7891000100103:EN''' + Eol + 'QTY+21:120''' + Eol + 'LIN+2+5+200:EN''' + Eol +
    'QTY+21:3''' + Eol + 'MOA+86:502.2''' + Eol +
    'EFI+Nota+UHJl528ggCAxMCCWIGZpbS4uLi4uLi4uLi4uLi4uLi4uLi4uLi4uLi4uLi4u''' + Eol +
    'EFI+Nota+Li4uLi4uLi4uLi4uLi4uLg==''' + Eol + 'UNT+13+1''' + Eol + 'UNZ+1+RREF77''' + Eol;
  Check(FileIs('answer.edi', Answer), 'bytes of the answer');

  Check(Refused(Interchange('LIN+1++5:EN''', '9')), 'wrong number of segments refused');
  Check(Refused(Interchange('LIN+1++5:EN''LIN+1++6:EN''', '5')), 'line used twice refused');
  Check(Refused(Interchange('LIN+1++5:EN''PRI+AAA:1x''', '5')), 'wrong price refused');
  Check(OrderCount = 1, 'nothing stays of a wrong interchange');

  Lines := '';
  for I := 1 to 1200 do
    Lines := Lines + 'LIN+' + IntToStr(I) + '++' + IntToStr(5000 + I) + ':EN''IMD+F++:::Item ' +
      IntToStr(I) + '''QTY+21:' + IntToStr(I) + ':PCE''PRI+AAA:1.5''';
  SaveText('large.edi', Interchange(Lines, '4803'));
  Check(ImportOrders('large.edi') = 1, 'large interchange');
  Check(OrderTotal('777') = 1080900, 'total of the large order');
  Lines := OrderSummary('777');
  Check(Pos('1200 6200           Item 1200               1800.00' + Eol, Lines) > 0,
    'last line of the large order');
  Check(Pos(' 17 5017           Item 17                   25.50' + Eol, Lines) > 0,
    'line of the large order');
  ClearOrders;
  Check(OrderCount = 0, 'orders cleared');
  Writeln('PASS');
end.
