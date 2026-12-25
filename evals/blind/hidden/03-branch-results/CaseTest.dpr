program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, BranchResults;
const
  { # comment / Centro / S?o Jos? (accents) / Nova without target, visits and orders / Zero target with sales }
  Input = '23204D6172636F0D0A' +
    '43656E74726F3B31323530302E35303B31303030303B3430303B3132350D0A' +
    '53E36F204A6F73E93B383030303B31363030303B3230303B35300D0A' +
    '4E6F76613B303B303B303B300D0A' +
    '4F75746C65743B3930302E32353B303B31303B300D0A';
var
  I: Integer;
begin
  WriteHex('in.txt', Input);
  LoadResults('in.txt');
  Check(BranchCount = 4, 'number of branches');
  Check(BranchLine(0) = 'Centro              12500.50   125.0      100.00    31.3', 'Centro');
  Check(BranchLine(1) = 'Nova                    0.00     0.0        0.00     0.0', 'Nova');
  Check(BranchLine(2) = 'Outlet                900.25     0.0        0.00     0.0', 'Outlet');
  Check(BranchLine(3) = 'S' + Txt([$E3]) + 'o Jos' + Txt([$E9]) +
    '             8000.00    50.0      160.00    25.0', 'accents');
  Check(TotalLine = 'TOTAL               21400.75    82.3      122.29    28.7', 'total');
  for I := 0 to 3 do
    Check(Length(BranchLine(I)) = 56, 'line width');
  Check(BestBranch = 'Centro', 'best branch');
  Writeln('PASS');
end.
