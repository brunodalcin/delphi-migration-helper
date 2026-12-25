unit CargoDesk;

interface

procedure OpenVoyage(const Ship, Voyage, CountryFile, TariffFile: string);
procedure CloseVoyage;
procedure LoadManifest(const FileName: string);
function ContainerCount: Integer;
{ Value, duty and tax, such as "1200.00 90.00 206.40" }
function DutyText(const Number: string): string;
function StatusText(const Number: string): string;
function ReferenceOf(const Number: string): string;
function DoorLabel(const Number: string): string;
function Declare(const FileName: string): Integer;
function TakeReply(const FileName: string): Integer;
{ Between StartLog and StopLog every change of status goes to the log. }
procedure StartLog;
procedure StopLog;
function LogText: string;
function ReadyCount: Integer;

implementation

uses SysUtils, CgTypes, CgNumbers, CgCountries, CgTariff, CgManifest, CgDuty, CgNotify, CgDeclare,
  CgReply, CgLabel, CgLog;

var
  Countries: TCountries;
  Tariff: TTariff;
  Manifest: TManifest;
  News: TStatusNews;
  Log: TStatusLog;
  Yard: TYardCounter;

procedure NeedOpen;
begin
  if Manifest = nil then
    raise ECargoError.Create('No voyage is open');
end;

procedure CloseVoyage;
begin
  FreeAndNil(News);
  FreeAndNil(Log);
  FreeAndNil(Yard);
  FreeAndNil(Manifest);
  FreeAndNil(Tariff);
  FreeAndNil(Countries);
end;

procedure OpenVoyage(const Ship, Voyage, CountryFile, TariffFile: string);
begin
  CloseVoyage;
  Countries := TCountries.Create;
  Tariff := TTariff.Create;
  Manifest := TManifest.Create(Ship, Voyage);
  News := TStatusNews.Create;
  Log := TStatusLog.Create;
  Yard := TYardCounter.Create;
  News.Add(Yard.StatusChanged);
  Countries.LoadFromFile(CountryFile);
  Tariff.LoadFromFile(TariffFile);
end;

procedure LoadManifest(const FileName: string);
begin
  NeedOpen;
  Manifest.LoadFromFile(FileName);
end;

function ContainerCount: Integer;
begin
  NeedOpen;
  Result := Manifest.Count;
end;

function ContainerOf(const Number: string): TContainer;
begin
  NeedOpen;
  Result := Manifest.Find(CleanNumber(Number));
end;

function DutyText(const Number: string): string;
var
  Duty: TDutyResult;
begin
  Duty := DutyOf(ContainerOf(Number), Tariff, Countries);
  Result := AmountText(Duty.Value) + ' ' + AmountText(Duty.Duty) + ' ' + AmountText(Duty.Tax);
end;

function StatusText(const Number: string): string;
begin
  Result := StatusTexts[ContainerOf(Number).Status];
end;

function ReferenceOf(const Number: string): string;
begin
  Result := ContainerOf(Number).Reference;
end;

function DoorLabel(const Number: string): string;
begin
  Result := LabelText(ContainerOf(Number), Countries);
end;

function Declare(const FileName: string): Integer;
begin
  NeedOpen;
  Result := WriteDeclaration(FileName, Manifest, Tariff, Countries, News);
end;

function TakeReply(const FileName: string): Integer;
begin
  NeedOpen;
  Result := ReadReply(FileName, Manifest, News);
end;

procedure StartLog;
begin
  NeedOpen;
  News.Add(Log.StatusChanged);
end;

procedure StopLog;
begin
  NeedOpen;
  News.Remove(Log.StatusChanged);
end;

function LogText: string;
begin
  NeedOpen;
  Result := Log.Text;
end;

function ReadyCount: Integer;
begin
  NeedOpen;
  Result := Yard.Ready;
end;

initialization

finalization
  CloseVoyage;

end.
