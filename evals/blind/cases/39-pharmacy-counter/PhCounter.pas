unit PhCounter;

interface

uses PhTypes;

procedure OpenCounter(const Pharmacy, PharmacyNumber, Today, RegisterFile: string);
procedure CloseCounter;
procedure LoadDrugs(const FileName: string);
procedure LoadBatches(const FileName: string);
procedure AddInteraction(const SubstanceA, SubstanceB, Warning: string);
function SearchDrugs(const Typed: string): TIntegerArray;
function Equivalents(DrugCode: Integer): TIntegerArray;
function StockOf(DrugCode: Integer): Integer;
{ Returns the total that the patient pays }
function Dispense(const PrescriptionText: string): Currency;
function LabelCount: Integer;
function LabelText(Index: Integer): string;
function WarningCount: Integer;
function WarningText(Index: Integer): string;
procedure SaveClaims(const FileName: string);
procedure SaveShelfFile(const FileName: string);
function ShelfPrice(const FileName: string; DrugCode: Integer): Currency;
function RegisterOk: Boolean;
function RegisteredQuantity(DrugCode: Integer): Integer;

implementation

uses SysUtils, Classes, PhDates, PhMoney, PhDrugs, PhStock, PhSearch, PhPresc, PhInteract,
  PhLabel, PhShelfFile, PhRegister, PhClaim;

var
  PharmacyName: string;
  CounterDay: TDateTime;
  RegisterName: string;
  Drugs: TDrugTable;
  Stock: TStock;
  Interactions: TInteractions;
  Claims: TClaimFile;
  Labels, Warnings: TStringList;

procedure NeedOpen;
begin
  if Drugs = nil then
    raise EPharmacyError.Create('The counter is closed');
end;

procedure CloseCounter;
begin
  FreeAndNil(Claims);
  FreeAndNil(Interactions);
  FreeAndNil(Stock);
  FreeAndNil(Drugs);
  Labels.Clear;
  Warnings.Clear;
end;

procedure OpenCounter(const Pharmacy, PharmacyNumber, Today, RegisterFile: string);
begin
  CloseCounter;
  CounterDay := ParseDay(Today);
  PharmacyName := Pharmacy;
  RegisterName := RegisterFile;
  Drugs := TDrugTable.Create;
  Stock := TStock.Create;
  Interactions := TInteractions.Create;
  Claims := TClaimFile.Create(PharmacyNumber);
end;

procedure LoadDrugs(const FileName: string);
begin
  NeedOpen;
  Drugs.LoadFromFile(FileName);
end;

procedure LoadBatches(const FileName: string);
begin
  NeedOpen;
  Stock.LoadFromFile(FileName);
end;

procedure AddInteraction(const SubstanceA, SubstanceB, Warning: string);
begin
  NeedOpen;
  Interactions.Add(SubstanceA, SubstanceB, Warning);
end;

function SearchDrugs(const Typed: string): TIntegerArray;
begin
  NeedOpen;
  Result := SearchByName(Drugs, Typed);
end;

function Equivalents(DrugCode: Integer): TIntegerArray;
begin
  NeedOpen;
  Result := EquivalentsOf(Drugs, DrugCode);
end;

function StockOf(DrugCode: Integer): Integer;
begin
  NeedOpen;
  Result := Stock.Balance(DrugCode, CounterDay);
end;

procedure CheckStock(Prescription: TPrescription);
var
  I, J, Wanted: Integer;
begin
  for I := 0 to Prescription.Count - 1 do
  begin
    Drugs.Get(Prescription[I].DrugCode);
    Wanted := 0;
    for J := 0 to Prescription.Count - 1 do
      if Prescription[J].DrugCode = Prescription[I].DrugCode then
        Inc(Wanted, Prescription[J].Quantity);
    if StockOf(Prescription[I].DrugCode) < Wanted then
      raise EPharmacyError.CreateFmt('Not enough stock of drug %d', [Prescription[I].DrugCode]);
  end;
end;

procedure RegisterControlled(Prescription: TPrescription; Drug: TDrug; const Taken: TTakenList);
var
  Entry: TRegisterEntry;
  I: Integer;
begin
  for I := 0 to High(Taken) do
  begin
    Entry.Day := CounterDay;
    Entry.DrugCode := Drug.Code;
    Entry.Quantity := Taken[I].Quantity;
    Entry.Batch := Taken[I].Batch;
    Entry.Patient := Prescription.Patient;
    Entry.Licence := Prescription.Licence;
    AppendEntry(RegisterName, Entry);
  end;
end;

function DispenseItem(Prescription: TPrescription; Item: TPrescriptionItem): Currency;
var
  Drug: TDrug;
  Taken: TTakenList;
  Total, FromPlan: Currency;
begin
  Drug := Drugs.Get(Item.DrugCode);
  Taken := Stock.Take(Drug.Code, Item.Quantity, CounterDay);
  Total := Drug.Price * Item.Quantity;
  FromPlan := 0;
  if (Prescription.PlanPercent > 0) and NeedsPrescription(Drug.DrugClass) then
  begin
    FromPlan := PartOf(Total, Prescription.PlanPercent);
    Claims.AddClaim(Prescription.PlanCard, Prescription.Licence, Drug.Code, Item.Quantity,
      CounterDay, FromPlan);
  end;
  if Drug.DrugClass = dcControlled then
    RegisterControlled(Prescription, Drug, Taken);
  Labels.Add(BuildLabel(PharmacyName, Prescription, Item, Drug, Taken, CounterDay));
  Result := Total - FromPlan;
end;

function Dispense(const PrescriptionText: string): Currency;
var
  Prescription: TPrescription;
  I: Integer;
begin
  NeedOpen;
  Labels.Clear;
  Warnings.Clear;
  Result := 0;
  Prescription := TPrescription.Create;
  try
    Prescription.ReadText(PrescriptionText);
    Prescription.Validate(CounterDay);
    CheckStock(Prescription);
    if (Prescription.PlanPercent > 0) and not CardIsValid(Prescription.PlanCard) then
      raise EPharmacyError.CreateFmt('Wrong card of the plan: %s', [Prescription.PlanCard]);
    Interactions.Check(Prescription, Drugs, Warnings);
    for I := 0 to Prescription.Count - 1 do
      Result := Result + DispenseItem(Prescription, Prescription[I]);
  finally
    Prescription.Free;
  end;
end;

function LabelCount: Integer;
begin
  Result := Labels.Count;
end;

function LabelText(Index: Integer): string;
begin
  Result := Labels[Index];
end;

function WarningCount: Integer;
begin
  Result := Warnings.Count;
end;

function WarningText(Index: Integer): string;
begin
  Result := Warnings[Index];
end;

procedure SaveClaims(const FileName: string);
begin
  NeedOpen;
  Claims.SaveToFile(FileName);
end;

procedure SaveShelfFile(const FileName: string);
begin
  NeedOpen;
  WriteShelfFile(FileName, Drugs, CounterDay);
end;

function ShelfPrice(const FileName: string; DrugCode: Integer): Currency;
begin
  Result := ReadShelfPrice(FileName, DrugCode);
end;

function RegisterOk: Boolean;
begin
  Result := RegisterIsIntact(RegisterName);
end;

function RegisteredQuantity(DrugCode: Integer): Integer;
begin
  Result := RegisterTotal(RegisterName, DrugCode);
end;

initialization
  Labels := TStringList.Create;
  Warnings := TStringList.Create;

finalization
  CloseCounter;
  Labels.Free;
  Warnings.Free;

end.
