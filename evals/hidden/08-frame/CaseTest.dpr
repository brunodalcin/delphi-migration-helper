program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, Transport;
begin
  SendText('out.bin', 'ABCD');
  Check(ReadHex('out.bin') = '04000000' + '41424344' + '04', 'frame bytes');
  SendText('out.bin', '');
  Check(ReadHex('out.bin') = '0000000000', 'empty frame');
  Writeln('PASS');
end.
