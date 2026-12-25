unit FxRun;

interface

uses FxTypes, FxCode, FxVars, FxTables;

type
  { Gives the value of a name that is not a variable }
  TResolveEvent = function(const Name: string): TValue of object;

{ Runs the code and returns what the cell shows. Errors are in docs/errors.md }
function RunCode(Code: TCode; Tables: TStepTables; Resolve: TResolveEvent): TValue;

implementation

uses SysUtils, Math, FxNumber, FxFuncs;

type
  TMachine = class
  private
    FStack: TValues;
    FCount: Integer;
    procedure Push(const Value: TValue);
    function Pop: TValue;
    function PopNumber: Double;
    procedure Calculate(Op: TOpCode);
    procedure Compare(Op: TOpCode);
    procedure Call(Index, Count: Integer; Tables: TStepTables);
  end;

procedure TMachine.Push(const Value: TValue);
begin
  if FCount = Length(FStack) then
    SetLength(FStack, FCount + 16);
  FStack[FCount] := Value;
  Inc(FCount);
end;

function TMachine.Pop: TValue;
begin
  Dec(FCount);
  Result := FStack[FCount];
end;

function TMachine.PopNumber: Double;
var
  Value: TValue;
begin
  Value := Pop;
  Result := Value.Number;
  if (Value.Kind = vkText) and not ParseNumber(Value.Text, Result) then
    raise ECellError.Create(ValueErrorText);
end;

procedure TMachine.Calculate(Op: TOpCode);
var
  A, B, Total: Double;
begin
  B := PopNumber;
  A := PopNumber;
  case Op of
    opAdd: Total := A + B;
    opSubtract: Total := A - B;
    opMultiply: Total := A * B;
    opDivide: Total := A / B;
  else
    if IsWhole(B) and (Abs(B) <= 1000) then
      Total := IntPower(A, Trunc(B))
    else
      Total := Power(A, B);
  end;
  Push(NumberValue(Total));
end;

{ A text and a number are never equal; two texts are compared without regard to capitals. }
procedure TMachine.Compare(Op: TOpCode);
var
  A, B: TValue;
  Order: Integer;
begin
  B := Pop;
  A := Pop;
  if A.Kind <> B.Kind then
    Order := Ord(A.Kind) - Ord(B.Kind)
  else if A.Kind = vkText then
    Order := AnsiCompareText(A.Text, B.Text)
  else if A.Number < B.Number then
    Order := -1
  else
    Order := Ord(A.Number > B.Number);
  case Op of
    opEqual: Push(BooleanValue(Order = 0));
    opDifferent: Push(BooleanValue(Order <> 0));
    opLess: Push(BooleanValue(Order < 0));
    opGreater: Push(BooleanValue(Order > 0));
    opLessEqual: Push(BooleanValue(Order <= 0));
  else
    Push(BooleanValue(Order >= 0));
  end;
end;

procedure TMachine.Call(Index, Count: Integer; Tables: TStepTables);
var
  Args: TValues;
  I: Integer;
begin
  SetLength(Args, Count);
  for I := Count - 1 downto 0 do
    Args[I] := Pop;
  Push(CallFunction(Index, Args, Tables));
end;

function TextOf(const Value: TValue): string;
begin
  if Value.Kind = vkText then
    Result := Value.Text
  else
    Result := NumberText(Value.Number);
end;

procedure Execute(Machine: TMachine; Code: TCode; Tables: TStepTables; Resolve: TResolveEvent);
var
  Op: TOpCode;
  Variable: TVariable;
  Index: Integer;
  Text: string;
begin
  Code.Rewind;
  repeat
    Op := Code.NextOp;
    case Op of
      opNumber:
        Machine.Push(NumberValue(Code.NextNumber));
      opText:
        Machine.Push(TextValue(Code.NextText));
      opVariable:
        begin
          Variable := Code.NextVariable;
          if Variable.Defined then
            Machine.Push(Variable.Value)
          else
            Machine.Push(Resolve(Variable.Name));
        end;
      opCall:
        begin
          Index := Code.NextByte;
          Machine.Call(Index, Code.NextByte, Tables);
        end;
      opNegate:
        Machine.Push(NumberValue(-Machine.PopNumber));
      opAdd..opPower:
        Machine.Calculate(Op);
      opConcat:
        begin
          Text := TextOf(Machine.Pop);
          Machine.Push(TextValue(TextOf(Machine.Pop) + Text));
        end;
      opEqual..opGreaterEqual:
        Machine.Compare(Op);
      opJump:
        Code.Jump(True);
      opJumpFalse:
        Code.Jump(Machine.PopNumber = 0);
    end;
  until Op = opEnd;
end;

function RunCode(Code: TCode; Tables: TStepTables; Resolve: TResolveEvent): TValue;
var
  Machine: TMachine;
  OldMask: TFPUExceptionMask;
begin
  Machine := TMachine.Create;
  OldMask := SetExceptionMask([exDenormalized, exUnderflow, exPrecision]);
  try
    try
      Execute(Machine, Code, Tables, Resolve);
      Result := Machine.Pop;
    except
      on EZeroDivide do
        raise ECellError.Create(DivisionText);
      on EMathError do
        raise ECellError.Create(NumberErrorText);
    end;
  finally
    SetExceptionMask(OldMask);
    Machine.Free;
  end;
end;

end.
