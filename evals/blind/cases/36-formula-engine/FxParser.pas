unit FxParser;

interface

uses FxCode, FxVars;

{ Compiles one formula. The caller frees the result. }
function CompileFormula(const Text: string; Variables: TVariables): TCode;

implementation

uses SysUtils, FxTypes, FxLexer, FxNumber, FxFuncs;

type
  TParser = class
  private
    FLexer: TLexer;
    FCode: TCode;
    FVariables: TVariables;
    procedure Condition;
    procedure Joined;
    procedure Sum;
    procedure Product;
    procedure Power;
    procedure Factor;
    procedure NameOrCall;
    procedure IfCall;
  end;

const
  Comparisons: array[opEqual..opGreaterEqual] of string = ('=', '<>', '<', '>', '<=', '>=');

procedure TParser.Condition;
var
  Op: TOpCode;
begin
  Joined;
  for Op := opEqual to opGreaterEqual do
    if FLexer.IsSymbol(Comparisons[Op]) then
    begin
      FLexer.Next;
      Joined;
      FCode.Emit(Op);
      Exit;
    end;
end;

procedure TParser.Joined;
begin
  Sum;
  while FLexer.IsSymbol('&') do
  begin
    FLexer.Next;
    Sum;
    FCode.Emit(opConcat);
  end;
end;

procedure TParser.Sum;
var
  Op: TOpCode;
begin
  Product;
  while FLexer.IsSymbol('+') or FLexer.IsSymbol('-') do
  begin
    if FLexer.IsSymbol('+') then
      Op := opAdd
    else
      Op := opSubtract;
    FLexer.Next;
    Product;
    FCode.Emit(Op);
  end;
end;

procedure TParser.Product;
var
  Op: TOpCode;
begin
  Power;
  while FLexer.IsSymbol('*') or FLexer.IsSymbol('/') do
  begin
    if FLexer.IsSymbol('*') then
      Op := opMultiply
    else
      Op := opDivide;
    FLexer.Next;
    Power;
    FCode.Emit(Op);
  end;
end;

procedure TParser.Power;
begin
  Factor;
  if FLexer.IsSymbol('^') then
  begin
    FLexer.Next;
    Power;
    FCode.Emit(opPower);
  end;
end;

procedure TParser.Factor;
var
  Number: Double;
begin
  case FLexer.Kind of
    tkNumber:
      begin
        if not ParseNumber(FLexer.Token, Number) then
          FLexer.Fail('Wrong number');
        FCode.EmitNumber(Number);
        FLexer.Next;
      end;
    tkText:
      begin
        FCode.EmitText(FLexer.Token);
        FLexer.Next;
      end;
    tkName:
      NameOrCall;
  else
    if FLexer.IsSymbol('-') then
    begin
      FLexer.Next;
      Factor;
      FCode.Emit(opNegate);
    end
    else
    begin
      FLexer.Expect('(');
      Condition;
      FLexer.Expect(')');
    end;
  end;
end;

{ IF(condition, value, other value): only one of the two is calculated. }
procedure TParser.IfCall;
var
  Other, Finish: Integer;
begin
  Condition;
  Other := FCode.EmitJump(opJumpFalse);
  FLexer.Expect(',');
  Condition;
  Finish := FCode.EmitJump(opJump);
  FLexer.Expect(',');
  FCode.Land(Other);
  Condition;
  FCode.Land(Finish);
  FLexer.Expect(')');
end;

procedure TParser.NameOrCall;
var
  Name: string;
  Index, Count: Integer;
begin
  Name := FLexer.Token;
  FLexer.Next;
  if not FLexer.IsSymbol('(') then
  begin
    FCode.EmitVariable(FVariables.Need(Name));
    Exit;
  end;
  FLexer.Next;
  if Name = 'IF' then
  begin
    IfCall;
    Exit;
  end;
  Index := FunctionIndex(Name);
  if Index < 0 then
    FLexer.Fail(Format('There is no function %s', [Name]));
  Count := 1;
  Condition;
  while FLexer.IsSymbol(',') do
  begin
    FLexer.Next;
    Condition;
    Inc(Count);
  end;
  FLexer.Expect(')');
  CheckArguments(Index, Count);
  FCode.Emit(opCall);
  FCode.EmitByte(Index);
  FCode.EmitByte(Count);
end;

function CompileFormula(const Text: string; Variables: TVariables): TCode;
var
  Parser: TParser;
begin
  Result := TCode.Create;
  Parser := TParser.Create;
  try
    try
      Parser.FCode := Result;
      Parser.FVariables := Variables;
      Parser.FLexer := TLexer.Create(Text);
      Parser.Condition;
      if Parser.FLexer.Kind <> tkEnd then
        Parser.FLexer.Fail(Format('"%s" was not expected', [Parser.FLexer.Token]));
      Result.Emit(opEnd);
    except
      Result.Free;
      raise;
    end;
  finally
    Parser.FLexer.Free;
    Parser.Free;
  end;
end;

end.
