program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, FixedField;
var
  P: TPanel;
  I: Integer;
begin
  FillChar(P, SizeOf(P), 0);
  for I := 0 to 15 do P.Guard[I] := 12345;
  SetTitle(P, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ12');
  for I := 0 to 15 do Check(P.Guard[I] = 12345, 'guard overwritten');
  Check(GetTitle(P) = 'ABCDEFGHIJKLMNO', 'truncated title');
  SetTitle(P, 'Stock');
  Check(GetTitle(P) = 'Stock', 'short title');
  Writeln('PASS');
end.
