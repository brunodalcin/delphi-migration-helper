unit FleetDesk;

interface

procedure NewFleet;
procedure SaveFleet(const FileName: string);
procedure LoadFleet(const FileName: string);

{ Return the number of the new object }
function AddVehicle(const Plate, Model, Fuel: string; Year, Odometer: Integer;
  Bought: TDateTime; Price: Currency; Tank: Double; const Notes: string): Integer;
function AddService(const Plate, Kind: string; Day: TDateTime; Odometer: Integer;
  const Shop, Text: string; Labour, Parts: Currency): Integer;

{ The same, with the parts of the price list: codes with commas, as in "F-10,F-10,OL40" }
function AddServiceWithParts(const Plate, Kind: string; Day: TDateTime; Odometer: Integer;
  const Shop, Codes: string; Labour: Currency): Integer;
procedure SellVehicle(const Plate: string);

function VehicleText(const Plate: string): string;
function ServiceText(Id: Integer): string;
function ObjectCount: Integer;

{ Reads the price list of the dealer and returns the number of parts }
function LoadPrices(const FileName: string): Integer;
function PartText(const Code: string): string;

function CostsOf(FromDay, ToDay: TDateTime): string;
function DueServices(Today: TDateTime; Ahead: Integer): string;

{ Plate and model of a vehicle of a file, without loading the fleet }
function LookUpVehicle(const FileName: string; Id: Integer): string;

{ A new vehicle with the data of another }
function CopyVehicle(const Plate, NewPlate: string): Integer;

implementation

uses SysUtils, Classes, TypInfo, FleetModel, FleetStore, FleetParts, FleetReport, ObjProps;

var
  Store: TFleetStore;
  Prices: TPartList;

procedure NewFleet;
begin
  Store.Clear;
  Prices.Clear;
end;

procedure SaveFleet(const FileName: string);
begin
  Store.SaveTo(FileName);
end;

procedure LoadFleet(const FileName: string);
begin
  Store.LoadFrom(FileName);
end;

function EnumValue(Info: PTypeInfo; const Prefix, Name: string): Integer;
begin
  Result := GetEnumValue(Info, Prefix + Name);
  if Result < 0 then
    raise EFleetError.CreateFmt('Unknown value: %s', [Name]);
end;

{ An object that is not right does not enter the fleet. }
function Keep(Item: TFleetObject): Integer;
begin
  try
    Item.Check;
  except
    Item.Free;
    raise;
  end;
  Store.Add(Item);
  Result := Item.Id;
end;

procedure CheckNewPlate(const Plate: string);
var
  I: Integer;
begin
  for I := 0 to Store.Count - 1 do
    if (Store[I] is TVehicle) and SameText(TVehicle(Store[I]).Plate, Plate) then
      raise EFleetError.CreateFmt('Vehicle %s exists already', [Plate]);
end;

function AddVehicle(const Plate, Model, Fuel: string; Year, Odometer: Integer;
  Bought: TDateTime; Price: Currency; Tank: Double; const Notes: string): Integer;
var
  Vehicle: TVehicle;
begin
  CheckNewPlate(Plate);
  Vehicle := TVehicle.Create(Store.NextId);
  Vehicle.Plate := Plate;
  Vehicle.Model := Model;
  Vehicle.Fuel := TFuel(EnumValue(TypeInfo(TFuel), 'fu', Fuel));
  Vehicle.Year := Year;
  Vehicle.Odometer := Odometer;
  Vehicle.Bought := Bought;
  Vehicle.Price := Price;
  Vehicle.Tank := Tank;
  Vehicle.Notes := Notes;
  Result := Keep(Vehicle);
end;

function AddService(const Plate, Kind: string; Day: TDateTime; Odometer: Integer;
  const Shop, Text: string; Labour, Parts: Currency): Integer;
var
  Vehicle: TVehicle;
  Service: TService;
begin
  Vehicle := Store.VehicleOfPlate(Plate);
  if Vehicle.Situation = siSold then
    raise EFleetError.CreateFmt('Vehicle %s was sold', [Plate]);
  Service := TService.Create(Store.NextId);
  Service.Vehicle := Vehicle.Id;
  Service.Kind := TServiceKind(EnumValue(TypeInfo(TServiceKind), 'sk', Kind));
  Service.Day := Day;
  Service.Odometer := Odometer;
  Service.Shop := Shop;
  Service.Text := Text;
  Service.Labour := Labour;
  Service.Parts := Parts;
  Result := Keep(Service);
  if Odometer > Vehicle.Odometer then
    Vehicle.Odometer := Odometer;
