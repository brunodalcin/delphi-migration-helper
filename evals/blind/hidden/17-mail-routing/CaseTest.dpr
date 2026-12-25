program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, MailRouting;
const
  RulesFile = '232072656772617320646F20636F727265696F0D0A3530207C202A2E7064663B2A2E746966207C20' +
    '4172717569766F20476572616C0D0A3130207C20696E763F3F3F3F2E2A3B6E662A2E706466207C20' +
    '46696E616EE761730D0A0D0A3230207C20636F7461E7E36F2A2E2A207C20436F6D707261730D0A31' +
    '30207C20696E76303431372E706466207C2044697265746F7269610D0A35207C202A757267656E74' +
    '652A207C2044697265746F7269610D0A3330207C202A2E646F3F207C20536563726574617269610D' +
    '0A';
  LogFile = '443A5C5363616E735C323030345C4D61722E2E2E5C636F6E747261746F20736F6369616C2E746966' +
    '202D3E204172717569766F20476572616C0D0A433A5C696E5C494E56303431372E50444620202020' +
    '20202020202020202020202020202020202020202D3E2046696E616EE761730D0A434F5441C7C34F' +
    '2031322E786C732020202020202020202020202020202020202020202020202020202D3E20436F6D' +
    '707261730D0A433A5C696E5C696E763034313720757267656E74652E706466202020202020202020' +
    '202020202020202D3E2044697265746F7269610D0A706C616E74612E647767202020202020202020' +
    '202020202020202020202020202020202020202020202D3E2066726F6E74206465736B0D0A352066' +
    '696C65730D0A';
  LongName = 'D:\Scans\2004\Mar#E7#o\Contratos\contrato social.tif';

procedure CheckRule(Index: Integer; const Expected: string);
begin
  Check(RuleText(Index) = Expected, 'rule ' + IntToStr(Index) + ': ' + RuleText(Index));
end;

procedure CheckRoute(const FileName, Expected: string);
var
  Department: string;
begin
  Department := RouteFile(FileName);
  Check(Department = Expected, FileName + ' goes to ' + Department);
end;

var
  Path, Finance: string;
  I: Integer;
begin
  Finance := 'Finan' + Txt([$E7]) + 'as';
  Path := StringReplace(LongName, '#E7#', Txt([$E7]), []);
  AddRule(9, '*.txt', 'nine');
  AddRule(3, '*.txt', 'three');
  AddRule(7, '*.txt', 'seven');
  AddRule(1, '*.bmp', 'one');
  AddRule(3, '*.*', 'three again');
  CheckRule(0, '1 *.bmp one');
  CheckRule(1, '3 *.txt three');
  CheckRule(2, '3 *.* three again');
  CheckRule(3, '7 *.txt seven');
  CheckRule(4, '9 *.txt nine');
  AddRule(2, 'a*.txt', 'two');
  CheckRule(1, '2 a*.txt two');
  CheckRoute('b.txt', 'three');
  CheckRoute('a.txt', 'two');
  CheckRoute('a.bmp', 'one');
  ClearRouting;
  for I := 1 to 60 do
    AddRule(I * 37 mod 61, '*.' + IntToStr(I), 'D' + IntToStr(I));
  for I := 0 to 59 do
    Check(StrToInt(Copy(RuleText(I), 1, Pos(' ', RuleText(I)) - 1)) = I + 1, 'order of 60 rules');
  ClearRouting;
  WriteHex('rules.txt', RulesFile);
  LoadRules('rules.txt');
  Check(RuleCount = 6, 'number of rules');
  CheckRule(1, '10 inv????.*;nf*.pdf ' + Finance);
  CheckRoute(Path, 'Arquivo Geral');
  CheckRoute('C:\in\INV0417.PDF', Finance);
  CheckRoute('COTA' + Txt([$C7, $C3]) + 'O 12.xls', 'Compras');
  CheckRoute('C:\in\inv0417 urgente.pdf', 'Diretoria');
  CheckRoute('planta.dwg', 'front desk');
  Check(FilesFor(Finance) = 1, 'files for one department');
  Check(FilesFor('front desk') = 1, 'files for the front desk');
  Check(ScreenName(Path, 30) = 'D:\Scan...\contrato social.tif', 'short name: ' + ScreenName(Path, 30));
  Check(ScreenName('planta.dwg', 30) = 'planta.dwg', 'name that fits');
  SaveLog('log.txt');
  Check(ReadHex('log.txt') = LogFile, 'log bytes');
  Writeln('PASS');
end.
