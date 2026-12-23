program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, FilaPdv;
begin
  UseOtherCodePage;
  EnviarMensagem('out.bin', Txt([$50, $E3, $6F]));
  if SizeOf(Char) = 1 then
    Check(ReadHex('out.bin') = '01' + '03000000' + '50E36F', 'protocol 1')
  else
    Check(ReadHex('out.bin') = '02' + '03000000' + '5000E3006F00', 'protocol 2');
  Writeln('PASS');
end.
