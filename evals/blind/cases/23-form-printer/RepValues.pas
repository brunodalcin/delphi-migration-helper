unit RepValues;

interface

uses Classes;

type
  { Named values that a template may use besides the fields: PAGE, ROWS, TODAY... }
  TVariables = class
  private
    FNames: TStringList;
    FValues: array of Variant;
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetValue(const Name: string; const Value: Variant);
    function GetValue(const Name: string; var Value: Variant): Boolean;
  end;

function ValueToText(const Value: Variant; Decimals: Integer): string;
function ValueIsText(const Value: Variant): Boolean;
function ValueToNumber(const Value: Variant): Double;
function ValueToBoolean(const Value: Variant): Boolean;
function CompareValues(const Left, Right: Variant): Integer;

implementation

uses SysUtils, Variants, RepTypes, RepFormat;

constructor TVariables.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
end;

destructor TVariables.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

procedure TVariables.SetValue(const Name: string; const Value: Variant);
var
  Index: Integer;
begin
  Index := FNames.IndexOf(Name);
  if Index < 0 then
  begin
    Index := FNames.Add(Name);
    SetLength(FValues, FNames.Count);
  end;
  FValues[Index] := Value;
end;

function TVariables.GetValue(const Name: string; var Value: Variant): Boolean;
var
  Index: Integer;
begin
  Index := FNames.IndexOf(Name);
  Result := Index >= 0;
  if Result then
    Value := FValues[Index];
end;

function ValueToText(const Value: Variant; Decimals: Integer): string;
var
  Whole: Integer;
begin
  case VarType(Value) of
    varEmpty, varNull:
      Result := '';
    varSmallint, varInteger, varByte, varShortInt, varWord, varLongWord:
      if Decimals > 0 then
        Result := NumberText(Value, Decimals)
      else
      begin
        Whole := Value;
        Result := IntToStr(Whole);
      end;
    varSingle, varDouble, varCurrency:
      Result := NumberText(Value, Decimals);
    varDate:
      Result := DateText(Value);
    varBoolean:
      if Value then
        Result := 'Yes'
      else
        Result := 'No';
    varString, varOleStr:
      Result := Value;
  else
    raise EReportError.CreateFmt('A value of type %d cannot be printed', [VarType(Value)]);
  end;
end;

function ValueIsText(const Value: Variant): Boolean;
begin
  Result := (VarType(Value) = varString) or (VarType(Value) = varOleStr);
end;

function ValueToNumber(const Value: Variant): Double;
begin
  if VarIsNull(Value) or VarIsEmpty(Value) then
    Result := 0
  else if ValueIsText(Value) then
    Result := ParseNumber(Value)
  else
    Result := Value;
end;

function ValueToBoolean(const Value: Variant): Boolean;
begin
  if VarType(Value) = varBoolean then
    Result := Value
  else if ValueIsText(Value) then
    Result := Value <> ''
  else
    Result := ValueToNumber(Value) <> 0;
end;

function CompareValues(const Left, Right: Variant): Integer;
var
  Difference: Double;
begin
  if ValueIsText(Left) and ValueIsText(Right) then
    Result := AnsiCompareStr(Left, Right)
  else
  begin
    Difference := ValueToNumber(Left) - ValueToNumber(Right);
    if Difference < 0 then
      Result := -1
    else if Difference > 0 then
      Result := 1
    else
      Result := 0;
  end;
end;

end.
