unit LbHl7;

interface

uses LbSamples;

{ One message for the hospital, version 2.4, in UTF-8. The layout is in docs/hospital-file.md }
procedure WriteMessage(const FileName: string; Sample: TSample);

implementation

uses SysUtils, Classes, LbTypes, LbAscii;

function Encode(const Text: string): string;
begin
  Result := StringReplace(Text, '\', '\E\', [rfReplaceAll]);
  Result := StringReplace(Result, '|', '\F\', [rfReplaceAll]);
  Result := StringReplace(Result, '^', '\S\', [rfReplaceAll]);
  Result := StringReplace(Result, '&', '\T\', [rfReplaceAll]);
end;

function PersonField(const Name: string): string;
var
  P: Integer;
begin
  P := Pos(', ', Name);
  if P = 0 then
    Result := Encode(Name)
  else
    Result := Encode(Copy(Name, 1, P - 1)) + '^' + Encode(Copy(Name, P + 2, Length(Name)));
end;

function ResultSegment(Index: Integer; Item: TSampleResult): string;
begin
  Result := Format('OBX|%d|NM|%s^%s||%s|%s|%s-%s|%s|||F', [Index, Item.Test.Code,
    Encode(Item.Test.Title), ValueText(Item.Value, Item.Test.Decimals), Encode(Item.Test.Units),
    ValueText(Item.Test.Low, Item.Test.Decimals), ValueText(Item.Test.High, Item.Test.Decimals),
    FlagTexts[Item.Flag]]);
end;

procedure WriteMessage(const FileName: string; Sample: TSample);
var
  F: TFileStream;
  Text: string;
  Bytes: UTF8String;
  I: Integer;
begin
  Text := 'MSH|^~\&|LABLINK|LAB|||||ORU^R01|' + Sample.Code + '|P|2.4||||||UNICODE UTF-8' + CR +
    'PID|1||' + Sample.PatientId + '||' + PersonField(Sample.PatientName) + CR +
    'OBR|1||' + Sample.Code + CR;
  for I := 0 to Sample.Count - 1 do
    Text := Text + ResultSegment(I + 1, Sample[I]) + CR;
  Bytes := UTF8Encode(Text);
  F := TFileStream.Create(FileName, fmCreate);
  try
    F.WriteBuffer(Bytes[1], Length(Bytes));
  finally
    F.Free;
  end;
end;

end.
