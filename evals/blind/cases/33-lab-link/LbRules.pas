unit LbRules;

interface

uses LbTests, LbSamples;

{ Adds the values that the laboratory calculates from others. Returns how many. }
function AddCalculated(Sample: TSample; Catalog: TCatalog): Integer;
{ What a person has to look at before the results leave the laboratory }
function ReviewReason(Sample: TSample): string;

implementation

uses SysUtils, LbTypes;

const
  TriglycerideLimit = 4.5;
  SodiumLow = 100;

function ValueOf(Sample: TSample; const Code: string; var Value: Double): Boolean;
var
  Item: TSampleResult;
begin
  Item := Sample.FindResult(Code);
  Result := Item <> nil;
  if Result then
    Value := Item.Value;
end;

function AddCalculated(Sample: TSample; Catalog: TCatalog): Integer;
var
  Chol, Hdl, Trig, Sodium, Chloride, Bicarbonate: Double;
  Test: TTest;
begin
  Result := 0;
  Test := Catalog.Find('LDL');
  if (Test <> nil) and ValueOf(Sample, 'CHOL', Chol) and ValueOf(Sample, 'HDL', Hdl) and
    ValueOf(Sample, 'TRIG', Trig) and (Trig <= TriglycerideLimit) then
  begin
    Sample.PutResult(Test, Chol - Hdl - Trig / 2.2);
    Inc(Result);
  end;
  Test := Catalog.Find('AGAP');
  if (Test <> nil) and ValueOf(Sample, 'NA', Sodium) and ValueOf(Sample, 'CL', Chloride) and
    ValueOf(Sample, 'HCO3', Bicarbonate) then
  begin
    Sample.PutResult(Test, Sodium - Chloride - Bicarbonate);
    Inc(Result);
  end;
end;

function ReviewReason(Sample: TSample): string;
var
  Value: Double;
  I: Integer;
begin
  Result := '';
  if Sample.HasPanic then
    Result := 'panic value';
  if ValueOf(Sample, 'NA', Value) and (Value < SodiumLow) then
    Result := 'sample looks diluted';
  for I := 0 to Sample.Count - 1 do
    if Sample[I].Value < 0 then
      Result := 'negative value of ' + Sample[I].Test.Title;
  if Sample.PatientName = '' then
    Result := 'patient without name';
end;

end.
