unit CsFuncs;

interface

type
  TNumberList = array of Double;

procedure AddNumber(var List: TNumberList; Value: Double);
function FunctionExists(const Name: string): Boolean;
function CallFunction(const Name: string; const Numbers: TNumberList): Double;

implementation

uses Math, CsTypes;

type
  TSheetFunction = function(const N: TNumberList): Double;

  TFunctionInfo = record
    Name: string;
    Least, Most: Integer;
    Run: TSheetFunction;
  end;

procedure AddNumber(var List: TNumberList; Value: Double);
begin
  SetLength(List, Length(List) + 1);
  List[High(List)] := Value;
end;

function FnSum(const N: TNumberList): Double;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(N) do
    Result := Result + N[I];
end;

function FnAvg(const N: TNumberList): Double;
begin
  Result := FnSum(N) / Length(N);
end;

function FnMin(const N: TNumberList): Double;
var
  I: Integer;
begin
  Result := N[0];
  for I := 1 to High(N) do
    if N[I] < Result then
      Result := N[I];
end;

function FnMax(const N: TNumberList): Double;
var
  I: Integer;
begin
  Result := N[0];
  for I := 1 to High(N) do
    if N[I] > Result then
      Result := N[I];
end;

function FnCount(const N: TNumberList): Double;
begin
  Result := Length(N);
end;

function FnAbs(const N: TNumberList): Double;
begin
  Result := Abs(N[0]);
end;

function FnSqrt(const N: TNumberList): Double;
begin
  Result := Sqrt(N[0]);
end;

{ Halves go away from zero, as on paper }
function FnRound(const N: TNumberList): Double;
var
  Scale: Double;
begin
  Scale := IntPower(10, Round(N[1]));
  Result := Int(Abs(N[0]) * Scale + 0.5000001) / Scale;
  if N[0] < 0 then
    Result := -Result;
end;

{ Payment of a loan: rate of the period, number of periods, amount }
function FnPmt(const N: TNumberList): Double;
begin
  if N[0] = 0 then
    Result := N[2] / N[1]
  else
    Result := N[2] * N[0] / (1 - Power(1 + N[0], -N[1]));
end;

const
  Functions: array[0..8] of TFunctionInfo = (
    (Name: 'SUM'; Least: 0; Most: MaxInt; Run: FnSum),
    (Name: 'AVG'; Least: 0; Most: MaxInt; Run: FnAvg),
    (Name: 'MIN'; Least: 1; Most: MaxInt; Run: FnMin),
    (Name: 'MAX'; Least: 1; Most: MaxInt; Run: FnMax),
    (Name: 'COUNT'; Least: 0; Most: MaxInt; Run: FnCount),
    (Name: 'ABS'; Least: 1; Most: 1; Run: FnAbs),
    (Name: 'SQRT'; Least: 1; Most: 1; Run: FnSqrt),
    (Name: 'ROUND'; Least: 2; Most: 2; Run: FnRound),
    (Name: 'PMT'; Least: 3; Most: 3; Run: FnPmt));

function IndexOfFunction(const Name: string): Integer;
begin
  for Result := 0 to High(Functions) do
    if Functions[Result].Name = Name then
      Exit;
  Result := -1;
end;

function FunctionExists(const Name: string): Boolean;
begin
  Result := (Name = 'IF') or (IndexOfFunction(Name) >= 0);
end;

function CallFunction(const Name: string; const Numbers: TNumberList): Double;
var
  Index: Integer;
begin
  Index := IndexOfFunction(Name);
  if Index < 0 then
    raise ECellError.Create(ceName);
  if (Length(Numbers) < Functions[Index].Least) or (Length(Numbers) > Functions[Index].Most) then
    raise ECellError.Create(ceValue);
  Result := Functions[Index].Run(Numbers);
end;

end.
