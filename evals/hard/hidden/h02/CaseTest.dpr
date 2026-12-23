program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, ArquivoIndice;
var
  Nome: string;
begin
  UseOtherCodePage;
  Nome := Txt([$50, $E3, $6F, $20, $2013, $20, $41, $E7, $FA, $63, $61, $72]);
  WriteHex('old.idx', '0100000005000000' + '8E2881D9' + '07000000');
  Check(ProcurarIndice('old.idx', Nome) = 7, 'key from old index');
  GravarIndice('new.idx', Nome, 7);
  Check(ReadHex('new.idx') = '8E2881D9' + '07000000', 'saved key');
  Writeln('PASS');
end.
