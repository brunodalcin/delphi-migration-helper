program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, BoxOffice;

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

procedure CheckSame(const Got, Expected, What: string);
var
  I: Integer;
begin
  for I := 1 to Length(Got) do
    if I <= Length(Expected) then
      Check(Got[I] = Expected[I], What + ': position ' + IntToStr(I));
  Check(Length(Got) = Length(Expected), What + ': length');
end;

function Fill(const Text: string; Width: Integer): string;
begin
  Result := Text + StringOfChar(' ', Width - Length(Text));
end;

const
  Eol = #13#10;
var
  Title, Buyer, Expected, OldOrders: string;
  Failed: Boolean;
begin
  Title := 'Die Fledermaus ' + Txt([$2013]) + ' "Gala"';
  Buyer := 'Andr' + Txt([$E9]) + ' Fran' + Txt([$E7]) + 'ois';
  WriteLines('halls.txt', ['GH;Great Hall;12;AABB', 'ST;Studio;5;AA']);
  WriteLines('shows.txt', ['41;' + Title + ';Op' + Txt([$E9]) + 'ra "Nord";2006-10-14;19:30;gh;A=4800;B=2950',
    '42;Hamlet;City Players;2006-10-15;20:00;st;A=1500']);
  OpenBoxOffice('halls.txt', 'shows.txt');
  Check(FreeSeats(41) = 48, 'free seats at first');
  Check(SellBest(41, Buyer, 'andre@example.com', 'a', 3, 'NNS') = 1, 'first order');
  Check(OrderSeats(1) = 'A5, A6, A7', 'best seats');
  Check(OrderCents(1) = 13200, 'price of the first order');
  Check(SellSeats(41, 'Ms. Wood', 'w@example.com', 'D12 d11', 'C') = 2, 'second order');
  Check(OrderCents(2) = 2950, 'price for children');
  Check(SellBest(41, 'School', '', 'B', 10, 'S') = 3, 'group');
  Check(OrderSeats(3) = 'C2, C3, C4, C5, C6, C7, C8, C9, C10, C11', 'seats of the group');
  Check(OrderCents(3) = 19910, 'price for a group');
  Check(SellBest(42, 'Bob', '', 'A', 2, 'F') = 4, 'other show');
  Check(SellSeats(41, 'Eve', '', 'A1', '') = 5, 'fifth order');
  CancelOrder(5);
  Failed := False;
  try
    SellSeats(41, 'Late', '', 'A8,A7', '');
  except
    on E: Exception do
      Failed := Pos('A7', E.Message) > 0;
  end;
  Check(Failed, 'seat that is taken');
  CheckSame(SeatPlan(41), '....###.....'#13#10'............'#13#10'.##########.'#13#10 +
    '..........##'#13#10, 'plan');

  SaveSeats(41, 'seats.map');
  Check(ReadHex('seats.map') = '534D415004000C00' + '700000FE07C0', 'map of the seats');
  WriteHex('other.map', '534D415004000C00' + 'FF0F00000080');
  LoadSeats(41, 'other.map');
  CheckSame(SeatPlan(41), '############'#13#10'............'#13#10'............'#13#10 +
    '...........#'#13#10, 'plan of another window');
  LoadSeats(41, 'seats.map');
  Check(FreeSeats(41) = 33, 'free seats at last');

  CheckSame(TicketText(1), Fill(Title, 42) + Eol + Fill('Sat 14 Oct 2006, 19:30', 42) + Eol +
    Fill('Great Hall', 35) + 'Seat A5' + Eol + Fill('Normal    041001A', 37) + '48.00' + Eol +
    StringOfChar('-', 42) + Eol +
    Fill(Title, 42) + Eol + Fill('Sat 14 Oct 2006, 19:30', 42) + Eol +
    Fill('Great Hall', 35) + 'Seat A6' + Eol + Fill('Normal    041001A', 37) + '48.00' + Eol +
    StringOfChar('-', 42) + Eol +
    Fill(Title, 42) + Eol + Fill('Sat 14 Oct 2006, 19:30', 42) + Eol +
    Fill('Great Hall', 35) + 'Seat A7' + Eol + Fill('Student   041001A', 37) + '36.00' + Eol +
    StringOfChar('-', 42) + Eol, 'tickets');

  Expected := 'To: andre@example.com' + Eol + 'Subject: Order 1' + Eol + 'MIME-Version: 1.0' + Eol +
    'Content-Type: text/plain; charset=windows-1252' + Eol +
    'Content-Transfer-Encoding: quoted-printable' + Eol + Eol +
    'Dear Andr=E9 Fran=E7ois,' + Eol + Eol +
    'thank you for your order. We look forward to seeing you at "Die Flederma=' + Eol +
    'us =96 "Gala"" on Sat 14 Oct 2006 at 19:30, Great Hall.' + Eol +
    'Seats: A5, A6, A7' + Eol + 'Paid: EUR 132.00' + Eol + 'Your code at the door: 041001A' + Eol;
  CheckSame(MailText(1), Expected, 'mail');

  Expected := '"Op' + Txt([$E9]) + 'ra ""Nord""","Die Fledermaus ' + Txt([$2013]) +
    ' ""Gala""","Sat 14 Oct 2006"' + Eol + '"Normal",2,96.00' + Eol + '"Student",11,235.10' + Eol +
    '"Child",2,29.50' + Eol + '"Guest",0,0.00' + Eol + '"Total",15,360.60' + Eol +
    '"Fee of the house",12,43.27' + Eol + '"To the promoter",no,317.33' + Eol;
  CheckSame(SettlementText(41), Expected, 'settlement');

  OldOrders := HexOf('BOX1') + '09000000' + '29000000' + '0800' + HexOf('Zo') + 'EB' + HexOf(' K') +
    'FC' + HexOf('hn') + '0500' + HexOf('z@k.x') + '01' + '0100' + '020C00' + 'C0120000' +
    '0A000000' + '2A000000' + '0300' + HexOf('Lea') + '0000' + '00' + '0100' + '010501' + '65040000';
  WriteHex('old.box', OldOrders);
  Check(LoadOrders('old.box') = 2, 'orders of the old version');
  Check(OrderBuyer(9) = 'Zo' + Txt([$EB]) + ' K' + Txt([$FC]) + 'hn', 'buyer of an old order');
  Check((OrderCents(10) = 1125) and (OrderSeats(9) = 'B12'), 'values of old orders');
  Check(SellBest(42, Buyer, 'a@b.c', 'A', 1, 'S') = 11, 'number after the old orders');
  SaveOrders('new.box');
  Expected := OldOrders + '0B000000' + '2A000000' + '0E00' + HexOf('Andr') + 'E9' + HexOf(' Fran') +
    'E7' + HexOf('ois') + '0500' + HexOf('a@b.c') + '00' + '0100' + '010401' + '65040000';
  Check(ReadHex('new.box') = Expected, 'file of orders');
  Writeln('PASS');
end.
