program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, Classes, TestKit, MenuAcoes, AtalhosTeclado, Despachante;
var
  A, B: TComponent;
begin
  A := TComponent.Create(nil);
  B := TComponent.Create(nil);
  VincularAcao(A, FakePointer);
  Check(AcaoDoComponente(A) = FakePointer, 'dispatched action');
  CopiarAtalho(A, B);
  Check(AcaoDoComponente(B) = FakePointer, 'copied shortcut');
  A.Free;
  B.Free;
  Writeln('PASS');
end.
