program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, RawRecords;
var
  Items: array[0..7] of TStockRec;
  I: Integer;
begin
  for I := 0 to 7 do
  begin
    Items[I].Id := I;
    Items[I].Quantity := 1 shl I;
  end;
  Check(SumQuantities(@Items[0], 4) = 15, 'sum of four');
  Check(SumQuantities(@Items[0], 0) = 0, 'empty sum');
  Writeln('PASS');
end.
