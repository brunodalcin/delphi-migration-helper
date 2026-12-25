program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, Weighbridge;
const
  NewFile = 'F501000007414243314432330E41E7FA636172206372697374616C00000000000000C2F80C400000' +
    '00000000E4AB0B4000000000000000EB054001F6010000074B4C4D3435363704536F6A6100000000' +
    '00000000000000000000000000E8940E40000000000000609A0C40000000000000C082064001F701' +
    '00000758595A303030310C4D696C686F2096206772E36F00000000000000000011A40D4000000000' +
    '00000000000000000000000000C1044000';
  OldFile = '4D00000007515253385439300843616CE7E172696F0000000000000000000000000038B30C400000' +
    '0000000080BB0B4000000000000000B40640014E000000074142433144323304536F6A6100000000' +
    '00000000000000000000000080E8800E400000000000000000000000000000000080C7054000';
  Tares = '074142433144323318150000075152533854393084170000';

procedure CheckMoney(Value, Expected: Currency; const Msg: string);
begin
  Check(Value = Expected, Msg + ' is ' + IntToStr(Round(Value * 100)) + ' cents');
end;

var
  Refused: Boolean;
begin
  WeighIn(501, 'abc-1d23', 'A' + Txt([$E7, $FA]) + 'car cristal', 15920.5, 117.5);
  WeighIn(502, 'KLM 4567', 'Soja', 38120, 130.75);
  WeighIn(503, 'XYZ0001', 'Milho ' + Txt([$2013]) + ' gr' + Txt([$E3]) + 'o', 21000.5, 48.25);
  WeighOut(501, 5500.5);
  WeighOut(502, 9880);
  Check(TicketNet(501) = 10420, 'net weight');
  CheckMoney(TicketValue(501), 1224.35, 'value of 501');
  CheckMoney(TicketValue(502), 3692.38, 'value of 502');
  CheckMoney(DayValue, 4916.73, 'value of the day');
  CheckMoney(TicketFreight(501, 10), 80, 'least freight');
  Refused := False;
  try
    TicketValue(503);
  except
    on Exception do
      Refused := True;
  end;
  Check(Refused, 'value of an open ticket');
  SaveDay('new.dat');
  Check(ReadHex('new.dat') = NewFile, 'bytes of the day');
  ClearDay;
  LoadDay('new.dat');
  Check(TicketCount = 3, 'tickets after loading');
  CheckMoney(DayValue, 4916.73, 'value after loading');
  WriteHex('old.dat', OldFile);
  LoadDay('old.dat');
  Check(TicketCount = 2, 'tickets of the old version');
  Check(TicketProduct(77) = 'Cal' + Txt([$E7, $E1]) + 'rio', 'product of the old version');
  Check(TicketNet(77) = 5470, 'net weight of the old version');
  CheckMoney(TicketValue(77), 984.6, 'value of 77');
  Check(not LoadTares('none.dat'), 'missing tare file at the start');
  WriteHex('tares.dat', Tares);
  Check(LoadTares('tares.dat'), 'tare file');
  Check(KnownTares = 2, 'number of tares');
  Check(not LoadTares('none.dat'), 'missing tare file');
  Check(KnownTares = 2, 'tares stay when the file is missing');
  CloseWithKnownTare(78);
  Check(TicketNet(78) = 27600.5, 'net weight with the known tare');
  ClearDay;
  WeighIn(1, 'AAA0001', 'Soja', 33250, 10);
  WeighOut(1, 6000);
  CheckMoney(TicketFreight(1, 624), 3570.84, 'freight of 624 km');
  WeighIn(2, 'AAA0002', 'Soja', 30285, 10);
  WeighOut(2, 6500);
  CheckMoney(TicketFreight(2, 800), 3995.88, 'freight of 800 km');
  Writeln('PASS');
end.
