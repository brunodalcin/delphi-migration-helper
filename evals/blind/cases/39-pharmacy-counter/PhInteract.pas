unit PhInteract;

interface

uses Classes, PhTypes, PhDrugs, PhPresc;

type
  TInteractions = class
  private
    FPairs: TStringList;
    function PairKey(const A, B: string): string;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const SubstanceA, SubstanceB, Warning: string);
    function WarningOf(const SubstanceA, SubstanceB: string): string;
    procedure Check(Prescription: TPrescription; Table: TDrugTable; Warnings: TStrings);
  end;

implementation

uses SysUtils, PhDates;

const
  ChildAge = 12;

constructor TInteractions.Create;
begin
  inherited Create;
  FPairs := TStringList.Create;
end;

destructor TInteractions.Destroy;
begin
  FPairs.Free;
  inherited Destroy;
end;

function TInteractions.PairKey(const A, B: string): string;
var
  First, Second: string;
begin
  First := AnsiLowerCase(A);
  Second := AnsiLowerCase(B);
  if CompareStr(First, Second) > 0 then
    Result := Second + '+' + First
  else
    Result := First + '+' + Second;
end;

procedure TInteractions.Add(const SubstanceA, SubstanceB, Warning: string);
begin
  FPairs.Values[PairKey(SubstanceA, SubstanceB)] := Warning;
end;

function TInteractions.WarningOf(const SubstanceA, SubstanceB: string): string;
begin
  Result := FPairs.Values[PairKey(SubstanceA, SubstanceB)];
end;

procedure TInteractions.Check(Prescription: TPrescription; Table: TDrugTable; Warnings: TStrings);
var
  I, J, Age: Integer;
  A, B: TDrug;
  Text: string;
begin
  for I := 0 to Prescription.Count - 1 do
    for J := I + 1 to Prescription.Count - 1 do
    begin
      A := Table.Get(Prescription[I].DrugCode);
      B := Table.Get(Prescription[J].DrugCode);
      Text := WarningOf(A.Substance, B.Substance);
      if Text <> '' then
        Warnings.Add(A.Name + ' + ' + B.Name + ': ' + Text);
    end;
  Age := AgeOn(Prescription.Birth, Prescription.Written);
  for I := 0 to Prescription.Count - 1 do
  begin
    A := Table.Get(Prescription[I].DrugCode);
    if (Age < ChildAge) and (A.DrugClass = dcControlled) then
      Warnings.Add(Format('%s: patient is %d years old', [A.Name, Age]));
  end;
end;

end.
