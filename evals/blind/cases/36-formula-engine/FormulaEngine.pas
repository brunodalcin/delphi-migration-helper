unit FormulaEngine;

interface

{ Every result is the text that the cell shows. }
function Evaluate(const Formula: string): string;
{ Arguments come in pairs: Evaluate('PRICE * QTY', ['PRICE', 12.5, 'QTY', 3]) }
function EvaluateWith(const Formula: string; const Args: array of const): string;
procedure SetNumber(const Name: string; Value: Double);
procedure SetText(const Name, Value: string);
procedure ClearVariables;
procedure LoadTables(const FileName: string);
procedure DefineFormula(const Name, Text: string);
function RunFormula(const Name: string): string;
function FormulaCount: Integer;
function FormulaText(const Name: string): string;
procedure SaveLibrary(const FileName: string);
procedure LoadLibrary(const FileName: string);
{ An empty text when the formula is right }
function SyntaxProblem(const Formula: string): string;

implementation

uses SysUtils, FxTypes, FxNumber, FxVars, FxTables, FxCode, FxParser, FxRun, FxArgs, FxStore;

const
  MaxDepth = 20;

type
  TEngine = class
  private
    FVariables: TVariables;
    FTables: TStepTables;
    FStore: TFormulaStore;
    FDepth: Integer;
    function Calculate(const Formula: string): TValue;
    function Resolve(const Name: string): TValue;
  public
    constructor Create;
    destructor Destroy; override;
    function Show(const Formula: string): string;
  end;

var
  Engine: TEngine;

constructor TEngine.Create;
begin
  inherited Create;
  FVariables := TVariables.Create;
  FTables := TStepTables.Create;
  FStore := TFormulaStore.Create;
end;

destructor TEngine.Destroy;
begin
  FStore.Free;
  FTables.Free;
  FVariables.Free;
  inherited Destroy;
end;

function TEngine.Calculate(const Formula: string): TValue;
var
  Code: TCode;
begin
  Code := CompileFormula(Formula, FVariables);
  try
    Result := RunCode(Code, FTables, Resolve);
  finally
    Code.Free;
  end;
end;

{ A name without a value may be another formula. }
function TEngine.Resolve(const Name: string): TValue;
var
  Index: Integer;
begin
  Index := FStore.IndexOf(Name);
  if Index < 0 then
    raise ECellError.Create(NameErrorText);
  if FDepth >= MaxDepth then
    raise ECellError.Create(ReferenceText);
  Inc(FDepth);
  try
    Result := Calculate(FStore.Texts[Index]);
  finally
    Dec(FDepth);
  end;
end;

function TEngine.Show(const Formula: string): string;
var
  Value: TValue;
begin
  try
    Value := Calculate(Formula);
    if Value.Kind = vkText then
      Result := Value.Text
    else
      Result := NumberText(Value.Number);
  except
    on E: ECellError do
      Result := E.Message;
  end;
end;

function Evaluate(const Formula: string): string;
begin
  Result := Engine.Show(Formula);
end;

function EvaluateWith(const Formula: string; const Args: array of const): string;
begin
  AssignArguments(Engine.FVariables, Args);
  Result := Engine.Show(Formula);
end;

procedure SetNumber(const Name: string; Value: Double);
begin
  Engine.FVariables.Need(Name).Value := NumberValue(Value);
end;

procedure SetText(const Name, Value: string);
begin
  Engine.FVariables.Need(Name).Value := TextValue(Value);
end;

procedure ClearVariables;
begin
  Engine.FVariables.UndefineAll;
end;

procedure LoadTables(const FileName: string);
begin
  Engine.FTables.LoadFromFile(FileName);
end;

procedure DefineFormula(const Name, Text: string);
begin
  if SyntaxProblem(Text) <> '' then
    raise ESyntaxError.CreateFmt('Formula %s: %s', [Name, SyntaxProblem(Text)]);
  Engine.FStore.Define(Name, Text);
end;

function RunFormula(const Name: string): string;
begin
  Result := Engine.Show(FormulaText(Name));
end;

function FormulaCount: Integer;
begin
  Result := Engine.FStore.Count;
end;

function FormulaText(const Name: string): string;
var
  Index: Integer;
begin
  Index := Engine.FStore.IndexOf(Name);
  if Index < 0 then
    raise EFormulaError.CreateFmt('There is no formula %s', [Name]);
  Result := Engine.FStore.Texts[Index];
end;

procedure SaveLibrary(const FileName: string);
begin
  Engine.FStore.SaveToFile(FileName);
end;

procedure LoadLibrary(const FileName: string);
begin
  Engine.FStore.LoadFromFile(FileName);
end;

function SyntaxProblem(const Formula: string): string;
begin
  Result := '';
  try
    CompileFormula(Formula, Engine.FVariables).Free;
  except
    on E: ESyntaxError do
      Result := E.Message;
  end;
end;

initialization
  Engine := TEngine.Create;

finalization
  Engine.Free;

end.
