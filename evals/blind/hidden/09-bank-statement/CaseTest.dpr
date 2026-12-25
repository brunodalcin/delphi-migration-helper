program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, BankStatement;
const
  Ledger = '303031323334352D362020203230303430333035506164617269612053E36F204A6F73E920962063' +
    '6166E920202020202020202020202020202020202020202020202D313235300D0A30303132333435' +
    '2D3620202032303034303330364465706F7369746F20322020202020202020202020202020202020' +
    '2020202020202020202020202020202020202020202020350D0A';

function HexOf(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    Result := Result + IntToHex(Ord(Text[I]), 2);
end;

function Line(const Text: string): string;
begin
  Result := HexOf(Text + StringOfChar(' ', 60 - Length(Text)) + #13#10);
end;

var
  Input: string;
  I: Integer;
begin
  { 20 movements, so that the file has more than one buffer }
  Input := Line('00012345-6   C0000000100000');
  Input := Input + HexOf('120040305Padaria S') + 'E3' + HexOf('o Jos') + 'E920' + '96' +
    HexOf(' caf') + 'E9' + HexOf(StringOfChar(' ', 14)) + HexOf('D0000000001250') + '0D0A';
  for I := 2 to 20 do
    Input := Input + HexOf('120040306' + Format('%-37s', ['Deposito ' + IntToStr(I)]) +
      'C0000000000005') + '0D0A';
  Input := Input + Line('9            C0000000098845');
  WriteHex('in.txt', Input);
  ImportStatement('in.txt');
  Check(StatementAccount = '0012345-6', 'account');
  Check(MovementCount = 20, 'number of movements');
  Check(MovementText(0) = '2004-03-05 Padaria S' + Txt([$E3]) + 'o Jos' + Txt([$E9]) + ' ' +
    Txt([$2013]) + ' caf' + Txt([$E9]) + ' -12.50', 'movement with accents');
  Check(MovementText(19) = '2004-03-06 Deposito 20 0.05', 'last movement');
  Check(IsBalanced, 'balance');
  Check(FindMovement('deposito 7') = 6, 'find');
  Check(FindMovement('boleto') = -1, 'not found');
  ExportLedger('ledger.txt');
  Check(Copy(ReadHex('ledger.txt'), 1, 292) = Ledger, 'bytes of the ledger');
  Check(Length(ReadHex('ledger.txt')) = 20 * 73 * 2, 'size of the ledger');
  Writeln('PASS');
end.
