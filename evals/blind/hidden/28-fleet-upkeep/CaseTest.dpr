program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, FleetDesk;
const
  Eol = #13#10;

procedure SaveText(const FileName, Text: string);
var
  F: TextFile;
begin
  AssignFile(F, FileName);
  Rewrite(F);
  Write(F, Text);
  CloseFile(F);
end;

function TextOf(const FileName: string): string;
var
  F: TextFile;
  Line: string;
begin
  Result := '';
  AssignFile(F, FileName);
  Reset(F);
  while not Eof(F) do
  begin
    Readln(F, Line);
    Result := Result + Line + Eol;
  end;
  CloseFile(F);
end;

function LoadRefused(const FileName: string): Boolean;
begin
  Result := False;
  try
    LoadFleet(FileName);
  except
    on Exception do
      Result := True;
  end;
end;

{ Whole number of four bytes in hexadecimal, lowest byte first }
function Hex4(Value: Integer): string;
begin
  Result := IntToHex(Value and $FF, 2) + IntToHex(Value shr 8 and $FF, 2) +
    IntToHex(Value shr 16 and $FF, 2) + IntToHex(Value shr 24 and $FF, 2);
end;

var
  Van, Notes, Text, Before: string;
  Bought: TDateTime;
begin
  Van := 'Caminh' + Txt([$E3]) + 'o ba' + Txt([$FA]);
  Notes := 'D''' + Txt([$E1]) + 'gua ' + Txt([$2013]) + ' custo ' + Txt([$20AC]) + ' 10';
  Bought := EncodeDate(2004, 3, 15);
  NewFleet;
  Check(AddVehicle('ABC1234', Van, 'Diesel', 2003, 30000, Bought, 85000, 120.25, Notes) = 1,
    'first vehicle');
  Check(AddVehicle('XYZ1D23', 'Van', 'Flex', 2004, 100, Bought + 10, 30000, 50, '') = 2,
    'second vehicle');
  Check(AddService('ABC1234', 'Oil', Bought + 100, 40000, 'Auto Jos' + Txt([$E9]), 'Troca', 80,
    210.75) = 3, 'service');
  SaveText('prices.txt', 'F-10;Filtro ' + Txt([$2013]) + ' ' + Txt([$F3]) + 'leo;45,9' + Eol +
    'OL40;Lubrificante; 1 litro;32.50' + Eol + Eol + 'PN;Pneu ' + Txt([$20AC]) + ';410' + Eol);
  Check(LoadPrices('prices.txt') = 3, 'parts of the price list');
  Check(PartText('f-10') = 'Filtro ' + Txt([$2013]) + ' ' + Txt([$F3]) + 'leo 45.90',
    'part of the price list');
  Check(PartText('OL40') = 'Lubrificante; 1 litro 32.50', 'part with a semicolon');
  Check(PartText('PN') = 'Pneu ' + Txt([$20AC]) + ' 410.00', 'last part');
  Check(AddServiceWithParts('ABC1234', 'Repair', Bought + 120, 42000, 'Oficina', 'F-10,PN', 100) = 4,
    'service with parts');
  Check(ServiceText(4) = 'Repair|13.07.2004|42000 km|Oficina|Filtro ' + Txt([$2013]) + ' ' +
    Txt([$F3]) + 'leo + Pneu ' + Txt([$20AC]) + '|555.90', 'text of a service');
  Before := VehicleText('ABC1234');
  Check(Before = 'ABC1234|' + Van + '|2003|42000 km|15.03.2004|85000.00|' + Notes,
    'text of a vehicle');
  Check(CostsOf(Bought, Bought + 365) = 'Costs from 15.03.2004 to 15.03.2005' + Eol +
    Format('ABC1234 %-22s   2       846.65 0.42/km', [Van]) + Eol + 'Total 846.65' + Eol, 'costs');
  Check(DueServices(Bought + 130, 10) = 'ABC1234 Tires       45000 km -' + Eol +
    'ABC1234 Brakes      30000 km - LATE' + Eol +
    'ABC1234 Revision    20000 km 15.03.2005 LATE' + Eol, 'services that fall due');

  SaveFleet('fleet.flt');
  Text := 'FLEET 2' + Eol +
    'object TVehicle 1' + Eol +
    '  Bought = 38061' + Eol +
    '  Fuel = fuDiesel' + Eol +
    '  Model = ''Caminh''#227''o ba''#250' + Eol +
    '  Notes = ''D''''''#225''gua ''#150'' custo ''#128'' 10''' + Eol +
    '  Odometer = 42000' + Eol +
    '  Plate = ''ABC1234''' + Eol +
    '  Price = 85000' + Eol +
    '  Situation = siActive' + Eol +
    '  Tank = 120.25' + Eol +
    '  Year = 2003' + Eol +
    'end' + Eol +
    'object TVehicle 2' + Eol +
    '  Bought = 38071' + Eol +
    '  Fuel = fuFlex' + Eol +
    '  Model = ''Van''' + Eol +
    '  Notes = ''''' + Eol +
    '  Odometer = 100' + Eol +
    '  Plate = ''XYZ1D23''' + Eol +
    '  Price = 30000' + Eol +
    '  Situation = siActive' + Eol +
    '  Tank = 50' + Eol +
    '  Year = 2004' + Eol +
    'end' + Eol +
    'object TService 3' + Eol +
    '  Day = 38161' + Eol +
    '  Kind = skOil' + Eol +
    '  Labour = 80' + Eol +
    '  Odometer = 40000' + Eol +
    '  Parts = 210.75' + Eol +
    '  Shop = ''Auto Jos''#233' + Eol +
    '  Text = ''Troca''' + Eol +
    '  Vehicle = 1' + Eol +
    'end' + Eol +
    'object TService 4' + Eol +
    '  Day = 38181' + Eol +
    '  Kind = skRepair' + Eol +
    '  Labour = 100' + Eol +
    '  Odometer = 42000' + Eol +
    '  Parts = 455.9' + Eol +
    '  Shop = ''Oficina''' + Eol +
    '  Text = ''Filtro ''#150'' ''#243''leo + Pneu ''#128' + Eol +
    '  Vehicle = 1' + Eol +
    'end' + Eol;
  Check(TextOf('fleet.flt') = Text + 'seal 1C01F006' + Eol, 'fleet file');
  Check(ReadHex('fleet.idx') = '010000000000000000000000020000000201000000000000' +
    '03000000C801000000000000040000006E02000000000000', 'index file');
  Check(LookUpVehicle('fleet.flt', 1) = 'ABC1234 ' + Van, 'look up of the first vehicle');
  Check(LookUpVehicle('fleet.flt', 2) = 'XYZ1D23 Van', 'look up of the second vehicle');

  NewFleet;
  LoadFleet('fleet.flt');
  Check(ObjectCount = 4, 'objects of the file');
  Check(VehicleText('ABC1234') = Before, 'vehicle of the file');
  Check(ServiceText(3) = 'Oil|23.06.2004|40000 km|Auto Jos' + Txt([$E9]) + '|Troca|290.75',
    'service of the file');
  SaveFleet('again.flt');
  Check(ReadHex('again.flt') = ReadHex('fleet.flt'), 'file written again');
  Check(CopyVehicle('ABC1234', 'QWE1A11') = 5, 'copy of a vehicle');
  Check(VehicleText('QWE1A11') = 'QWE1A11|' + Van + '|2003|0 km|15.03.2004|85000.00|' + Notes,
    'data of the copy');
  SellVehicle('ABC1234');
  Check(Pos('ABC1234', DueServices(Bought + 900, 10)) = 0, 'vehicle that was sold');

  SaveText('changed.flt', StringReplace(Text, '85000', '15000', []) + 'seal 1C01F006' + Eol);
  Check(LoadRefused('changed.flt'), 'file changed by hand refused');
  SaveText('old.flt', 'FLEET 2' + Eol +
    'object TService 7' + Eol +
    '  Day = 38000' + Eol +
    '  Kind = skTires' + Eol +
    '  Labour = 10' + Eol +
    '  Odometer = 5' + Eol +
    '  Parts = 0' + Eol +
    '  Shop = ''P''#227''o ''#128' + Eol +
    '  Text = ''''' + Eol +
    '  Vehicle = 3' + Eol +
    'end' + Eol +
    'seal 9017E9AC' + Eol);
  LoadFleet('old.flt');
  Check(ServiceText(7) = 'Tires|14.01.2004|5 km|P' + Txt([$E3]) + 'o ' + Txt([$20AC]) + '||10.00',
    'file of another version');
  Writeln('PASS');
end.
