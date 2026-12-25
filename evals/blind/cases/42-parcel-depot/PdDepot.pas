unit PdDepot;

interface

procedure OpenDepot(const Name: string);
procedure CloseDepot;
function NewCode(const Service: string; Number: Integer; const Country: string): string;
function ValidCode(const Code: string): Boolean;
{ Each range of post codes is first;last;zone, separated by a line end }
procedure BuildZones(const Ranges, FileName: string);
procedure LoadZones(const FileName: string);
procedure LoadNotice(const FileName: string);
procedure Receive(const Code: string);
function PriceOfParcel(const Code: string): Currency;
function StateOf(const Code: string): string;
function ZoneOfParcel(const Code: string): string;
{ Codes of the parcels, separated by commas }
function SearchParcels(const Words: string): string;
{ Returns the number of parcels on the route }
function StartRoute(const Zone, Driver: string; MaxGrams: Integer): Integer;
function RouteSheet: string;
procedure SaveRoute(const FileName: string; Year, Month, Day: Integer; const Greeting: WideString);
function FinishRoute(const FileName: string): Currency;
procedure SaveDelivered(const FileName: string);
function CheckDelivered(const FileName: string): Boolean;
function DepotSummary: string;

implementation

uses SysUtils, Classes, PdTypes, PdCodes, PdZones, PdParcels, PdTariff, PdRoute, PdReturns,
  PdArchive;

var
  DepotName: string;
  Parcels: TParcelTable;
  Zones: TZoneTable;
  Route: TRoute;

procedure NeedOpen;
begin
  if Parcels = nil then
    raise EDepotError.Create('The depot is closed');
end;

procedure CloseDepot;
begin
  FreeAndNil(Route);
  FreeAndNil(Zones);
  FreeAndNil(Parcels);
end;

procedure OpenDepot(const Name: string);
begin
  CloseDepot;
  DepotName := Name;
  Parcels := TParcelTable.Create;
  Zones := TZoneTable.Create;
end;

function NewCode(const Service: string; Number: Integer; const Country: string): string;
begin
  Result := MakeCode(Service, Number, Country);
end;

function ValidCode(const Code: string): Boolean;
begin
  Result := CodeIsValid(Code);
end;

procedure BuildZones(const Ranges, FileName: string);
var
  Source: TStringList;
begin
  Source := TStringList.Create;
  try
    Source.Text := Ranges;
    CompileZones(Source, FileName);
  finally
    Source.Free;
  end;
end;

procedure LoadZones(const FileName: string);
begin
  NeedOpen;
  Zones.LoadFromFile(FileName);
end;

procedure LoadNotice(const FileName: string);
begin
  NeedOpen;
  Parcels.LoadNotice(FileName);
end;

procedure Receive(const Code: string);
var
  Parcel: TParcel;
begin
  NeedOpen;
  Parcel := Parcels.Get(Code);
  if Parcel.State <> psExpected then
    raise EDepotError.CreateFmt('Parcel %s is %s', [Code, StateNames[Parcel.State]]);
  Parcel.Zone := Zones.ZoneOf(Parcel.PostCode);
  if Parcel.Zone = '' then
    raise EDepotError.CreateFmt('No zone for %s', [Parcel.PostCode]);
  Parcel.State := psReceived;
end;

function PriceOfParcel(const Code: string): Currency;
begin
  NeedOpen;
  Result := PriceOf(Parcels.Get(Code));
end;

function StateOf(const Code: string): string;
begin
  NeedOpen;
  Result := StateNames[Parcels.Get(Code).State];
end;

function ZoneOfParcel(const Code: string): string;
begin
  NeedOpen;
  Result := Parcels.Get(Code).Zone;
end;

function SearchParcels(const Words: string): string;
var
  Found: TStringList;
begin
  NeedOpen;
  Found := TStringList.Create;
  try
    Parcels.Search(Words, Found);
    Result := Found.CommaText;
  finally
    Found.Free;
  end;
end;

function StartRoute(const Zone, Driver: string; MaxGrams: Integer): Integer;
begin
  NeedOpen;
  if Route <> nil then
    raise EDepotError.Create('Another route is not finished');
  Route := TRoute.Create(Zone, Driver);
  Result := Route.Fill(Parcels, MaxGrams);
end;

procedure NeedRoute;
begin
  if Route = nil then
    raise EDepotError.Create('There is no route');
end;

function RouteSheet: string;
begin
  NeedRoute;
  Result := Route.SheetText;
end;

procedure SaveRoute(const FileName: string; Year, Month, Day: Integer; const Greeting: WideString);
begin
  NeedRoute;
  Route.SaveForTerminal(FileName, Year * 10000 + Month * 100 + Day, Greeting);
end;

function FinishRoute(const FileName: string): Currency;
begin
  NeedRoute;
  Result := ReadReturns(FileName, Parcels);
  FreeAndNil(Route);
end;

procedure SaveDelivered(const FileName: string);
begin
  NeedOpen;
  SaveArchive(FileName, Parcels);
end;

function CheckDelivered(const FileName: string): Boolean;
begin
  Result := ArchiveIsGood(FileName);
end;

function DepotSummary: string;
var
  State: TParcelState;
begin
  NeedOpen;
  Result := DepotName + ':';
  for State := Low(TParcelState) to High(TParcelState) do
    Result := Result + Format(' %s %d', [StateNames[State], Parcels.CountIn(State)]);
end;

initialization

finalization
  CloseDepot;

end.
