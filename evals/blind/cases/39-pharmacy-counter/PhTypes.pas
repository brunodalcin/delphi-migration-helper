unit PhTypes;

interface

uses SysUtils;

type
  EPharmacyError = class(Exception);

  TDrugClass = (dcFree, dcPrescription, dcAntibiotic, dcControlled);

  TIntegerArray = array of Integer;

  TDrug = class
  public
    Code: Integer;
    Name: string;
    Form: string;
    Price: Currency;
    DrugClass: TDrugClass;
    Substance: string;
  end;

  TPrescriptionItem = class
  public
    DrugCode: Integer;
    Quantity: Integer;
    TimesPerDay: Integer;
    Days: Integer;
    Remark: string;
  end;

const
  DrugClassLetters: array[TDrugClass] of Char = ('F', 'P', 'A', 'C');
  DrugClassNames: array[TDrugClass] of string = ('free sale', 'prescription', 'antibiotic',
    'controlled');

function DrugClassOf(Letter: Char): TDrugClass;
function NeedsPrescription(DrugClass: TDrugClass): Boolean;

implementation

function DrugClassOf(Letter: Char): TDrugClass;
begin
  for Result := Low(TDrugClass) to High(TDrugClass) do
    if DrugClassLetters[Result] = UpCase(Letter) then
      Exit;
  raise EPharmacyError.CreateFmt('Unknown class of drug: %s', [Letter]);
end;

function NeedsPrescription(DrugClass: TDrugClass): Boolean;
begin
  Result := DrugClass <> dcFree;
end;

end.
