unit LbReport;

interface

uses Classes, LbSamples;

procedure PrintSample(Lines: TStrings; Sample: TSample);

implementation

uses SysUtils, LbTypes, LbRules;

function PadRight(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function PadLeft(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(Text)) + Text;
end;

function RangeText(Item: TSampleResult): string;
begin
  Result := ValueText(Item.Test.Low, Item.Test.Decimals) + ' - ' +
    ValueText(Item.Test.High, Item.Test.Decimals);
end;

procedure PrintSample(Lines: TStrings; Sample: TSample);
var
  I: Integer;
  Line: string;
begin
  Lines.Add('Sample ' + Sample.Code + '  ' + Sample.PatientName + ' (' + Sample.PatientId + ')');
  for I := 0 to Sample.Count - 1 do
  begin
    Line := PadRight(Sample[I].Test.Title, 20) +
      PadLeft(ValueText(Sample[I].Value, Sample[I].Test.Decimals), 8) + ' ' +
      PadRight(FlagTexts[Sample[I].Flag], 3) + PadRight(Sample[I].Test.Units, 10) +
      RangeText(Sample[I]);
    if Sample[I].Repeated then
      Line := Line + ' (repeated)';
    Lines.Add(Line);
  end;
  if ReviewReason(Sample) <> '' then
    Lines.Add('Review: ' + ReviewReason(Sample));
end;

end.
