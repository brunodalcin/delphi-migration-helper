program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, ConfigEstacao;
const
  OldFile = '42616C63E36F2031' + '0000000000000000' + '00000000' + '901F0000';
var
  Nome, Esperado: string;
  Porta: Integer;
begin
  UseOtherCodePage;
  Esperado := Txt([$42, $61, $6C, $63, $E3, $6F, $20, $31]);
  WriteHex('old.cfg', OldFile);
  LerConfig('old.cfg', Nome, Porta);
  Check(Nome = Esperado, 'name from old file');
  Check(Porta = 8080, 'port from old file');
  GravarConfig('new.cfg', Esperado, 8080);
  Check(ReadHex('new.cfg') = OldFile, 'saved bytes');
  Writeln('PASS');
end.
