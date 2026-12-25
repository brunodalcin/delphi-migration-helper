program CaseTest;
{$APPTYPE CONSOLE}
uses Windows, SysUtils, TestKit, AuHouse;

procedure WriteLines(const FileName: string; const L: array of string);
var
  F: TextFile;
  I: Integer;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  for I := 0 to High(L) do
    Writeln(F, L[I]);
  CloseFile(F);
end;

{ Each byte of the file as one character }
function FileText(const FileName: string): string;
var
  Hex: string;
  I: Integer;
begin
  Hex := ReadHex(FileName);
  Result := '';
  for I := 1 to Length(Hex) div 2 do
    Result := Result + Char(StrToInt('$' + Copy(Hex, I * 2 - 1, 2)));
end;

procedure SameText(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    Check((I <= Length(Expected)) and (Got[I] = Expected[I]),
      What + ': position ' + IntToStr(I));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

procedure SameFile(const FileName, Expected: string);
begin
  SameText(FileText(FileName), Expected, FileName);
end;

procedure SaveText(const FileName, Text: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  Write(F, Text);
  CloseFile(F);
end;

function BoardName: string;
begin
  Result := 'CaseTestBoard' + IntToStr(GetCurrentProcessId);
end;

function BoardHex: string;
var
  Mapping: THandle;
  View: PByte;
  I: Integer;
begin
  Result := '';
  Mapping := OpenFileMapping(FILE_MAP_READ, False, PChar(BoardName));
  Check(Mapping <> 0, 'memory of the screen');
  View := MapViewOfFile(Mapping, FILE_MAP_READ, 0, 0, 0);
  Check(View <> nil, 'memory of the screen is readable');
  for I := 1 to 72 do
  begin
    Result := Result + IntToHex(View^, 2);
    Inc(View);
  end;
  CloseHandle(Mapping);
end;

{ The numbers and the title until the zero at its end }
function BoardText: string;
var
  I: Integer;
begin
  Result := BoardHex;
  I := 49;
  while (I < Length(Result)) and (Copy(Result, I, 2) <> '00') do
    Inc(I, 2);
  Check(I < Length(Result), 'the title ends with a zero');
  Result := Copy(Result, 1, I - 1);
end;

var
  Failed: Boolean;
begin
  WriteLines('lots.txt', ['12'#9'Rel' + Char($F3) + 'gio de mesa franc' + Char($EA) + 's'#9'Casa Lima'#9'400'#9'300',
    '7'#9'Cadeira de jacarand' + Char($E1) + ', s' + Char($E9) + 'culo XIX, com bra' + Char($E7) + 'os e assento de palha'#9 +
    'Jos' + Char($E9) + #9'1200'#9'900', '20'#9'Map'#9'Casa lima'#9'60000'#9'',
    '21'#9'Coin'#9'Rui'#9'40'#9'30', '22'#9'Vase'#9'Rui'#9'100'#9'']);
  OpenSale('Leil' + Char($F5) + 'es ' + Char($C7) + 'elik & M' + Char($FC) + 'ller', 81, BoardName);
  LoadLots('lots.txt');
  RegisterBidder(5, 'Fran' + Char($E7) + 'ois Andr' + Char($E9) + ' ' + Char($C5) + 'berg', 'S' + Char($E3) + 'o Paulo', 0, False);
  RegisterBidder(9, 'Ana Prado', 'Lisboa', 100000, True);
  RegisterBidder(14, 'Lia', 'Porto', 320, False);
  WriteHex('forms.dat', '510005000200' + '0C0072010000' + '0700E8030000' + '510009000100' + '0C0072010000' +
    '500009000100' + '0C00FFFF0000' + '51000E000101' + '0C0088130000' + '510063000100' + '0C0088130000');
  Check(LoadWrittenBids('forms.dat') = 4, 'written bids of this sale');

  Check(NextLot = 7, 'first lot');
  Check((CurrentPaddle = 5) and (CurrentAmount = 600) and (AskingAmount = 625), 'written bid opens');
  Check(BoardText = '4155424F020000000700000058020000710200000500000043616465697261206465206A61636172616E64E12C2073E963756C6F205849582C20636F6D20627261E76F73206520', 'screen with a long title');
  SaveText('board1.txt', BoardText);
  Bid(9, 950);
  Check((CurrentPaddle = 5) and (CurrentAmount = 975), 'written bid answers');
  Bid(9, 1000);
  Check((CurrentPaddle = 9) and (AskingAmount = 1100), 'written bid is over');
  Failed := False;
  try
    Bid(5, 1150);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'amount that is not on the ladder');
  Check(Knock, 'sold');
  Check(NextLot = 12, 'second lot');
  Check((CurrentPaddle = 9) and (CurrentAmount = 370), 'two written bids of the same amount');
  Check(Knock, 'second lot sold');
  Check(NextLot = 20, 'third lot');
  Check((CurrentPaddle = 0) and (AskingAmount = 30000), 'nobody has the bid');
  Bid(5, 70000);
  Failed := False;
  try
    Bid(14, 71000);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'over the limit of the bidder');
  Check(Knock, 'third lot sold');
  NextLot;
  Bid(9, 20);
  Check(BoardText = '4155424F0C00000015000000140000001900000009000000436F696E', 'screen with a short title');
  SaveText('board2.txt', BoardText);
  Check(not Knock and (LotState(21) = 'passed'), 'below the reserve');
  Withdraw(22);
  Check(NextLot = 0, 'no more lots');

  Check(TotalFor(9) = 1370 + 274, 'dealer');
  Check(TotalFor(5) = 70000 + 12400 + 1116, 'premium in two steps and tax');
  Check(PaymentFor('CASA LIMA') = 70370 - 7000 - 37, 'payment of the seller');
  PrintSlip(5, 'slip.txt');
  Check(ReadHex('slip.txt') = '1B400E4C65696CE465732080656C696B2026204D816C6C6572140D0A35204672616E876F697320416E64728220' +
    '3F626572670D0A53C66F205061756C6F0D0AC4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4' +
    'C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C40D0A20203230204D61702020202020202020202020202020' +
    '202020202020202020202020202020202020202037302C3030300D0AC4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4' +
    'C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C40D0A48616D6D6572202020202020' +
    '20202020202020202020202020202020202020202020202020202037302C3030302E30300D0A5072656D69756D' +
    '202020202020202020202020202020202020202020202020202020202020202031322C3430302E30300D0A5461' +
    '78206F6E20746865207072656D69756D20202020202020202020202020202020202020202020312C3131362E30' +
    '300D0ADAC4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4BF0D0AB320546F207061792038332C3531362E303020B3' +
    '0D0AC0C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4C4D90D0A0C', 'slip for the printer');
  SaveResults('results.txt');
  SameFile('results.txt', 'SALE 81 - Leil' + Char($F5) + 'es ' + Char($C7) + 'elik & M' + Char($FC) + 'ller'#13#10 +
    '   7  Cadeira de jacarand' + Char($E1) + ', s' + Char($E9) + 'culo XIX, com br       1,000'#13#10 +
    '  12  Rel' + Char($F3) + 'gio de mesa franc' + Char($EA) + 's                          370'#13#10 +
    '  20  Map                                           70,000'#13#10 +
    '  21  Coin                                          passed'#13#10 +
    '  22  Vase                                       withdrawn'#13#10 +
    '3 of 5 lots, 71,370'#13#10);
  Writeln('PASS');
end.
