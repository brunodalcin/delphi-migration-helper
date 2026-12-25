unit LbTests;

interface

uses Classes;

type
  TTest = class
  private
    FCode: string;
    FTitle: string;
    FUnits: string;
    FDecimals: Integer;
    FLow, FHigh: Double;
    FPanicLow, FPanicHigh: Double;
    FFactor: Double;
  public
    property Code: string read FCode;
    property Title: string read FTitle;
    property Units: string read FUnits;
    property Decimals: Integer read FDecimals;
    property Low: Double read FLow;
    property High: Double read FHigh;
    property PanicLow: Double read FPanicLow;
    property PanicHigh: Double read FPanicHigh;
    property Factor: Double read FFactor;
  end;

  TCatalog = class
  private
    FTests: TStringList;
    function GetCount: Integer;
    function GetTest(Index: Integer): TTest;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Find(const Code: string): TTest;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TTest read GetTest; default;
  end;

implementation

uses SysUtils, LbTypes;

constructor TCatalog.Create;
begin
  inherited Create;
  FTests := TStringList.Create;
  FTests.Sorted := True;
  FTests.Duplicates := dupError;
end;

destructor TCatalog.Destroy;
var
  I: Integer;
begin
  for I := 0 to FTests.Count - 1 do
    FTests.Objects[I].Free;
  FTests.Free;
  inherited Destroy;
end;

function TCatalog.GetCount: Integer;
begin
  Result := FTests.Count;
end;

function TCatalog.GetTest(Index: Integer): TTest;
begin
  Result := TTest(FTests.Objects[Index]);
end;

function TakeField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(';', Line + ';');
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

function TakeValue(var Line: string; Default: Double): Double;
var
  Text: string;
begin
  Text := TakeField(Line);
  if Text = '' then
    Result := Default
  else if not TryValue(Text, Result) then
    raise ELabError.CreateFmt('"%s" is not a number', [Text]);
end;

{ code;title;units;decimals;low;high;panic low;panic high;factor }
procedure TCatalog.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line: string;
  Test: TTest;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Trim(Line) = '' then
        Continue;
      Test := TTest.Create;
      try
        Test.FCode := UpperCase(TakeField(Line));
        Test.FTitle := TakeField(Line);
        Test.FUnits := TakeField(Line);
        Test.FDecimals := StrToInt(TakeField(Line));
        Test.FLow := TakeValue(Line, 0);
        Test.FHigh := TakeValue(Line, 1E9);
        Test.FPanicLow := TakeValue(Line, -1);
        Test.FPanicHigh := TakeValue(Line, 1E9);
        Test.FFactor := TakeValue(Line, 1);
        FTests.AddObject(Test.FCode, Test);
      except
        Test.Free;
        raise;
      end;
    end;
  finally
    Lines.Free;
  end;
end;

function TCatalog.Find(const Code: string): TTest;
var
  Index: Integer;
begin
  Result := nil;
  if FTests.Find(UpperCase(Code), Index) then
    Result := Items[Index];
end;

end.
