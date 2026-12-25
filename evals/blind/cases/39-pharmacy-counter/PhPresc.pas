unit PhPresc;

interface

uses Classes, PhTypes;

type
  TPrescription = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TPrescriptionItem;
    procedure ReadItem(Value: string);
  public
    Patient: string;
    Birth: TDateTime;
    Doctor: string;
    Licence: string;
    Written: TDateTime;
    PlanPercent: Integer;
    PlanCard: string;
    constructor Create;
    destructor Destroy; override;
    procedure ReadText(const Text: string);
    procedure Validate(Day: TDateTime);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TPrescriptionItem read GetItem; default;
  end;

implementation

uses SysUtils, PhText, PhDates;

const
  ValidDays = 30;

constructor TPrescription.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TPrescription.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    Items[I].Free;
  FItems.Free;
  inherited Destroy;
end;

function TPrescription.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TPrescription.GetItem(Index: Integer): TPrescriptionItem;
begin
  Result := TPrescriptionItem(FItems[Index]);
end;

{ code, boxes, times a day, days, remark }
procedure TPrescription.ReadItem(Value: string);
var
  Item: TPrescriptionItem;
begin
  Item := TPrescriptionItem.Create;
  FItems.Add(Item);
  Item.DrugCode := StrToIntDef(NextField(Value, ','), 0);
  Item.Quantity := StrToIntDef(NextField(Value, ','), 0);
  Item.TimesPerDay := StrToIntDef(NextField(Value, ','), 1);
  Item.Days := StrToIntDef(NextField(Value, ','), 1);
  Item.Remark := Trim(Value);
  if (Item.DrugCode <= 0) or (Item.Quantity <= 0) then
    raise EPharmacyError.Create('Wrong item in the prescription');
end;

procedure TPrescription.ReadText(const Text: string);
var
  Lines: TStringList;
  I: Integer;
  Key, Value: string;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    for I := 0 to Lines.Count - 1 do
    begin
      Value := Lines[I];
      if Trim(Value) = '' then
        Continue;
      Key := UpperCase(NextField(Value, '='));
      if Key = 'PATIENT' then
        Patient := Trim(Value)
      else if Key = 'BIRTH' then
        Birth := ParseBirth(Value)
      else if Key = 'DOCTOR' then
        Doctor := Trim(Value)
      else if Key = 'LICENCE' then
        Licence := OnlyDigits(Value)
      else if Key = 'DATE' then
        Written := ParseDay(Value)
      else if Key = 'PLAN' then
      begin
        PlanCard := OnlyDigits(NextField(Value, ','));
        PlanPercent := StrToIntDef(Trim(Value), 0);
      end
      else if Key = 'ITEM' then
        ReadItem(Value)
      else
        raise EPharmacyError.CreateFmt('Unknown line in the prescription: %s', [Key]);
    end;
  finally
    Lines.Free;
  end;
end;

procedure TPrescription.Validate(Day: TDateTime);
begin
  if Patient = '' then
    raise EPharmacyError.Create('Prescription without a patient');
  if Licence = '' then
    raise EPharmacyError.Create('Prescription without the licence of the doctor');
  if (Written > Day) or (Written + ValidDays < Day) then
    raise EPharmacyError.Create('Prescription out of date');
  if Birth > Day then
    raise EPharmacyError.Create('Patient not born yet');
  if Count = 0 then
    raise EPharmacyError.Create('Prescription without items');
end;

end.
