program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, HtDesk;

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

function Call(const Head, Number: string; Last: Char): string;
begin
  Result := Head + Number + StringOfChar(' ', 39 - Length(Head) - Length(Number)) + Last;
end;

function Changed(const Card: string; Place: Integer): string;
begin
  Result := Card;
  if Result[Place] = '0' then
    Result[Place] := '1'
  else
    Result[Place] := '0';
end;

var
  Joao, Locator, Card: string;
  Failed: Boolean;
begin
  Joao := 'Jo' + Char($E3) + 'o da Concei' + Char($E7) + Char($E3) + 'o';
  WriteLines('rooms.txt', ['; number, category, beds, extension', '101,Single,1,11', '102,Double,3,12',
    '201,Suite,4', '202,Double,2,22']);
  OpenHotel('Pousada do ' + Char($C9) + 'den', '11.03.2004', 'night.jnl', 4711);
  LoadRooms('rooms.txt');
  SetRoomRate('Single', 80);
  SetRoomRate('Double', 125.50);
  SetRoomRate('Suite', 310);
  SetWeekendPercent(20);
  AddSeason('01.03.2004', '31.03.2004', 10);
  AddSeason('13.03.2004', '13.03.2004', -5);
  Locator := CheckIn(102, Joao, 'Metal' + Char($FA) + 'rgica Uni' + Char($E3) + 'o', 3, 3);
  Check(Locator = 'LZG8BN', 'locator');
  Check(ValidLocator(Locator), 'valid locator');
  Check(not ValidLocator(Changed(Locator, 6)), 'locator with another check letter');
  Check(not ValidLocator('AABCDE'), 'locator with a letter twice');
  SaveText('loc1.txt', Locator);
  Locator := CheckIn(201, 'Ana Prado', '', 1, 1);
  SaveText('loc2.txt', Locator);
  Check(Locator = 'SG97VR', 'second locator');

  Card := KeyCard(102);
  SaveText('card.txt', Card);
  Check(Card = 'A627B66F441A7DF0AE1A8C09', 'key card');
  Check(KeyOpens(Card, 102, '11.03.2004'), 'card on the first day');
  Check(KeyOpens(Card, 102, '14.03.2004'), 'card on the last day');
  Check(not KeyOpens(Card, 102, '15.03.2004'), 'card after the stay');
  Check(not KeyOpens(Card, 101, '12.03.2004'), 'card of another room');
  Check(not KeyOpens(Changed(Card, 9), 102, '12.03.2004'), 'damaged card');

  AddCharge(102, 'bar', 'Caf' + Char($E9) + ' e ' + Char($E1) + 'gua', 7.90);
  CloseDay;
  SaveText('calls.dat', Call('001220040312091500061', '32221100', ' ') +
    Call('001220040312203000200', '01133334444', ' ') + Call('001220040312204000000', '0113333', 'X') +
    Call('020120040311120000010', '00351212345', ' ') + Call('009920040311120000010', '555', ' ') +
    Call('001120040311120000010', '555', ' ') + '0012200403');
  Check(ImportCalls('calls.dat') = 3, 'calls');
  CloseDay;
  CloseDay;
  Check(BalanceOf(201) = 346.4, 'balance of the suite');
  Pay(102, 'Credit card', 400);
  SaveBill(102, 'bill.txt');
  SameFile('bill.txt', 'Pousada do ' + Char($C9) + 'den                                     Room 102'#13#10 +
    'Jo' + Char($E3) + 'o da Concei' + Char($E7) + Char($E3) + 'o                                     LZG8BN'#13#10 +
    'Metal' + Char($FA) + 'rgica Uni' + Char($E3) + 'o'#13#10 +
    'From 11.03.2004 to 14.03.2004, 3 guest(s)'#13#10 +
    '============================================================'#13#10 +
    '11.03 Caf' + Char($E9) + ' e ' + Char($E1) + 'gua                           7.90        7.90'#13#10 +
    '11.03 Room Double                         172.56      180.46'#13#10 +
    '11.03 City tax                              4.50      184.96'#13#10 +
    '12.03 Call to 32221100, 61 s                0.24      185.20'#13#10 +
    '12.03 Call to 01133334444, 200 s            1.72      186.92'#13#10 +
    '12.03 Room Double                         203.94      390.86'#13#10 +
    '12.03 City tax                              4.50      395.36'#13#10 +
    '13.03 Room Double                         180.41      575.77'#13#10 +
    '13.03 City tax                              4.50      580.27'#13#10 +
    '14.03 Credit card                        -400.00      180.27'#13#10 +
    '------------------------------------------------------------'#13#10 +
    '                                Room      556.91'#13#10 +
    '                           Telephone        1.96'#13#10 +
    '                                 Bar        7.90'#13#10 +
    '                            City tax       13.50'#13#10 +
    '                             Payment     -400.00'#13#10 +
    '                              To pay      180.27'#13#10);
  SaveText('bill2.txt', BillText(102));
  Check(FileText('bill2.txt') = FileText('bill.txt'), 'text of the bill');
  SaveHouseList('house.txt');
  SameFile('house.txt', 'Pousada do ' + Char($C9) + 'den, 14.03.2004'#13#10 +
    '  102 Jo' + Char($E3) + 'o da Concei' + Char($E7) + Char($E3) + 'o         3 leaves      180.27'#13#10 +
    '  201 Ana Prado                 1 leaves      346.40'#13#10 +
    'Total 526.67'#13#10);
  Check(JournalTotal('11.03.2004') = 531.36, 'total of the first day');
  Check(ExportJournal('12.03.2004') = 10, 'charges exported');
  Check(ExportJournal('12.03.2004') = 0, 'exported only once');
  WriteHex('copy.jnl', ReadHex('night.jnl'));
  Check(ReadHex('night.jnl') = 'A99400006600020116030000000000000B436166E9206520E16775610000000000000000000000000000000000' +
    '00000000000000000000000000000000000000A99400006600000168430000000000000B526F6F6D20446F7562' +
    '6C65000000000000000000000000000000000000000000000000000000000000000000000000A9940000660004' +
    '01C201000000000000084369747920746178000000000000000000000000000000000000000000000000000000' +
    '000000000000000000000000A9940000C900000134850000000000000A526F6F6D205375697465000000000000' +
    '00000000000000000000000000000000000000000000000000000000000000A9940000C9000401960000000000' +
    '000008436974792074617800000000000000000000000000000000000000000000000000000000000000000000' +
    '0000000000AA9400006600010118000000000000001643616C6C20746F2033323232313130302C203631207300' +
    '000000000000000000000000000000000000000000000000AA94000066000101AC000000000000001A43616C6C' +
    '20746F2030313133333333343434342C203230302073000000000000000000000000000000000000000000A994' +
    '0000C900010186010000000000001943616C6C20746F2030303335313231323334352C20313020730000000000' +
    '0000000000000000000000000000000000AA94000066000001AA4F0000000000000B526F6F6D20446F75626C65' +
    '000000000000000000000000000000000000000000000000000000000000000000000000AA94000066000401C2' +
    '010000000000000843697479207461780000000000000000000000000000000000000000000000000000000000' +
    '00000000000000000000AB9400006600000079460000000000000B526F6F6D20446F75626C6500000000000000' +
    '0000000000000000000000000000000000000000000000000000000000AB94000066000400C201000000000000' +
    '084369747920746178000000000000000000000000000000000000000000000000000000000000000000000000' +
    '000000AC94000066000500C063FFFFFFFFFFFF0B43726564697420636172640000000000000000000000000000' +
    '00000000000000000000000000000000000000000000', 'journal');
  Failed := False;
  try
    CheckOut(102);
  except
    on Exception do
      Failed := True;
  end;
  Check(Failed, 'nobody leaves without paying');
  Pay(201, 'Cash', BalanceOf(201));
  CheckOut(201);

  OpenHotel('Again', '15.03.2004', 'night.jnl', 1);
  Check(JournalTotal('14.03.2004') = -746.4, 'journal of the days before');
  Check(ExportJournal('31.03.2004') = 4, 'export after a new start');
  Writeln('PASS');
end.
