program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, EtiquetaBalanca;
begin
  UseOtherCodePage;
  GravarEtiqueta('out.bin', Txt([$50, $E3, $6F, $20, $66, $72, $61, $6E, $63, $EA, $73]), 199);
  Check(ReadHex('out.bin') = '50E36F206672616E63EA73' + '202020202020202020' +
    '3030303030313939', 'label bytes');
  Writeln('PASS');
end.
