program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, Assinatura;
begin
  UseOtherCodePage;
  Check(AssinarBoleto(Txt([$50, $61, $67, $E1, $76, $65, $6C, $20, $20AC, $31, $30])) =
    '4D9E4605', 'signature');
  Check(AssinarBoleto('') = '00000000', 'empty signature');
  Writeln('PASS');
end.
