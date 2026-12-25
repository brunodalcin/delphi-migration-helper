unit CsNodes;

interface

uses Classes;

type
  { Where the formulas get the values of the other cells }
  TValueSource = class
  public
    function CellNumber(Col, Row: Integer): Double; virtual; abstract;
    function CellIsNumber(Col, Row: Integer): Boolean; virtual; abstract;
    function NamedNumber(const Name: string): Double; virtual; abstract;
  end;

  TNode = class
  private
    FParts: TList;
    function GetCount: Integer;
    function GetPart(Index: Integer): TNode;
  public
    destructor Destroy; override;
    procedure Add(Part: TNode);
    function Value(Source: TValueSource): Double; virtual;
    procedure ListRefs(Refs: TStrings); virtual;
    property Count: Integer read GetCount;
    property Parts[Index: Integer]: TNode read GetPart; default;
  end;

  TNumberNode = class(TNode)
  private
    FNumber: Double;
  public
    constructor Create(ANumber: Double);
    function Value(Source: TValueSource): Double; override;
  end;

  TNameNode = class(TNode)
  private
    FName: string;
  public
    constructor Create(const AName: string);
    function Value(Source: TValueSource): Double; override;
  end;

  TCellNode = class(TNode)
  private
    FCol, FRow: Integer;
  public
    constructor Create(ACol, ARow: Integer);
    function Value(Source: TValueSource): Double; override;
    procedure ListRefs(Refs: TStrings); override;
    property Col: Integer read FCol;
    property Row: Integer read FRow;
  end;

  TRangeNode = class(TNode)
  public
    Left, Top, Right, Bottom: Integer;
    constructor Create(First, Last: TCellNode);
    procedure ListRefs(Refs: TStrings); override;
  end;

  TOperatorNode = class(TNode)
  private
    FSymbol: string;
  public
    constructor Create(const Symbol: string; A, B: TNode);
    function Value(Source: TValueSource): Double; override;
  end;

  TFunctionNode = class(TNode)
  private
    FName: string;
  public
    constructor Create(const AName: string);
    function Value(Source: TValueSource): Double; override;
  end;

implementation

uses SysUtils, Math, CsTypes, CsFuncs;

destructor TNode.Destroy;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    Parts[I].Free;
  FParts.Free;
  inherited Destroy;
end;

procedure TNode.Add(Part: TNode);
begin
  if FParts = nil then
    FParts := TList.Create;
  FParts.Add(Part);
end;

function TNode.GetCount: Integer;
begin
  Result := 0;
  if FParts <> nil then
    Result := FParts.Count;
end;

function TNode.GetPart(Index: Integer): TNode;
begin
  Result := TNode(FParts[Index]);
end;

function TNode.Value(Source: TValueSource): Double;
begin
  raise ECellError.Create(ceValue);
end;

procedure TNode.ListRefs(Refs: TStrings);
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    Parts[I].ListRefs(Refs);
end;

constructor TNumberNode.Create(ANumber: Double);
begin
  inherited Create;
  FNumber := ANumber;
end;

function TNumberNode.Value(Source: TValueSource): Double;
begin
  Result := FNumber;
end;

constructor TNameNode.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
end;

function TNameNode.Value(Source: TValueSource): Double;
begin
  Result := Source.NamedNumber(FName);
end;

constructor TCellNode.Create(ACol, ARow: Integer);
begin
  inherited Create;
  FCol := ACol;
  FRow := ARow;
end;

function TCellNode.Value(Source: TValueSource): Double;
begin
  Result := Source.CellNumber(FCol, FRow);
end;

procedure TCellNode.ListRefs(Refs: TStrings);
begin
  Refs.Add(RefName(FCol, FRow));
end;

constructor TRangeNode.Create(First, Last: TCellNode);
begin
  inherited Create;
  Left := Min(First.Col, Last.Col);
  Right := Max(First.Col, Last.Col);
  Top := Min(First.Row, Last.Row);
  Bottom := Max(First.Row, Last.Row);
end;

procedure TRangeNode.ListRefs(Refs: TStrings);
var
  C, R: Integer;
begin
  for R := Top to Bottom do
    for C := Left to Right do
      Refs.Add(RefName(C, R));
end;

constructor TOperatorNode.Create(const Symbol: string; A, B: TNode);
begin
  inherited Create;
  FSymbol := Symbol;
  Add(A);
  Add(B);
end;

function TOperatorNode.Value(Source: TValueSource): Double;
var
  A, B: Double;
begin
  A := Parts[0].Value(Source);
  B := Parts[1].Value(Source);
  case FSymbol[1] of
    '+': Result := A + B;
    '-': Result := A - B;
    '*': Result := A * B;
    '/': Result := A / B;
    '^': Result := Power(A, B);
    '=': Result := Ord(A = B);
    '<':
      if FSymbol = '<=' then
        Result := Ord(A <= B)
      else if FSymbol = '<>' then
        Result := Ord(A <> B)
      else
        Result := Ord(A < B);
  else
    if FSymbol = '>=' then
      Result := Ord(A >= B)
    else
      Result := Ord(A > B);
  end;
end;

constructor TFunctionNode.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
end;

function TFunctionNode.Value(Source: TValueSource): Double;
var
  Numbers: TNumberList;
  I, C, R: Integer;
  Range: TRangeNode;
begin
  if (FName = 'IF') and (Count = 3) then
  begin
    if Parts[0].Value(Source) <> 0 then
      Result := Parts[1].Value(Source)
    else
      Result := Parts[2].Value(Source);
    Exit;
  end;
  Numbers := nil;
  for I := 0 to Count - 1 do
    if Parts[I] is TRangeNode then
    begin
      Range := TRangeNode(Parts[I]);
      for R := Range.Top to Range.Bottom do
        for C := Range.Left to Range.Right do
          if Source.CellIsNumber(C, R) then
            AddNumber(Numbers, Source.CellNumber(C, R));
    end
    else
      AddNumber(Numbers, Parts[I].Value(Source));
  Result := CallFunction(FName, Numbers);
end;

end.
