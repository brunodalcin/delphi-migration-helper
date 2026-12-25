program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, Windows, TestKit, FormPrinter;
const
  Prices = 'Prices with tax                                   Page ';

procedure Save(const FileName: string; const L: array of string);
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

{ The bytes of the text in the OEM table of this Windows }
function OemHex(const Text: string): string;
var
  Raw, Oem: AnsiString;
  I: Integer;
begin
  Raw := AnsiString(Text);
  SetLength(Oem, Length(Raw));
  CharToOemBuffA(PAnsiChar(Raw), PAnsiChar(Oem), Length(Raw));
  Result := '';
  for I := 1 to Length(Oem) do
    Result := Result + IntToHex(Ord(Oem[I]), 2);
end;

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    Check((I <= Length(Expected)) and (Got[I] = Expected[I]), What + ' near: ' + Copy(Got, I, 60));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

function Refused(const DataLine: string): Boolean;
begin
  Save('bad.txt', ['CODE:I;NAME:S;CITY:S;QTY:N;PRICE:N;DAY:D', DataLine]);
  Result := False;
  try
    OpenForm('form.txt', 'bad.txt');
    FormText;
  except
    on Exception do
      Result := True;
  end;
end;

var
  Acute, Cedilla, Tiete, Expected, Doces: string;
begin
  Acute := Txt([$E9]);
  Cedilla := Txt([$E7]);
  Tiete := 'Tiet' + Txt([$EA]);
  Doces := 'Doces da V' + Txt([$F3]);
  Save('form.txt', ['PAGE 14 60', '[TITLE]', '!SALES OF {UPPER(COMPANY)}', 'Printed on {TODAY|10}',
    '[HEADER]', '~CODE  NAME                   QTY     PRICE       TOTAL', '[DETAIL]',
    '{CODE|4}  {NAME|-18}{QTY|8}{PRICE|10.2}{QTY * PRICE|12.2}{IF(QTY > 99, ''*'', '''')|-2}',
    '[GROUP CITY]', '  {CITY|-14} {ROWS|3} items {SUM(QTY)|6}', '', '[TOTAL]',
    'ROWS: {ROWS}  LAST: {DAY}  {LEFT(NAME, 5) + ''.''}  AVERAGE {SUM(QTY) / ROWS|8.1}',
    '[FOOTER]', '{NOTE|-50}Page {PAGE}']);
  Save('data.txt', ['CODE:I;NAME:S;CITY:S;QTY:N;PRICE:N;DAY:D',
    '1;P' + Acute + ' de moleque;Itu;12;1.25;20020301', '2;Pudim;Itu;3;14.10;20020302',
    '15;Caf' + Acute + ' com a' + Cedilla + Txt([$FA]) + 'car e canela;Salto;150;0.90;20020305',
    '16;Mel;Salto;;22.00;', '17;Goiabada;Salto;1250;8.40;20020310',
    '18;Queijo;' + Tiete + ';2;31.00;20020311']);
  OpenForm('form.txt', 'data.txt');
  SetFormText('company', Doces);
  SetFormText('note', 'Prices with tax');
  SetFormDate('Today', EncodeDate(2002, 4, 1));
  Expected := 'SALES OF DOCES DA V' + Txt([$D3]) + #13#10'Printed on 01/04/2002'#13#10 +
    'CODE  NAME                   QTY     PRICE       TOTAL'#13#10 +
    '   1  P' + Acute + ' de moleque           12      1.25       15.00'#13#10 +
    '   2  Pudim                    3     14.10       42.30'#13#10 +
    '  Itu              2 items     15'#13#10#13#10 +
    '  15  Caf' + Acute + ' com a' + Cedilla + Txt([$FA]) + 'car e      150      0.90      135.00*'#13#10 +
    '  16  Mel                            22.00        0.00'#13#10 +
    '  17  Goiabada             1,250      8.40   10,500.00*'#13#10 +
    '  Salto            3 items  1,400'#13#10#13#10 +
    '  18  Queijo                   2     31.00       62.00'#13#10 + Prices + '1'#13#10#12 +
    'CODE  NAME                   QTY     PRICE       TOTAL'#13#10 +
    '  ' + Tiete + '            1 items      2'#13#10#13#10 +
    'ROWS: 6  LAST: 11/03/2002  Queij.  AVERAGE    236.2'#13#10 +
    #13#10#13#10#13#10#13#10#13#10#13#10#13#10#13#10#13#10 + Prices + '2'#13#10#12;
  CheckSame(FormText, Expected, 'text of the form');
  Check(FormPages = 2, 'number of pages');

  Save('label.txt', ['PAGE 5 40', '[TITLE]', '!{WHO}', '[HEADER]', '~{NAME|-12} {CODE|5}', '[DETAIL]',
    '{CODE} of {ROWS}: {NAME}, {ROWS * 5}', '[TOTAL]', '{IF(TAX = 7.5, ''yes'', ''no'')} {TAX|8.3}']);
  Save('one.txt', ['CODE:I;NAME:S', '7;' + Tiete]);
  OpenForm('label.txt', 'one.txt');
  SetFormText('Who', Doces);
  SetFormNumber('Tax', 7.5);
  PrintForm('out.prn');
  CheckSame(ReadHex('out.prn'), '1B401B4305' + '1B45' + OemHex(Doces) + '1B460D0A' + '0F' +
    OemHex(Tiete + '            7') + '120D0A' + OemHex('7 of 1: ' + Tiete + ', 5') + '0D0A' +
    OemHex('yes    7.500') + '0D0A0C', 'bytes for the printer');

  Check(Refused('x;Mel;Salto;1;22.00;20020301'), 'invalid integer refused');
  Check(Refused('1;Mel;Salto;1;22.00;20021301'), 'invalid date refused');
  Check(Refused('1;Mel;Salto'), 'missing fields refused');
  Check(Refused('1;Mel;Salto;1;22.00;20020301'), 'unknown name refused');
  CloseForm;
  Writeln('PASS');
end.
