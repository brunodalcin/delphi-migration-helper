program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, ArvoreProdutos, ArquivoPosicao;
begin
  AdicionarNo('P1', FakePointer);
  Check(BuscarNo('P1') = FakePointer, 'node pointer');
  Check(BuscarNo('P2') = nil, 'missing node');
  GravarPosicao('out.bin', 77, 5, 9);
  Check(ReadHex('out.bin') = '4D0000000500000009000000', 'position file');
  Writeln('PASS');
end.
