program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, PhTypes, PhCounter;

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

function Codes(const List: TIntegerArray): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(List) do
    Result := Result + IntToStr(List[I]) + ' ';
end;

var
  Jose, Upper: string;
  Failed: Boolean;
begin
  Jose := 'Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves';
  Upper := 'PO' + Char($C7) + Char($C3) + 'O';
  WriteLines('drugs.txt', ['# code;name;form;price;class;substance',
    '310;Morfin Retard 30mg;caps;41.90;C;Morphine', '20;Aspirin 500;tablet;8.50;F;acetylsalicylic acid',
    '21;Generic AAS 500;Tablet;3.20;F;Acetylsalicylic Acid', '25;Cardio AAS;tablet;5.75;;acetylsalicylic acid',
    '140;Amoxil 500mg;caps;27.35;A;amoxicillin', '150;' + Upper + ' DA V' + Char($D3) + ';syrup;12.00;F;',
    '160;Varfine 5mg;tablet;19.99;P;warfarin']);
  WriteLines('batches.txt', ['310;L90;12/05;5', '310;L88;04/04;1', '310;L70;02/04;9', '20;A1;01/06;40',
    '140;X7;03/04;3', '160;W2;08/04;2', '160;W1;08/04;2']);
  OpenCounter('Farm' + Char($E1) + 'cia Boa Vista', '12.345.678/0001-90', '18/03/2004', 'register.txt');
  LoadDrugs('drugs.txt');
  LoadBatches('batches.txt');
  AddInteraction('Warfarin', 'acetylsalicylic acid', 'risk of bleeding');

  Check(StockOf(310) = 6, 'expired batch does not count');
  Check(StockOf(140) = 3, 'valid until the end of the month');
  Check(Codes(SearchDrugs('aas')) = '21 25 ', 'search by a part of the name');
  Check(Codes(SearchDrugs('500 a')) = '20 21 140 ', 'search by two parts');
  Check(Codes(SearchDrugs('a')) = '20 140 21 25 150 160 310 ', 'names that start with the text come first');
  Check(Codes(SearchDrugs('po' + Char($E7) + Char($E3) + 'o')) = '150 ', 'search with accents');
  Check(Codes(SearchDrugs('zinc')) = '', 'nothing found');
  Check(Codes(Equivalents(20)) = '21 25 ', 'equivalents');

  Check(Dispense('patient=' + Jose + #13#10'birth=02/09/31'#13#10'doctor=Helena Prado'#13#10 +
    'licence=45.210'#13#10'date=10/03/2004'#13#10'plan=4539 1488 0343 6467,30'#13#10 +
    'item=310,2,2,15,take with a glass of water after a meal'#13#10'item=160,3,1,1'#13#10 +
    'item=20,1,3,5') = 109.14, 'total of the patient');
  Check(LabelCount = 3, 'labels');
  SaveText('label1.txt', LabelText(0));
  SaveText('label2.txt', LabelText(1));
  SaveText('label3.txt', LabelText(2));
  SameFile('label1.txt', '       Farm' + Char($E1) + 'cia Boa Vista       '#13#10 +
    'Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves                  '#13#10 +
    'Morfin Retard 30mg      2 x caps'#13#10 +
    'Every 12 hours, for 15 days,    '#13#10 +
    'take with a glass of water after'#13#10 +
    'a meal                          '#13#10 +
    'Batch L88             exp. 04/04'#13#10 +
    'Batch L90             exp. 12/05'#13#10 +
    'Dr. Helena Prado      18/03/2004'#13#10);
  SameFile('label2.txt', '       Farm' + Char($E1) + 'cia Boa Vista       '#13#10 +
    'Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves                  '#13#10 +
    'Varfine 5mg           3 x tablet'#13#10 +
    'Once a day                      '#13#10 +
    'Batch W1              exp. 08/04'#13#10 +
    'Batch W2              exp. 08/04'#13#10 +
    'Dr. Helena Prado      18/03/2004'#13#10);
  SameFile('label3.txt', '       Farm' + Char($E1) + 'cia Boa Vista       '#13#10 +
    'Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves                  '#13#10 +
    'Aspirin 500           1 x tablet'#13#10 +
    'Every 8 hours, for 5 days       '#13#10 +
    'Batch A1              exp. 01/06'#13#10 +
    'Dr. Helena Prado      18/03/2004'#13#10);
  Check(WarningCount = 1, 'warnings');
  Check(WarningText(0) = 'Varfine 5mg + Aspirin 500: risk of bleeding', 'interaction');
  Check(StockOf(310) = 4, 'stock after the sale');

  Dispense('PATIENT=Ana'#13#10'BIRTH=19/03/98'#13#10'DOCTOR=R. Lima'#13#10'LICENCE=777'#13#10 +
    'DATE=18/03/2004'#13#10'ITEM=310,1');
  Check((WarningCount = 1) and (WarningText(0) = 'Morfin Retard 30mg: patient is 5 years old'),
    'child');
  SameFile('register.txt', '20040318|000310|0001|L88|Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves|45210|5710'#13#10 +
    '20040318|000310|0001|L90|Jos' + Char($E9) + ' Gon' + Char($E7) + 'alves|45210|CB16'#13#10 +
    '20040318|000310|0001|L90|Ana|777|5F05'#13#10);
  Check(RegisterOk, 'register is intact');
  Check(RegisteredQuantity(310) = 3, 'registered quantity');
  WriteLines('changed.txt', ['20040318|000310|0009|L90|Ana|777|0000']);
  OpenCounter('X', '1', '18/03/2004', 'changed.txt');
  Check(not RegisterOk, 'changed register');

  OpenCounter('Farm', '12.345.678/0001-90', '18/03/2004', 'other.txt');
  LoadDrugs('drugs.txt');
  LoadBatches('batches.txt');
  Dispense('PATIENT=Eva'#13#10'BIRTH=05/01/1980'#13#10'DOCTOR=R. Lima'#13#10'LICENCE=777'#13#10 +
    'DATE=18/03/2004'#13#10'PLAN=4539148803436467,50'#13#10'ITEM=140,1'#13#10'ITEM=160,1');
  SaveClaims('claims.txt');
  SameFile('claims.txt', 'H12345678000190                                        00001'#13#10 +
    'C4539148803436467     77700014000120040318000001368    00002'#13#10 +
    'C4539148803436467     77700016000120040318000001000    00003'#13#10 +
    'T000002000000002368                                    00004'#13#10);
  SaveShelfFile('shelf.dat');
  Check(ReadHex('shelf.dat') = '534846317ECA310107001400000052030000464173706972696E20353030202020202020202020202020201500' +
    '0000400100004647656E657269632041415320353030202020202020202020190000003F020000464361726469' +
    '6F2041415320202020202020202020202020208C000000AF0A000041416D6F78696C203530306D672020202020' +
    '2020202020202096000000B004000046504FC7C34F2044412056D320202020202020202020202020A0000000CF' +
    '0700005056617266696E6520356D6720202020202020202020202020360100005E100000434D6F7266696E2052' +
    '65746172642033306D67202020202020', 'file of the shelf readers');
  Check(ShelfPrice('shelf.dat', 160) = 19.99, 'price on the shelf');
  Check(ShelfPrice('shelf.dat', 161) = 0, 'price of an unknown drug');
  Failed := False;
  try
    Dispense('PATIENT=Eva'#13#10'LICENCE=777'#13#10'DATE=10/02/2004'#13#10'ITEM=20,1');
  except
    on EPharmacyError do
      Failed := True;
  end;
  Check(Failed, 'old prescription refused');
  Writeln('PASS');
end.
