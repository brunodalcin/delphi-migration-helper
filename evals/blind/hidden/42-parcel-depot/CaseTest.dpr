program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, PdDepot;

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

function HexOf(const S: string; Width: Integer): string;
var
  I: Integer;
begin
  Result := IntToHex(Length(S), 2);
  for I := 1 to Width do
    if I <= Length(S) then
      Result := Result + IntToHex(Ord(S[I]), 2)
    else
      Result := Result + '00';
end;

var
  A, B, C, D, Upper: string;
  Greeting: WideString;
  Failed: Boolean;
begin
  A := NewCode('PA', 12345678, 'br');
  B := NewCode('RR', 47312482, 'BR');
  C := NewCode('PA', 900001, 'BR');
  D := NewCode('SX', 77, 'PT');
  Check((A = 'PA123456785BR') and (B = 'RR473124829BR'), 'parcel codes');
  Check(ValidCode(B) and not ValidCode('RR473124828BR') and not ValidCode('RR47312482BR'),
    'check digit');
  Upper := 'Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves';
  WriteLines('notice.txt', [A + ';Livraria Sol;' + Upper + ';Rua S' + Char($E3) +
    'o Jo' + Char($E3) + 'o, 12;01310-100;480;20x15x4;', B +
    ';Livraria Sol;Ana Prado;Av. Paulista 900;01310-000;4100;30x30x30;25990',
    C + ';Casa do Ch' + Char($E1) + ';Rui Lima;Rua Augusta 5;01305-000;950;10x10x10;990',
    D + ';Porto;Lia;Rua X;99999-999;100;1x1x1;0']);
  OpenDepot('Dep' + Char($F3) + 'sito Sul');
  BuildZones('1000000;1299999;C1'#13#10'1300000;1399999;C2'#13#10'20000000;28999999;RIO', 'zones.dat');
  Check(ReadHex('zones.dat') = '5A4E30320300000040420F001FD61300024331000000000020D61300BF5C15000243320000000000002D31013F' +
    '81BA010352494F00000000', 'table of zones');
  WriteHex('office.dat', '5A4E30320200000020D61300DF5C15000243320000000000' + '002D3101FF8CBA010352494F00000000');
  LoadZones('office.dat');
  LoadNotice('notice.txt');
  Receive(A);
  Receive(B);
  Receive(C);
  Check(ZoneOfParcel(A) = 'C2', 'zone');
  Failed := False;
  try
    Receive(D);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'post code without a zone');
  Failed := False;
  try
    LoadZones('notice.txt');
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'other file is no table of zones');
  LoadZones('zones.dat');
  Check(PriceOfParcel(A) = 6.90, 'price by weight');
  Check(PriceOfParcel(B) = 19.40, 'price with cash on delivery');
  Check(PriceOfParcel(C) = 11, 'lowest price of the cash');
  Check(SearchParcels('sol') = A + ',' + B, 'search');
  Check(SearchParcels('GON' + Char($C7) + 'ALVES, rua s' + Char($E3) + 'o') = A, 'search with accents');
  Check(SearchParcels('gon') = '', 'only whole words');

  Check(StartRoute('C2', 'F' + Char($E1) + 'bio', 5200) = 2, 'parcels in the van');
  SaveText('sheet.txt', RouteSheet);
  SameFile('sheet.txt', 'Zone C2, F' + Char($E1) + 'bio'#13#10 +
    '01 ' + Char($CC) + 'PA009000011BRt' + Char($CE) + ' Rui Lima            01305-000 9.90'#13#10 +
    '02 ' + Char($CC) + 'PA123456785BRH' + Char($CE) + ' Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves      01310-100 0.00'#13#10 +
    '2 parcels, 1430 g, to collect 9.90'#13#10);
  Greeting := 'Hi ';
  Greeting := Greeting + WideChar($4F60) + WideChar($E9);
  SaveRoute('route.dat', 2004, 3, 18, Greeting);
  Check(ReadHex('route.dat') = '5254037ECA31010580480069002000604FE900050046E162696F020000000D0050413030393030303031314252' +
    '0800527569204C696D610D0052756120417567757374612035B6030000DE0300000D0050413132333435363738' +
    '3542520E004A6F73E920476F6EE7616C76657310005275612053E36F204A6FE36F2C203132E001000000000000', 'route for the terminal');
  WriteHex('back.dat', HexOf(C, 13) + '01' + HexOf('Lu' + Char($ED) + 'sa', 20) + '0C00' +
    '10208095FF00010A9F7F81FF' + HexOf(A, 13) + '00' + HexOf('', 20) + '0000');
  Check(FinishRoute('back.dat') = 9.90, 'cash of the driver');
  Check((StateOf(C) = 'delivered') and (StateOf(A) = 'in the depot'), 'states after the route');
  SaveDelivered('archive.txt');
  SameFile('archive.txt', 'PA009000011BR;Rui Lima;Lu' + Char($ED) + 'sa;9.90;10208095FF00010A9F7F81FF;21805;0EC61CAB'#13#10);
  Check(CheckDelivered('archive.txt'), 'archive is good');
  WriteLines('bad.txt', [C + ';Rui;x;1.00;;0;0000ABCD']);
  Check(not CheckDelivered('bad.txt'), 'changed archive');
  Check(DepotSummary = 'Dep' + Char($F3) +
    'sito Sul: expected 1 in the depot 2 on route 0 delivered 1 returned 0', 'summary');
  Writeln('PASS');
end.
