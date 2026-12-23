program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, ImportaDos;
begin
  UseOtherCodePage;
  WriteHex('old.dat',
    '4A6F7382' + '20202020202020202020202020202020' +
    '436F6E63656987C66F' + '2020202020202020202020');
  Check(LerNomeDos('old.dat', 0) = Txt([$4A, $6F, $73, $E9]), 'first name');
  Check(LerNomeDos('old.dat', 1) =
    Txt([$43, $6F, $6E, $63, $65, $69, $E7, $E3, $6F]), 'second name');
  Writeln('PASS');
end.
