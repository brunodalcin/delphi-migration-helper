unit RepExpr;

interface

uses RepLexer;

type
  { Who evaluates gives the values of the names and the sums over the rows of the scope. }
  IValueSource = interface
    ['{5B1C0A56-0B9C-4C7D-9C6F-3F0A7D8E2B11}']
    function ValueOf(const Name: string; var Value: Variant): Boolean;
    function SumOf(const Name: string): Double;
  end;

  TEvaluator = class
  private
    FLexer: TExprLexer;
    FSource: IValueSource;
    function Comparison: Variant;
    function Sum: Variant;
    function Product: Variant;
    function Factor: Variant;
    function CallFunction(const Name: string): Variant;
  public
    constructor Create(const ASource: IValueSource);
    function Evaluate(const Text: string): Variant;
  end;

implementation

uses SysUtils, Variants, RepTypes, RepFormat, RepValues;

constructor TEvaluator.Create(const ASource: IValueSource);
begin
  inherited Create;
  FSource := ASource;
end;

function TEvaluator.Evaluate(const Text: string): Variant;
begin
  FLexer := TExprLexer.Create(Text);
  try
    Result := Comparison;
    if FLexer.Kind <> tkEnd then
      FLexer.Fail('End of the expression expected');
  finally
    FreeAndNil(FLexer);
  end;
end;

function TEvaluator.Comparison: Variant;
var
  Symbol: string;
  Order: Integer;
begin
  Result := Sum;
  while FLexer.IsSymbol('=') or FLexer.IsSymbol('<') or FLexer.IsSymbol('>') or
    FLexer.IsSymbol('<=') or FLexer.IsSymbol('>=') or FLexer.IsSymbol('<>') do
  begin
    Symbol := FLexer.Token;
    FLexer.Next;
    Order := CompareValues(Result, Sum);
    if Symbol = '=' then
      Result := Order = 0
    else if Symbol = '<>' then
      Result := Order <> 0
    else if Symbol = '<' then
      Result := Order < 0
    else if Symbol = '>' then
      Result := Order > 0
    else if Symbol = '<=' then
      Result := Order <= 0
    else
      Result := Order >= 0;
  end;
end;

function TEvaluator.Sum: Variant;
var
  Right: Variant;
  Minus: Boolean;
begin
  Result := Product;
  while FLexer.IsSymbol('+') or FLexer.IsSymbol('-') do
  begin
    Minus := FLexer.IsSymbol('-');
    FLexer.Next;
    Right := Product;
    if Minus then
      Result := ValueToNumber(Result) - ValueToNumber(Right)
    else if ValueIsText(Result) or ValueIsText(Right) then
      Result := ValueToText(Result, 0) + ValueToText(Right, 0)
    else
      Result := ValueToNumber(Result) + ValueToNumber(Right);
  end;
end;

function TEvaluator.Product: Variant;
var
  Right: Double;
begin
  Result := Factor;
  while FLexer.IsSymbol('*') or FLexer.IsSymbol('/') do
    if FLexer.IsSymbol('*') then
    begin
      FLexer.Next;
      Result := ValueToNumber(Result) * ValueToNumber(Factor);
    end
    else
    begin
      FLexer.Next;
      Right := ValueToNumber(Factor);
      if Right = 0 then
        Result := 0
      else
        Result := ValueToNumber(Result) / Right;
    end;
end;

function TEvaluator.Factor: Variant;
var
  Name: string;
begin
  case FLexer.Kind of
    tkNumber:
      begin
        Result := ParseNumber(FLexer.Token);
        FLexer.Next;
      end;
    tkText:
      begin
        Result := FLexer.Token;
        FLexer.Next;
      end;
    tkName:
      begin
        Name := FLexer.Token;
        FLexer.Next;
        if FLexer.IsSymbol('(') then
          Result := CallFunction(Name)
        else if not FSource.ValueOf(Name, Result) then
          FLexer.Fail(Name + ' is not known');
      end;
  else
    if FLexer.IsSymbol('-') then
    begin
      FLexer.Next;
      Result := -ValueToNumber(Factor);
    end
    else
    begin
      FLexer.Expect('(');
      Result := Comparison;
      FLexer.Expect(')');
    end;
  end;
end;

function TEvaluator.CallFunction(const Name: string): Variant;
var
  First, Second: Variant;
begin
  FLexer.Expect('(');
  if Name = 'SUM' then
  begin
    Result := FSource.SumOf(FLexer.Token);
    FLexer.Next;
  end
  else if Name = 'UPPER' then
    Result := AnsiUpperCase(ValueToText(Comparison, 0))
  else if Name = 'LEFT' then
  begin
    First := Comparison;
    FLexer.Expect(',');
    Second := Comparison;
    Result := Copy(ValueToText(First, 0), 1, Trunc(ValueToNumber(Second)));
  end
  else if Name = 'IF' then
  begin
    First := Comparison;
    FLexer.Expect(',');
    Result := Comparison;
    FLexer.Expect(',');
    Second := Comparison;
    if not ValueToBoolean(First) then
      Result := Second;
  end
  else
    FLexer.Fail('Function ' + Name + ' does not exist');
  FLexer.Expect(')');
end;

end.
