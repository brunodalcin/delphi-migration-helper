program CaseTest;
{$APPTYPE CONSOLE}
uses {$IFDEF FPC}heaptrc,{$ENDIF} { finds writes past the end of a block }
  SysUtils, TestKit, PoolMemoria, Auditoria;
var
  A, B: Pointer;
begin
  A := AlocarBloco(64, FakePointer);
  B := AlocarBloco(32, nil);
  FillChar(A^, 64, $AA);
  FillChar(B^, 32, $BB);
  Check(DonoDoBloco(A) = FakePointer, 'owner');
  Check(TamanhoDoBloco(A) = 64, 'size');
  Check(DonoDoBloco(B) = nil, 'second owner');
  Check(TamanhoDoBloco(B) = 32, 'second size');
  LiberarBloco(B);
  LiberarBloco(A);
  Writeln('PASS');
end.
