program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, HotelDesk;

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

procedure WriteBytes(const FileName, Text: string);
var
  I: Integer;
  Hex: string;
begin
  Hex := '';
  for I := 1 to Length(Text) do
    Hex := Hex + IntToHex(Ord(Text[I]), 2);
  WriteHex(FileName, Hex);
end;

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

function Fill(const Text: string; Width: Integer): string;
begin
  Result := Text + StringOfChar(' ', Width - Length(Text));
end;

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    if I <= Length(Expected) then
      Check(Got[I] = Expected[I], What + ': position ' + IntToStr(I));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

function Row(const Left, Right: string): string;
begin
  Result := Left + StringOfChar(' ', 60 - Length(Left) - Length(Right)) + Right + #13#10;
end;

function Refused(StayId: Integer): Boolean;
begin
  Result := False;
  try
    CheckOutStay(StayId);
  except
    on E: Exception do
      Result := Pos('EUR 1,117.44', E.Message) > 0;
  end;
end;

var
  Name, Expected: string;
begin
  Name := 'Bj' + Txt([$F6]) + 'rn ' + Txt([$C5]) + 'kesson';
  WriteLines('rooms.txt', ['# number;category;beds;extension', '201;double;2;2201', '101;SINGLE;1',
    '102;DOUBLE;3;2102', '', '202;SUITE;4;2202']);
  WriteLines('rates.txt', ['SINGLE;01/01/2005;31/12/2005;62.50',
    'DOUBLE;01/01/2005;31/12/2005;98.00;115.50', 'SUITE;01/01/2005;31/12/2005;1240;1310.90',
    'DOUBLE;05/10/2005;06/10/2005;149.90']);
  OpenHotel('Hotel Seeblick', 'HB-20417', 'rooms.txt', 'rates.txt');
  Check(QuoteStay('double', '03/10/2005', '10/10/2005') = 783.56, 'price of a week');
  Check(QuoteStay('Suite', '07/10/2005', '08/10/2005') = 1310.90, 'price of one night');

  Check(BookStay(102, Name, 'swe', 'sw 88 1207', '29/02/1964', '03/10/2005', '10/10/2005', 2) = 1,
    'first stay');
  Check(BookStay(202, 'Miller, Ann', 'GBR', '7001 22', '15/11/1970', '03/10/2005', '04/10/2005',
    2) = 2, 'second stay');
  Check(BookStay(101, 'Jonas Keller', 'DEU', 'C01X', '01/12/1980', '03/10/2005', '05/10/2005',
    1) = 3, 'third stay');
  Check(BookStay(201, 'Rosa Diaz', 'ESP', 'AA1', '01/12/1980', '12/10/2005', '13/10/2005', 1) = 4,
    'fourth stay');
  CancelStay(4);
  CheckInStay(1);
  CheckInStay(2);
  CheckInStay(3);
  Check(FreeRoomCount = 1, 'free rooms');
  Expected := '|' + Fill('201C ', 18) + '|' + Fill('202C Miller, Ann', 18) + '|'#13#10 +
    '|' + Fill('101C Keller, J.', 18) + '|' + Fill('102C ' + Txt([$C5]) + 'kesson, B.', 18) +
    '|'#13#10;
  CheckSame(BoardText, Expected, 'board');

  Check(DoorCard(1, 2) = '024B303130323035313030333134303531303130313132' + '57' + '03',
    'door card of stay 1');
  Check(DoorCard(3, 1) = '024B303130313035313030333134303531303035313131' + '59' + '03',
    'door card of stay 3');

  SaveRegistration('police.txt', '03/10/2005');
  Expected := Fill('HHB-20417  20051003', 96) + #13#10 +
    Fill('G00001' + Fill('Bj' + Char($F6) + 'rn ' + Char($C5) + 'kesson', 40) + 'SWE' +
      Fill('SW881207', 15) + '196402292005100320051010010202', 96) + #13#10 +
    Fill('G00002' + Fill('Miller, Ann', 40) + 'GBR' + Fill('700122', 15) +
      '197011152005100320051004020202', 96) + #13#10 + Fill('T00002', 96) + #13#10;
  CheckSame(FileText('police.txt'), Expected, 'registration');

  WriteBytes('calls.dat',
    '21020310051915000230' + Fill('0046855512', 20) + '0001401O' +
    '21020310051920000010' + Fill('2202', 20) + '0000001O' +
    '22020310052205010101' + Fill('0207946000', 20) + '0100002O' +
    '01010410050705000500' + Fill('0711200', 20) + '0000901I' +
    '22010410050705000500' + Fill('0711200', 20) + '0000901O');
  Check(PostCalls('calls.dat') = 2, 'calls on bills');
  Check(RunNight('03/10/2005') = 1395.60, 'income of the night');
  Check(RunNight('03/10/2005') = 0, 'night only once');
  AddMinibar(2, '03/10/2005', 14.2);
  AddService(2, '04/10/2005', 'Laundry', 1000);
  PayStay(2, '04/10/2005', 1283.6375);
  Check(StayBalance(2) = 1117.44, 'balance');
  Check(StayTax(2) = 2.70, 'tax for one night');
  Check(StayTax(1) = 18.90, 'tax for a week');
  Check(Refused(2), 'nobody leaves without paying');
  Expected := 'Hotel Seeblick'#13#10'Miller, Ann, room 202, 03/10/2005 to 04/10/2005'#13#10 +
    StringOfChar('-', 60) + #13#10 +
    Row('03/10/2005  Call 22:05 0207946000', '146.88') +
    Row('03/10/2005  Night in room 202', '1,240.00') + Row('03/10/2005  Minibar', '14.20') +
    Row('04/10/2005  Laundry', '1,000.00') + Row('04/10/2005  Payment', '-1,283.64') +
    StringOfChar('-', 60) + #13#10 + Row('VAT included', '266.50') +
    Row('Balance', 'EUR 1,117.44');
  CheckSame(BillText(2), Expected, 'bill');
  PayStay(2, '04/10/2005', 1117.44);
  CheckOutStay(2);
  Check(Pos('202D ', BoardText) > 0, 'room to clean');
  Expected := 'Income from 03/10/2005 to 03/10/2005'#13#10 + Fill('Room', 21) + ' 1,400.50'#13#10 +
    Fill('Telephone', 24) + '148.94'#13#10 + Fill('Minibar', 25) + '14.20'#13#10 +
    Fill('Services', 26) + '0.00'#13#10 + Fill('Discount', 25) + '-4.90'#13#10 +
    Fill('Total', 18) + 'EUR 1,558.74'#13#10;
  CheckSame(IncomeText('03/10/2005', '03/10/2005'), Expected, 'income');
  Writeln('PASS');
end.
