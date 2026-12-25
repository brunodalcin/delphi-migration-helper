unit MeasureNames;

interface

const
  msKilogram = 1;
  msGram = 2;
  msLiter = 3;
  msMilliliter = 4;
  msUnit = 5;

function UnitName(Measure: Integer): string;
function MeasureOf(const Name: string): Integer;
function SmallMeasure(Measure: Integer): Integer;

implementation

uses SysUtils;

const
  Names: array[msKilogram..msUnit] of string = ('kg', 'g', 'l', 'ml', 'un');

function UnitName(Measure: Integer): string;
begin
  if (Measure < Low(Names)) or (Measure > High(Names)) then
    raise EConvertError.CreateFmt('Unknown measure %d', [Measure]);
  Result := Names[Measure];
end;

function MeasureOf(const Name: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := Low(Names) to High(Names) do
    if SameText(Names[I], Trim(Name)) then
      Result := I;
  if Result = 0 then
    raise EConvertError.CreateFmt('Unknown measure "%s"', [Name]);
end;

function SmallMeasure(Measure: Integer): Integer;
begin
  Result := Measure;
  if (Measure = msKilogram) or (Measure = msLiter) then
    Result := Measure + 1;
end;

end.
