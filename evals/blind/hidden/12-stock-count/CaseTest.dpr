program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, StockCount;
const
  Collector = '373839313030303130303130334130312D30322020202031320D0A37383931303030313030313033' +
    '4231302020202020202020350D0A353520202020202020202020204333202020202020203130300D' +
    '0A373839313030303130303130334130312D3032202020202D320D0A392020202020202020202020' +
    '204130312D30322020202020370D0A';
  OldCollector = '373839313030303130303130334130312D30322020202031327C3738393130303031303031303342' +
    '31302020202020202020357C35352020202020202020202020433320202020202020313030';
  Products = '35353D436166E920746F727261646F0D0A373839313030303130303130333DC16775612035303020' +
    '6D6C20962067E1730D0A';
  Summary = '3535202020202020202020202020202020202031303020436166E920746F727261646F0D0A373839' +
    '3130303031303031303320202020202020313520C167756120353030206D6C20962067E1730D0A39' +
    '2020202020202020202020202020202020202020372028756E6B6E6F776E290D0A';
  Many = 2000;

procedure ManyPositions;
var
  I, Total: Integer;
begin
  ClearCount;
  for I := Many downto 1 do
    AddReading(Format('%.6d', [I * 7919 mod 10007]), 'P' + IntToStr(I mod 9), I);
  Check(PositionCount = Many, 'number of positions');
  for I := 1 to Many - 1 do
    Check(PositionText(I - 1) < PositionText(I), 'positions in order');
  Total := 0;
  for I := 1 to Many do
  begin
    Check(QuantityAt(Format('%.6d', [I * 7919 mod 10007]), 'p' + IntToStr(I mod 9)) = I,
      'quantity of position ' + IntToStr(I));
    Inc(Total, QuantityOf(Format('%.6d', [I * 7919 mod 10007])));
  end;
  Check(Total = Many * (Many + 1) div 2, 'total of all positions');
  RemovePlace('P4');
  Check(PositionCount = Many - 222, 'positions after a place is removed');
  Check(QuantityAt(Format('%.6d', [5 * 7919 mod 10007]), 'P5') = 5, 'position that stays');
  Check(QuantityAt(Format('%.6d', [4 * 7919 mod 10007]), 'P4') = 0, 'position that was removed');
end;

begin
  AddReading('200', 'A2', 3);
  AddReading('100', 'A1', 1);
  AddReading('200', 'A1', 2);
  AddReading('200', 'a2', 4);
  Check(PositionCount = 3, 'three positions');
  Check(PositionText(0) = '100 A1 1', 'first position');
  Check(PositionText(1) = '200 A1 2', 'second position');
  Check(PositionText(2) = '200 A2 7', 'third position');
  Check(QuantityOf('200') = 9, 'quantity in two places');
  ManyPositions;
  ClearCount;
  WriteHex('col.txt', Collector);
  Check(LoadCollector('col.txt') = 5, 'readings in the file');
  Check(PositionCount = 4, 'positions from the file');
  Check(PositionText(0) = '55 C3 100', 'position from the file');
  Check(QuantityAt('7891000100103', 'A01-02') = 10, 'corrected quantity');
  WriteHex('names.txt', Products);
  LoadProducts('names.txt');
  SaveSummary('sum.txt');
  Check(ReadHex('sum.txt') = Summary, 'summary bytes');
  ClearCount;
  WriteHex('col2.txt', OldCollector);
  Check(LoadCollector('col2.txt') = 3, 'readings of an older collector');
  Check(QuantityOf('7891000100103') = 17, 'quantity from an older collector');
  Writeln('PASS');
end.