end;

function AddServiceWithParts(const Plate, Kind: string; Day: TDateTime; Odometer: Integer;
  const Shop, Codes: string; Labour: Currency): Integer;
var
  List: TStringList;
  I: Integer;
  Part: TPart;
  Sum: Currency;
  Text: string;
begin
  Sum := 0;
  Text := '';
  List := TStringList.Create;
  try
    List.CommaText := Codes;
    for I := 0 to List.Count - 1 do
    begin
      Part := Prices.Find(List[I]);
      if Part = nil then
        raise EFleetError.CreateFmt('Part %s is not in the price list', [List[I]]);
      Sum := Sum + Part.Price;
      if Text <> '' then
        Text := Text + ' + ';
      Text := Text + Part.Description;
    end;
  finally
    List.Free;
  end;
  Result := AddService(Plate, Kind, Day, Odometer, Shop, Text, Labour, Sum);
end;

procedure SellVehicle(const Plate: string);
begin
  Store.VehicleOfPlate(Plate).Situation := siSold;
end;

function VehicleText(const Plate: string): string;
var
  Vehicle: TVehicle;
begin
  Vehicle := Store.VehicleOfPlate(Plate);
  Result := Format('%s|%s|%d|%d km|%s|%s|%s', [Vehicle.Plate, Vehicle.Model, Vehicle.Year,
    Vehicle.Odometer, DayText(Vehicle.Bought), MoneyText(Vehicle.Price), Vehicle.Notes]);
end;

function ServiceText(Id: Integer): string;
var
  I: Integer;
  Service: TService;
begin
  for I := 0 to Store.Count - 1 do
    if (Store[I].Id = Id) and (Store[I] is TService) then
    begin
      Service := TService(Store[I]);
      Result := Format('%s|%s|%d km|%s|%s|%s', [KindTexts[Service.Kind], DayText(Service.Day),
        Service.Odometer, Service.Shop, Service.Text, MoneyText(Service.Cost)]);
      Exit;
    end;
  raise EFleetError.CreateFmt('Service %d not found', [Id]);
end;

function ObjectCount: Integer;
begin
  Result := Store.Count;
end;

function LoadPrices(const FileName: string): Integer;
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    Prices.Load(Stream);
  finally
    Stream.Free;
  end;
  Result := Prices.Count;
end;

function PartText(const Code: string): string;
var
  Part: TPart;
begin
  Part := Prices.Find(Code);
  if Part = nil then
    raise EFleetError.CreateFmt('Part %s is not in the price list', [Code]);
  Result := Part.Description + ' ' + MoneyText(Part.Price);
end;

function CostsOf(FromDay, ToDay: TDateTime): string;
begin
  Result := CostReport(Store, FromDay, ToDay);
end;

function DueServices(Today: TDateTime; Ahead: Integer): string;
begin
  Result := DueReport(Store, Today, Ahead);
end;

function LookUpVehicle(const FileName: string; Id: Integer): string;
var
  Item: TFleetObject;
begin
  Item := ReadOneObject(FileName, Id);
  try
    if not (Item is TVehicle) then
      raise EFleetError.CreateFmt('Object %d is not a vehicle', [Id]);
    Result := TVehicle(Item).Plate + ' ' + TVehicle(Item).Model;
  finally
    Item.Free;
  end;
end;

function CopyVehicle(const Plate, NewPlate: string): Integer;
var
  Source, Vehicle: TVehicle;
begin
  Source := Store.VehicleOfPlate(Plate);
  CheckNewPlate(NewPlate);
  Vehicle := TVehicle.Create(Store.NextId);
  CopyProperties(Source, Vehicle);
  Vehicle.Plate := NewPlate;
  Vehicle.Odometer := 0;
  Vehicle.Situation := siActive;
  Result := Keep(Vehicle);
end;

initialization
  Store := TFleetStore.Create;
  Prices := TPartList.Create;

finalization
  Prices.Free;
  Store.Free;

end.
