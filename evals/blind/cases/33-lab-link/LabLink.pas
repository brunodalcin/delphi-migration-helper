unit LabLink;

interface

procedure OpenLab(const CatalogFile: string);
procedure CloseLab;
{ Reads the capture of the analyzer and returns the number of samples that were closed. }
function ImportCapture(const FileName: string): Integer;
function RejectedFrames: Integer;
function SampleCount: Integer;
function ResultText(const SampleCode, TestCode: string): string;
function SampleReport(const SampleCode: string): string;
procedure ExportSample(const SampleCode, FileName: string);
procedure OrderTests(const SampleCode, PatientName, TestCodes: string);
procedure SendOrders(const FileName: string);

implementation

uses SysUtils, Classes, LbTypes, LbTests, LbSamples, LbCapture, LbReader, LbQueue, LbRules, LbHl7,
  LbReport, LbSend;

var
  Catalog: TCatalog;
  Samples: TSampleList;
  Orders: TStringList;
  Names: TStringList;
  Rejected: Integer;

procedure NeedOpen;
begin
  if Catalog = nil then
    raise ELabError.Create('The laboratory is not open');
end;

procedure CloseLab;
begin
  ClearEvents;
  FreeAndNil(Names);
  FreeAndNil(Orders);
  FreeAndNil(Samples);
  FreeAndNil(Catalog);
end;

procedure OpenLab(const CatalogFile: string);
begin
  CloseLab;
  Catalog := TCatalog.Create;
  Samples := TSampleList.Create;
  Orders := TStringList.Create;
  Names := TStringList.Create;
  Rejected := 0;
  Catalog.LoadFromFile(CatalogFile);
end;

procedure TakeResult(Event: TLabEvent);
var
  Test: TTest;
  Value: Double;
begin
  Test := Catalog.Find(Event.Text);
  if (Test <> nil) and TryValue(Event.Value, Value) then
    Samples.Need(Event.Id).PutResult(Test, Value);
end;

{ The end of a message closes every sample that is still open. }
function CloseSamples: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Samples.Count - 1 do
    if not Samples[I].Closed then
    begin
      AddCalculated(Samples[I], Catalog);
      Samples[I].Close;
      Inc(Result);
    end;
end;

function DispatchEvents: Integer;
var
  Event: TLabEvent;
begin
  Result := 0;
  Event := TakeEvent;
  while Event <> nil do
  begin
    try
      case Event.Kind of
        evPatient:
          Samples.Need(Event.Id).SetPatient(Event.Value, Event.Text);
        evResult:
          TakeResult(Event);
        evEnd:
          Inc(Result, CloseSamples);
      end;
    finally
      Event.Free;
    end;
    Event := TakeEvent;
  end;
end;

function ImportCapture(const FileName: string): Integer;
var
  Capture: TCapture;
begin
  NeedOpen;
  Capture := TCapture.Create(FileName);
  try
    Rejected := ReadCapture(Capture).Rejected;
  finally
    Capture.Free;
  end;
  Result := DispatchEvents;
end;

function RejectedFrames: Integer;
begin
  Result := Rejected;
end;

function SampleCount: Integer;
begin
  NeedOpen;
  Result := Samples.Count;
end;

function ResultText(const SampleCode, TestCode: string): string;
var
  Item: TSampleResult;
begin
  NeedOpen;
  Result := '';
  Item := Samples.Find(SampleCode).FindResult(UpperCase(TestCode));
  if Item <> nil then
    Result := Trim(ValueText(Item.Value, Item.Test.Decimals) + ' ' + FlagTexts[Item.Flag]);
end;

function SampleReport(const SampleCode: string): string;
var
  Lines: TStringList;
begin
  NeedOpen;
  Lines := TStringList.Create;
  try
    PrintSample(Lines, Samples.Find(SampleCode));
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

procedure ExportSample(const SampleCode, FileName: string);
var
  Sample: TSample;
begin
  NeedOpen;
  Sample := Samples.Find(SampleCode);
  if not Sample.Closed then
    raise ELabError.CreateFmt('Sample %s is still open', [SampleCode]);
  WriteMessage(FileName, Sample);
end;

procedure OrderTests(const SampleCode, PatientName, TestCodes: string);
var
  Codes: TStringList;
  I: Integer;
begin
  NeedOpen;
  Codes := TStringList.Create;
  try
    Codes.CommaText := UpperCase(TestCodes);
    for I := 0 to Codes.Count - 1 do
      if Catalog.Find(Codes[I]) = nil then
        raise ELabError.CreateFmt('There is no test %s', [Codes[I]]);
    Orders.Values[SampleCode] := Codes.CommaText;
    Names.Values[SampleCode] := PatientName;
  finally
    Codes.Free;
  end;
end;

procedure SendOrders(const FileName: string);
begin
  NeedOpen;
  WriteWorklist(FileName, Orders, Names);
  Orders.Clear;
  Names.Clear;
end;

initialization

finalization
  CloseLab;

end.
