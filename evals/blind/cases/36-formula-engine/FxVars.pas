unit FxVars;

interface

uses Classes, FxTypes;

type
  TVariable = class
  private
    FName: string;
    FValue: TValue;
    FDefined: Boolean;
    procedure SetValue(const Value: TValue);
  public
    procedure Undefine;
    property Name: string read FName;
    property Value: TValue read FValue write SetValue;
    property Defined: Boolean read FDefined;
  end;

  { A variable exists from the first time that a formula or the program names it. }
  TVariables = class
  private
    FItems: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    function Need(const Name: string): TVariable;
    procedure UndefineAll;
  end;

implementation

uses SysUtils;

procedure TVariable.SetValue(const Value: TValue);
begin
  FValue := Value;
  FDefined := True;
end;

procedure TVariable.Undefine;
begin
  FDefined := False;
end;

constructor TVariables.Create;
begin
  inherited Create;
  FItems := TStringList.Create;
  FItems.Sorted := True;
end;

destructor TVariables.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    FItems.Objects[I].Free;
  FItems.Free;
  inherited Destroy;
end;

function TVariables.Need(const Name: string): TVariable;
var
  Index: Integer;
begin
  if FItems.Find(UpperCase(Name), Index) then
  begin
    Result := TVariable(FItems.Objects[Index]);
    Exit;
  end;
  Result := TVariable.Create;
  Result.FName := UpperCase(Name);
  FItems.AddObject(Result.FName, Result);
end;

procedure TVariables.UndefineAll;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TVariable(FItems.Objects[I]).Undefine;
end;

end.
