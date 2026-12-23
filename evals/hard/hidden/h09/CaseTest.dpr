program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, Anexos;
var
  I: Integer;
  Entrada, Saida: string;
begin
  UseOtherCodePage;
  Entrada := '';
  Saida := '';
  for I := 0 to 255 do
  begin
    Entrada := Entrada + IntToHex(I, 2);
    Saida := Saida + IntToHex(I xor $5A, 2);
  end;
  WriteHex('in.bin', Entrada + '7F');
  ProtegerAnexo('in.bin', 'out.bin');
  Check(ReadHex('out.bin') = Saida + '25', 'protected bytes');
  ProtegerAnexo('out.bin', 'back.bin');
  Check(ReadHex('back.bin') = Entrada + '7F', 'round trip');
  Writeln('PASS');
end.
