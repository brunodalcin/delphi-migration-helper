program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, Classes, TestKit, StockReport;
var
  Lines: TStringList;
begin
  WriteHex('old.bin',
    '424F4C5400000000' + '00000000' + '07000000' +
    '4E55542D31300000' + '00000000' + '2A000000');
  Lines := TStringList.Create;
  try
    LoadReport('old.bin', Lines);
    Check(Lines.Count = 2, 'line count');
    Check(Lines[0] = 'BOLT        7', 'first line');
    Check(Lines[1] = 'NUT-10      42', 'second line');
  finally
    Lines.Free;
  end;
  Writeln('PASS');
end.
