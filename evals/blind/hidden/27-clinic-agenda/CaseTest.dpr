program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, AgendaDesk;
const
  Eol = #13#10;
var
  Ana, Dash, Model, S: string;
  Monday: TDateTime;
  First, Second, Third: Integer;

function At(Day: TDateTime; Hour, Minute: Integer): TDateTime;
begin
  Result := Trunc(Day) + (Hour * 60 + Minute) / 1440;
end;

function Taken(Start: TDateTime; Minutes: Integer): Boolean;
begin
  Result := False;
  try
    BookPatient('Dr Lima', 'Teste', '', '', Start, Minutes);
  except
    on Exception do
      Result := True;
  end;
end;

{ The codes of a plain text }
function H(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
    Result := Result + IntToHex(Ord(Text[I]), 2);
end;

{ The same letter with accent, 34 times }
function Letters34: string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to 34 do
    Result := Result + Txt([$E9]);
end;

begin
  OpenAgenda;
  Ana := 'Ana Concei' + Txt([$E7, $E3]) + 'o';
  Dash := Txt([$2013]);
  Monday := EncodeDate(2004, 3, 15);
  AddWorkHours('Dr Lima', 2, '08:00', '09:30');
  AddWorkHours('Dr Lima', 2, '14:00', '14:30');
  AddWorkHours('Dr Lima', 3, '08:00', '12:00');
  AddWorkHours('Dra Reis', 2, '10:00', '11:00');
  AddHoliday(Monday + 1);

  Check(DayPage('Dr Lima', Monday) = 'Dr Lima, Monday 2004-03-15' + Eol + 'No appointments' + Eol,
    'page of a day without appointments');
  Check(DayPage('Dr Lima', Monday + 1) = 'Dr Lima, Tuesday 2004-03-16' + Eol + 'Closed' + Eol,
    'page of a holiday');
  First := BookPatient('Dr Lima', Ana, '(11) 98888-1234', 'revis' + Txt([$E3]) + 'o ' + Dash +
    ' exame', At(Monday, 8, 30), 30);
  Second := BookPatient('Dr Lima', 'Rui Costa', '011 3333-4444', 'retorno', At(Monday, 8, 0), 15);
  Third := BookPatient('Dra Reis', 'Eva Melo', '3333', '', At(Monday, 10, 0), 45);
  ConfirmBooking(Third);
  Check(Taken(At(Monday, 8, 45), 15) and Taken(At(Monday, 9, 15), 30) and
    Taken(At(Monday + 1, 8, 0), 15), 'time in use, closed or holiday refused');
  Check(BookingCount = 3, 'number of appointments');
  S := 'Dr Lima, Monday 2004-03-15' + Eol + '08:00 Rui Costa, 011 3333-4444 (booked)' + Eol +
    '08:15 -' + Eol + '08:30 ' + Ana + ', (11) 98888-1234 (booked)' + Eol + '08:45 "' + Eol +
    '09:00 -' + Eol + '09:15 -' + Eol + '14:00 -' + Eol + '14:15 -' + Eol + '75 minutes free' + Eol;
  Check(DayPage('Dr Lima', Monday) = S, 'page of a day');
  Check(DayPage('Dra Reis', Monday) = 'Dra Reis, Monday 2004-03-15' + Eol +
    '10:00 Eva Melo, 3333 (confirmed)' + Eol + '10:15 "' + Eol + '10:30 "' + Eol + '10:45 -' + Eol +
    '15 minutes free' + Eol, 'page of another doctor');
  Check(Abs(NextFreeTime('Dr Lima', At(Monday, 8, 0), 45) - At(Monday + 7, 8, 0)) < 0.0001,
    'next free time');

  Model := '%PATIENT%: %DOCTOR%, %DAY%, %HOUR% %REASON%';
  Check(Letters(Model, Monday) = 'Rui Costa: Dr Lima, Monday 2004-03-15, 08:00 retorno'#12 + Ana +
    ': Dr Lima, Monday 2004-03-15, 08:30 revis' + Txt([$E3]) + 'o ' + Dash + ' exame'#12 +
    'Eva Melo: Dra Reis, Monday 2004-03-15, 10:00 '#12, 'letters');
  Check(PhoneMessages('%HOUR% %REASON%', Monday) =
    '+5511988881234;UCS2;00300038003A003300300020007200650076006900730' +
    '0E3006F0020201300200065007800610' + '06D0065' + Eol + '+551133334444;GSM;08:00 retorno' + Eol,
    'messages for the phones');

  MoveBooking(First, At(Monday, 14, 0));
  CancelBooking(Second);
  Check(DayPage('Dr Lima', Monday) = 'Dr Lima, Monday 2004-03-15' + Eol + '08:00 -' + Eol +
    '08:15 -' + Eol + '08:30 -' + Eol + '08:45 -' + Eol + '09:00 -' + Eol + '09:15 -' + Eol +
    '14:00 ' + Ana + ', (11) 98888-1234 (booked)' + Eol + '14:15 "' + Eol + '90 minutes free' + Eol,
    'page after a change and a cancellation');
  BookPatient('Dr Lima', 'Bia', '', '', At(Monday, 8, 30), 15);
  Check(Pos('08:30 Bia,  (booked)' + Eol + '08:45 -', DayPage('Dr Lima', Monday)) > 0,
    'time used again');

  Check(SaveCalendarFile('lima.ics', 'dra reis', At(Monday, 7, 5)) = 1, 'events of one doctor');
  Check(ReadHex('lima.ics') = H('BEGIN:VCALENDAR'#13#10'VERSION:2.0'#13#10 +
    'PRODID:-//Clinic Agenda//EN'#13#10'BEGIN:VEVENT'#13#10'UID:000003@clinic.agenda'#13#10 +
    'DTSTAMP:20040315T070500'#13#10'DTSTART:20040315T100000'#13#10'DTEND:20040315T104500'#13#10 +
    'SUMMARY:Eva Melo - '#13#10'CONTACT:3333'#13#10'LOCATION:Dra Reis'#13#10'STATUS:CONFIRMED'#13#10 +
    'END:VEVENT'#13#10'END:VCALENDAR'#13#10), 'bytes of the calendar');

  OpenAgenda;
  AddWorkHours('Dr Lima', 2, '08:00', '12:00');
  { 'SUMMARY:A' has 9 bytes and each letter two: 33 fit in the first line }
  BookPatient('Dr Lima', 'A' + Letters34, '1', 'x, ' + Txt([$20AC]), At(Monday, 8, 0), 30);
  SaveCalendarFile('all.ics', '', At(Monday, 7, 0));
  S := 'C3A9C3A9C3A9C3A9C3A9C3A9C3A9C3A9C3A9C3A9C3A9';
  Check(Pos(H('SUMMARY:A') + S + S + S + '0D0A20C3A9' + H(' - x\, ') + 'E282AC0D0A',
    ReadHex('all.ics')) > 0, 'long line of the calendar');

  OpenAgenda;
  AddWorkHours('Dr Lima', 2, '08:00', '12:00');
  AddWorkHours('Dra Reis', 2, '08:00', '12:00');
  Check(LoadCalendarFile('all.ics', '') = '', 'own calendar read');
  Check(BookingText(1) = 'Dr Lima|A' + Letters34 + '|1|x, ' + Txt([$20AC]) + '|2004-03-15 08:00|30|booked',
    'appointment of the own calendar');
  S := H('BEGIN:VCALENDAR'#13#10'VERSION:2.0'#13#10'BEGIN:VEVENT'#13#10'UID:x-1'#13#10 +
    'DTSTART;TZID=America/Sao_Paulo:20040315T103000'#13#10'DURATION:PT1H'#13#10'SUMMARY:Jo') +
    'C30D0A20A3' + H('o - pre') + 'C3A7' + H('o'#13#10'LOCATION:Dra Reis'#13#10'END:VEVENT'#13#10 +
    'BEGIN:VEVENT'#13#10'UID:x-2'#13#10'DTSTART:20040315T110000'#13#10'DURATION:PT15M'#13#10 +
    'SUMMARY:Lia'#13#10'LOCATION:Dra Reis'#13#10'END:VEVENT'#13#10'END:VCALENDAR'#13#10);
  WriteHex('phone.ics', 'EFBBBF' + S);
  Check(LoadCalendarFile('phone.ics', 'Dr Lima') = 'Dra Reis is not free on 2004-03-15 at 11:00' +
    Eol, 'message about an event');
  Check(BookingCount = 2, 'events of another program');
  Check(BookingText(2) = 'Dra Reis|Jo' + Txt([$E3]) + 'o||pre' + Txt([$E7]) +
    'o|2004-03-15 10:30|60|booked', 'event of another program');
  WriteHex('phone.ics', H('BEGIN:VCALENDAR'#13#10'BEGIN:VEVENT'#13#10'UID:x-1'#13#10 +
    'DTSTART:20040315T083000'#13#10'DURATION:PT1H'#13#10'SUMMARY:Jo') + 'C3A3' +
    H('o'#13#10'END:VEVENT'#13#10'END:VCALENDAR'#13#10));
  Check(LoadCalendarFile('phone.ics', 'Dr Lima') = '', 'event that changes');
  Check((BookingCount = 2) and (Pos('|2004-03-15 08:30|60|', BookingText(2)) > 0), 'event changed');
  CloseAgenda;
  Writeln('PASS');
end.
