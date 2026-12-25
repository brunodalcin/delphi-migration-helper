unit FxFuncs;

interface

uses FxTypes, FxTables;

{ Returns the number of the function, or -1. }
function FunctionIndex(const Name: string): Integer;
procedure CheckArguments(Index, Count: Integer);
function CallFunction(Index: Integer; const Args: TValues; Tables: TStepTables): TValue;

implementation

uses SysUtils, FxNumber;

type
  TFunctionId = (fnAbs, fnDiv, fnExp, fnInt, fnLeft, fnLen, fnLookup, fnMax, fnMid, fnMin, fnMod,
    fnRound, fnSqrt, fnSum, fnText, fnUpper);

  TFunctionInfo = record
    Name: string;
    MinArgs: Integer;
    MaxArgs: Integer;
  end;

const
  Many = 32;
  Functions: array[TFunctionId] of TFunctionInfo = (
    (Name: 'ABS'; MinArgs: 1; MaxArgs: 1),
    (Name: 'DIV'; MinArgs: 2; MaxArgs: 2),
    (Name: 'EXP'; MinArgs: 1; MaxArgs: 1),
    (Name: 'INT'; MinArgs: 1; MaxArgs: 1),
    (Name: 'LEFT'; MinArgs: 2; MaxArgs: 2),
    (Name: 'LEN'; MinArgs: 1; MaxArgs: 1),
    (Name: 'LOOKUP'; MinArgs: 2; MaxArgs: 2),
    (Name: 'MAX'; MinArgs: 1; MaxArgs: Many),
    (Name: 'MID'; MinArgs: 3; MaxArgs: 3),
    (Name: 'MIN'; MinArgs: 1; MaxArgs: Many),
    (Name: 'MOD'; MinArgs: 2; MaxArgs: 2),
    (Name: 'ROUND'; MinArgs: 1; MaxArgs: 2),
    (Name: 'SQRT'; MinArgs: 1; MaxArgs: 1),
    (Name: 'SUM'; MinArgs: 1; MaxArgs: Many),
    (Name: 'TEXT'; MinArgs: 1; MaxArgs: 1),
    (Name: 'UPPER'; MinArgs: 1; MaxArgs: 1));

function FunctionIndex(const Name: string): Integer;
var
  Id: TFunctionId;
begin
  Result := -1;
  for Id := Low(TFunctionId) to High(TFunctionId) do
    if Functions[Id].Name = Name then
      Result := Ord(Id);
end;

procedure CheckArguments(Index, Count: Integer);
begin
  with Functions[TFunctionId(Index)] do
    if (Count < MinArgs) or (Count > MaxArgs) then
      raise ESyntaxError.CreateFmt('%s does not take %d arguments', [Name, Count]);
end;

function NumberOf(const Value: TValue): Double;
begin
  Result := Value.Number;
  if (Value.Kind = vkText) and not ParseNumber(Value.Text, Result) then
    raise ECellError.Create(ValueErrorText);
end;

function TextOf(const Value: TValue): string;
begin
  if Value.Kind = vkText then
    Result := Value.Text
  else
    Result := NumberText(Value.Number);
end;

function Extreme(const Args: TValues; Sign: Integer): Double;
var
  I: Integer;
begin
  Result := NumberOf(Args[0]);
  for I := 1 to High(Args) do
    if (NumberOf(Args[I]) - Result) * Sign > 0 then
      Result := NumberOf(Args[I]);
end;

function SumOf(const Args: TValues): Double;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Args) do
    Result := Result + NumberOf(Args[I]);
end;

function SquareRoot(X: Double): Double;
begin
  Result := Sqrt(X);
end;

function RoundArgs(const Args: TValues): Double;
var
  Digits: Integer;
begin
  Digits := 0;
  if Length(Args) > 1 then
    Digits := Trunc(NumberOf(Args[1]));
  if (Digits < 0) or (Digits > 9) then
    raise ECellError.Create(ValueErrorText);
  Result := RoundHalfUp(NumberOf(Args[0]), Digits);
end;

function CallFunction(Index: Integer; const Args: TValues; Tables: TStepTables): TValue;
var
  Number: Double;
begin
  case TFunctionId(Index) of
    fnAbs: Result := NumberValue(Abs(NumberOf(Args[0])));
    fnDiv: Result := NumberValue(DivideWhole(NumberOf(Args[0]), NumberOf(Args[1])));
    fnExp: Result := NumberValue(Exp(NumberOf(Args[0])));
    fnInt: Result := NumberValue(Int(NumberOf(Args[0])));
    fnLeft: Result := TextValue(Copy(TextOf(Args[0]), 1, Trunc(NumberOf(Args[1]))));
    fnLen: Result := NumberValue(Length(TextOf(Args[0])));
    fnLookup:
      begin
        if not Tables.Find(TextOf(Args[0]), NumberOf(Args[1]), Number) then
          raise ECellError.Create(ReferenceText);
        Result := NumberValue(Number);
      end;
    fnMax: Result := NumberValue(Extreme(Args, 1));
    fnMid: Result := TextValue(Copy(TextOf(Args[0]), Trunc(NumberOf(Args[1])),
      Trunc(NumberOf(Args[2]))));
    fnMin: Result := NumberValue(Extreme(Args, -1));
    fnMod: Result := NumberValue(RemainderWhole(NumberOf(Args[0]), NumberOf(Args[1])));
    fnRound: Result := NumberValue(RoundArgs(Args));
    fnSqrt: Result := NumberValue(SquareRoot(NumberOf(Args[0])));
    fnSum: Result := NumberValue(SumOf(Args));
    fnText: Result := TextValue(TextOf(Args[0]));
  else
    Result := TextValue(AnsiUpperCase(TextOf(Args[0])));
  end;
end;

end.
