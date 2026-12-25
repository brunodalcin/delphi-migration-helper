unit CsParser;

interface

uses CsNodes;

{ The formula without the sign = }
function ParseFormula(const Text: string): TNode;

implementation

uses CsTypes, CsLexer, CsFuncs;

function ParseComparison(Lexer: TLexer): TNode; forward;

function ParseCell(const Name: string): TCellNode;
var
  Col, Row: Integer;
begin
  Result := nil;
  if ParseRef(Name, Col, Row) then
    Result := TCellNode.Create(Col, Row);
end;

procedure ParseArguments(Lexer: TLexer; Node: TNode);
begin
  if Lexer.Accept(')') then
    Exit;
  repeat
    Node.Add(ParseComparison(Lexer));
  until not Lexer.Accept(';');
  Lexer.Expect(')');
end;

function ParseName(Lexer: TLexer): TNode;
var
  Name: string;
  First, Last: TCellNode;
begin
  Name := Lexer.Token;
  Lexer.Next;
  if Lexer.Accept('(') then
  begin
    if not FunctionExists(Name) then
      raise ECellError.Create(ceName);
    Result := TFunctionNode.Create(Name);
    try
      ParseArguments(Lexer, Result);
    except
      Result.Free;
      raise;
    end;
    Exit;
  end;
  First := ParseCell(Name);
  if First = nil then
  begin
    Result := TNameNode.Create(Name);
    Exit;
  end;
  Result := First;
  if not Lexer.Accept(':') then
    Exit;
  Last := ParseCell(Lexer.Token);
  try
    if Last = nil then
      raise ECellError.Create(ceSyntax);
    Lexer.Next;
    Result := TRangeNode.Create(First, Last);
  finally
    First.Free;
    Last.Free;
  end;
end;

function ParseAtom(Lexer: TLexer): TNode;
begin
  if Lexer.Accept('-') then
  begin
    Result := TOperatorNode.Create('-', TNumberNode.Create(0), ParseAtom(Lexer));
    Exit;
  end;
  case Lexer.Kind of
    tkNumber:
      begin
        Result := TNumberNode.Create(Lexer.Number);
        Lexer.Next;
      end;
    tkName:
      Result := ParseName(Lexer);
  else
    Lexer.Expect('(');
    Result := ParseComparison(Lexer);
    try
      Lexer.Expect(')');
    except
      Result.Free;
      raise;
    end;
  end;
end;

{ Level 1 is the power, level 2 times and divide, level 3 plus and minus, level 4 compares }
function IsOperator(Lexer: TLexer; Level: Integer): Boolean;
begin
  case Level of
    1: Result := Lexer.IsSymbol('^');
    2: Result := Lexer.IsSymbol('*') or Lexer.IsSymbol('/');
    3: Result := Lexer.IsSymbol('+') or Lexer.IsSymbol('-');
  else
    Result := Lexer.IsSymbol('=') or Lexer.IsSymbol('<') or Lexer.IsSymbol('>') or
      Lexer.IsSymbol('<=') or Lexer.IsSymbol('>=') or Lexer.IsSymbol('<>');
  end;
end;

function ParseLevel(Lexer: TLexer; Level: Integer): TNode;
var
  Symbol: string;
begin
  if Level = 0 then
  begin
    Result := ParseAtom(Lexer);
    Exit;
  end;
  Result := ParseLevel(Lexer, Level - 1);
  try
    while IsOperator(Lexer, Level) do
    begin
      Symbol := Lexer.Token;
      Lexer.Next;
      Result := TOperatorNode.Create(Symbol, Result, ParseLevel(Lexer, Level - 1));
    end;
  except
    Result.Free;
    raise;
  end;
end;

function ParseComparison(Lexer: TLexer): TNode;
begin
  Result := ParseLevel(Lexer, 4);
end;

function ParseFormula(const Text: string): TNode;
var
  Lexer: TLexer;
begin
  Lexer := TLexer.Create(Text);
  try
    Result := ParseComparison(Lexer);
    if Lexer.Kind <> tkEnd then
    begin
      Result.Free;
      raise ECellError.Create(ceSyntax);
    end;
  finally
    Lexer.Free;
  end;
end;

end.
