program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, LabelFile;
begin
  SaveLabel('out.bin', 'BOX-01');
  Check(ReadHex('out.bin') = '424F582D3031', 'label bytes');
  SaveLabel('out.bin', '');
  Check(ReadHex('out.bin') = '', 'empty label');
  Writeln('PASS');
end.
