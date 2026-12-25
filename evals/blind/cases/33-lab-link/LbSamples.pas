unit LbSamples;

interface

uses Classes, LbTypes, LbTests;

type
  TSampleResult = class
    Test: TTest;
    Value: Double;
    Flag: TResultFlag;
    Repeated: Boolean;
  end;

  TSample = class
  private
    FCode: string;
    FPatientId: string;
    FPatientName: string;
    FResults: TList;
    FClosed: Boolean;
    function GetCount: Integer;
    function GetResult(Index: Integer): TSampleResult;
  public
    constructor Create(const ACode: string);
    destructor Destroy; override;
    procedure SetPatient(const Id, Name: string);
    procedure PutResult(Test: TTest; Value: Double);
    function FindResult(const TestCode: string): TSampleResult;
    function HasPanic: Boolean;
    procedure Close;
    property Code: string read FCode;
    property PatientId: string read FPatientId;
    property PatientName: string read FPatientName;
    property Closed: Boolean read FClosed;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TSampleResult read GetResult; default;
  end;

  TSampleList = class
  private
    FSamples: TList;
    function GetCount: Integer;
    function GetSample(Index: Integer): TSample;
  public
    constructor Create;
    destructor Destroy; override;
    function Find(const Code: string): TSample;
    function Need(const Code: string): TSample;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TSample read GetSample; default;
  end;

implementation

constructor TSample.Create(const ACode: string);
begin
  inherited Create;
  FCode := ACode;
  FResults := TList.Create;
end;

destructor TSample.Destroy;
var
  I: Integer;
begin
  for I := 0 to FResults.Count - 1 do
    TSampleResult(FResults[I]).Free;
  FResults.Free;
  inherited Destroy;
end;

function TSample.GetCount: Integer;
begin
  Result := FResults.Count;
end;

function TSample.GetResult(Index: Integer): TSampleResult;
begin
  Result := TSampleResult(FResults[Index]);
end;

procedure TSample.SetPatient(const Id, Name: string);
begin
  if (FPatientId <> '') and (FPatientId <> Id) then
    raise ELabError.CreateFmt('Sample %s belongs to patient %s', [FCode, FPatientId]);
  FPatientId := Id;
  FPatientName := Name;
end;

function FlagOf(Test: TTest; Value: Double): TResultFlag;
begin
  if Value <= Test.PanicLow then
    Result := rfPanicLow
  else if Value >= Test.PanicHigh then
    Result := rfPanicHigh
  else if Value < Test.Low then
    Result := rfLow
  else if Value > Test.High then
    Result := rfHigh
  else
    Result := rfNone;
end;

{ When the analyzer repeats a test the last value counts. }
procedure TSample.PutResult(Test: TTest; Value: Double);
var
  Item: TSampleResult;
begin
  Item := FindResult(Test.Code);
  if Item = nil then
  begin
    Item := TSampleResult.Create;
    Item.Test := Test;
    FResults.Add(Item);
  end
  else
    Item.Repeated := True;
  Item.Value := Value * Test.Factor;
  Item.Flag := FlagOf(Test, Item.Value);
end;

function TSample.FindResult(const TestCode: string): TSampleResult;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Items[I].Test.Code = TestCode then
      Result := Items[I];
end;

function TSample.HasPanic: Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to Count - 1 do
    if Items[I].Flag in [rfPanicLow, rfPanicHigh] then
      Result := True;
end;

procedure TSample.Close;
begin
  FClosed := True;
end;

constructor TSampleList.Create;
begin
  inherited Create;
  FSamples := TList.Create;
end;

destructor TSampleList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FSamples.Count - 1 do
    TSample(FSamples[I]).Free;
  FSamples.Free;
  inherited Destroy;
end;

function TSampleList.GetCount: Integer;
begin
  Result := FSamples.Count;
end;

function TSampleList.GetSample(Index: Integer): TSample;
begin
  Result := TSample(FSamples[Index]);
end;

function TSampleList.Find(const Code: string): TSample;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Code = Code then
      Exit;
  end;
  raise ELabError.CreateFmt('Sample %s is unknown', [Code]);
end;

function TSampleList.Need(const Code: string): TSample;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
  begin
    Result := Items[I];
    if Result.Code = Code then
      Exit;
  end;
  Result := TSample.Create(Code);
  FSamples.Add(Result);
end;

end.
