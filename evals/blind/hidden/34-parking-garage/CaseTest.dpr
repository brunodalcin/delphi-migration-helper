program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, ParkGarage;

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

function HexOf(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    Result := Result + IntToHex(Ord(Text[I]), 2);
end;

{ One command for the barriers, from the hexadecimal text of its data }
function Command(Lane, Kind, Number: Integer; const Data: string): string;
var
  I, Check: Integer;
  Body: string;
begin
  Body := IntToHex(Lane, 2) + IntToHex(Kind, 2) + IntToHex(Number, 2) + '00' +
    IntToHex(Length(Data) div 2, 2) + Data;
  Check := 0;
  for I := 1 to Length(Body) div 2 do
    Check := Check xor StrToInt('$' + Copy(Body, I * 2 - 1, 2));
  Result := '7E' + Body + IntToHex(Check, 2);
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

function Refused(const Ticket, Moment, Reason: string): Boolean;
begin
  Result := False;
  try
    CarOut(2, Ticket, Moment);
  except
    on E: Exception do
      Result := Pos(Reason, E.Message) > 0;
  end;
end;

var
  First, Second, Third, Fourth, Zoe, Expected: string;
begin
  Zoe := 'Zo' + Txt([$EB]);
  WriteLines('tariff.txt', ['GRACE;10', 'STEP;60;200', 'STEP;120;350', 'STEP;0;120', 'DAY;1500',
    'NIGHT;18;9;600', 'WEEKEND;20', 'LOST;2500']);
  WriteLines('permits.txt', ['ab-123 c;' + Zoe + ' Brandt;200601;200612', 'XY 9;Old Holder;200401;200512']);
  WriteLines('coupons.txt', ['BKR=30m', 'CIN=50%']);
  WriteLines('journal.txt', ['200604302350;IN;77;OLD1;0;', '200605010100;PAY;77;OLD1;600;']);
  OpenGarage(7, 5, 'tariff.txt', 'permits.txt', 'coupons.txt', 'journal.txt', 'gate.bin');

  First := CarIn(1, 'KL 55-20', '200605030930');
  Second := CarIn(1, 'AB 123C', '200605030912');
  Third := CarIn(2, 'M 1000', '200605030915');
  Fourth := CarIn(2, 'xy9', '200605030920');
  Check(First = '15948598803', 'first ticket');
  Check(Second = '15948629529', 'second ticket');
  Check(Third = '15948619285', 'third ticket');
  Check(FreePlaces = 1, 'free places');
  CheckSame(CarsInside, '2 200605030912 AB123C'#13#10'3 200605030915 M1000'#13#10 +
    '4 200605030920 XY9'#13#10'1 200605030930 KL5520'#13#10, 'cars inside');

  Check(PriceOfTicket(Third, '', '200605030925') = 0, 'ten minutes are free');
  Check(PriceOfTicket(Third, '', '200605031216') = 590, 'price of three hours');
  CheckSame(DisplayRow(0), 'Time            3:01', 'first row');
  CheckSame(DisplayRow(1), 'To pay          5.90', 'second row');
  Check(PriceOfTicket(Third, 'BKR-1', '200605031216') = 470, 'coupon of half an hour');
  Check(PriceOfTicket(Third, 'CIN-1', '200605031216') = 295, 'coupon of the cinema');
  Check(PriceOfTicket(Third, '', '200605061015') = 4700, 'price of three days');
  Check(PriceOfTicket(Second, '', '200605031500') = 0, 'permit');

  Check(Refused(Third, '200605031216', 'not paid'), 'not paid');
  PayTicket(Third, 'CIN-1', '200605031216');
  CheckSame(DisplayRow(0), 'Thank you           ', 'thanks');
  CheckSame(DisplayRow(1), 'Leave before    1231', 'time to leave');
  CarOut(2, Third, '200605031230');
  Check(Refused(Third, '200605031231', 'has left'), 'ticket used twice');
  Check(Refused('12345678901', '200605031231', 'not read well'), 'wrong check digit');
  CarOut(2, Second, '200605031800');
  CheckSame(CarsInside, '4 200605030920 XY9'#13#10'1 200605030930 KL5520'#13#10,
    'cars that stay');
  Check(LostTicket(2, 'KL-5520', '200605031805', 'Papi' + Txt([$E9]) + ' lost') = 2500,
    'lost ticket');
  Check(CarsInside = '4 200605030920 XY9'#13#10, 'last car');

  Expected := HexOf('200604302350;IN;77;OLD1;0;'#13#10'200605010100;PAY;77;OLD1;600;'#13#10 +
    '200605030930;IN;1;KL5520;0;'#13#10'200605030912;PER;2;AB123C;0;Zo') + 'EB' +
    HexOf(' Brandt'#13#10'200605030915;IN;3;M1000;0;'#13#10'200605030920;IN;4;XY9;0;'#13#10 +
    '200605031216;PAY;3;M1000;295;CIN-1'#13#10'200605031230;OUT;3;M1000;0;'#13#10 +
    '200605031800;OUT;2;AB123C;0;'#13#10'200605031805;LOST;1;KL5520;2500;Papi') + 'E9' +
    HexOf(' lost'#13#10);
  Check(ReadHex('journal.txt') = Expected, 'journal');
  CheckSame(DayText('20060503'), 'Garage, day 03.05.2006'#13#10'Cars in           4'#13#10 +
    'Cars out          2'#13#10'Lost tickets      1'#13#10'Income           27.95'#13#10 +
    'Busiest hour 09:00 with 3 cars'#13#10, 'day');

  Expected := Command(1, 1, 1, '') + Command(1, 4, 2, '04000000') +
    Command(1, 3, 3, '48656C6C6F205A6FEB204272616E6474') + Command(1, 1, 4, '') +
    Command(1, 4, 5, '03000000') + Command(2, 1, 6, '') + Command(2, 4, 7, '02000000') +
    Command(2, 1, 8, '') + Command(2, 4, 9, '01000000') +
    Command(2, 3, 10, HexOf('Please pay first')) + Command(2, 1, 11, '') + Command(2, 1, 12, '') +
    Command(2, 1, 13, '');
  Check(ReadHex('gate.bin') = Expected, 'commands for the barriers');
  Writeln('PASS');
end.
