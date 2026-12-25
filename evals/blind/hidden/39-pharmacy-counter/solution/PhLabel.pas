unit PhLabel;

interface

uses PhTypes, PhStock, PhPresc;

const
  LabelWidth = 32;

function BuildLabel(const Pharmacy: string; Prescription: TPrescription; Item: TPrescriptionItem;
  Drug: TDrug; const Taken: TTakenList; Day: TDateTime): string;

implementation

uses SysUtils, Classes, PhText, PhDates;

{ Left and right text on one line of the label }
function TwoSides(const Left, Right: string): string;
var
  Line: array[0..LabelWidth] of Char;
  Start, I: Integer;
begin
  for I := 0 to LabelWidth - 1 do
    Line[I] := ' ';
  Line[LabelWidth] := #0;
  Start := LabelWidth - Length(Right);
  Move(PChar(Left)^, Line, Length(Left) * SizeOf(Char));
  Move(PChar(Right)^, Line[Start], Length(Right) * SizeOf(Char));
  Result := Line;
end;

function Centered(const Text: string): string;
var
  Short: string;
begin
  Short := Copy(Text, 1, LabelWidth);
  Result := PadRight(StringOfChar(' ', (LabelWidth - Length(Short)) div 2) + Short, LabelWidth);
end;

function DosageText(Item: TPrescriptionItem): string;
begin
  if Item.TimesPerDay = 1 then
    Result := 'Once a day'
  else
    Result := Format('Every %d hours', [24 div Item.TimesPerDay]);
  if Item.Days > 1 then
    Result := Result + Format(', for %d days', [Item.Days]);
  if Item.Remark <> '' then
    Result := Result + ', ' + Item.Remark;
end;

function BuildLabel(const Pharmacy: string; Prescription: TPrescription; Item: TPrescriptionItem;
  Drug: TDrug; const Taken: TTakenList; Day: TDateTime): string;
var
  Lines, Dosage: TStringList;
  I: Integer;
begin
  Lines := TStringList.Create;
  Dosage := TStringList.Create;
  try
    Lines.Add(Centered(Pharmacy));
    Lines.Add(PadRight(Prescription.Patient, LabelWidth));
    Lines.Add(TwoSides(Copy(Drug.Name, 1, 20), IntToStr(Item.Quantity) + ' x ' + Copy(Drug.Form, 1, 6)));
    WrapText32(DosageText(Item), LabelWidth, Dosage);
    for I := 0 to Dosage.Count - 1 do
      Lines.Add(PadRight(Dosage[I], LabelWidth));
    for I := 0 to High(Taken) do
      Lines.Add(TwoSides('Batch ' + Taken[I].Batch, 'exp. ' + ExpiryText(Taken[I].Expiry)));
    Lines.Add(TwoSides('Dr. ' + Copy(Prescription.Doctor, 1, 16), DayText(Day)));
    Result := '';
    for I := 0 to Lines.Count - 1 do
      Result := Result + Lines[I] + #13#10;
  finally
    Dosage.Free;
    Lines.Free;
  end;
end;

end.
