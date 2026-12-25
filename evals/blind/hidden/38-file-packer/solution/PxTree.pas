unit PxTree;

interface

type
  PNode = ^TNode;
  TNode = record
    Weight: Integer;
    Symbol: Integer;        { -1 when the node has children }
    Left: PNode;
    Right: PNode;
  end;

  TWeights = array[Byte] of Integer;

  { The tree for a set of weights. All nodes are in one block of memory. }
  TCodeTree = class
  private
    FBlock: Pointer;
    FCount: Integer;
    FRoot: PNode;
    function NodeAt(Index: Integer): PNode;
    function AddNode(Weight, Symbol: Integer): PNode;
    function TakeLightest(var Used: array of Boolean): PNode;
    procedure Build;
  public
    constructor Create(const Weights: TWeights);
    destructor Destroy; override;
    { The way from the root to a symbol: 0 is left and 1 is right. }
    function PathOf(Symbol: Integer): string;
    property Root: PNode read FRoot;
  end;

implementation

uses SysUtils, PxTypes;

const
  MaxNodes = 511;
  NodeSize = SizeOf(TNode);

constructor TCodeTree.Create(const Weights: TWeights);
var
  I: Integer;
begin
  inherited Create;
  GetMem(FBlock, MaxNodes * NodeSize);
  for I := 0 to 255 do
    if Weights[I] > 0 then
      AddNode(Weights[I], I);
  if FCount = 0 then
    raise EPackError.Create('There is nothing to pack');
  Build;
end;

destructor TCodeTree.Destroy;
begin
  FreeMem(FBlock);
  inherited Destroy;
end;

function TCodeTree.NodeAt(Index: Integer): PNode;
begin
  Result := @PByteArray(FBlock)^[Index * NodeSize];
end;

function TCodeTree.AddNode(Weight, Symbol: Integer): PNode;
begin
  if FCount = MaxNodes then
    raise EPackError.Create('The tree is full');
  Result := NodeAt(FCount);
  Result^.Left := nil;
  Result^.Right := nil;
  Result^.Weight := Weight;
  Result^.Symbol := Symbol;
  Inc(FCount);
end;

{ Of nodes with the same weight the oldest one is taken. }
function TCodeTree.TakeLightest(var Used: array of Boolean): PNode;
var
  I, Best: Integer;
begin
  Best := -1;
  for I := 0 to FCount - 1 do
    if not Used[I] and ((Best < 0) or (NodeAt(I)^.Weight < NodeAt(Best)^.Weight)) then
      Best := I;
  if Best < 0 then
    raise EPackError.Create('The tree is damaged');
  Used[Best] := True;
  Result := NodeAt(Best);
end;

procedure TCodeTree.Build;
var
  Used: array[0..MaxNodes - 1] of Boolean;
  Left, Right, Parent: PNode;
  I, Leaves: Integer;
begin
  FillChar(Used, SizeOf(Used), 0);
  Leaves := FCount;
  FRoot := NodeAt(0);
  for I := 1 to Leaves - 1 do
  begin
    Left := TakeLightest(Used);
    Right := TakeLightest(Used);
    Parent := AddNode(Left^.Weight + Right^.Weight, -1);
    Parent^.Left := Left;
    Parent^.Right := Right;
    FRoot := Parent;
  end;
end;

function FindPath(Node: PNode; Symbol: Integer; const Path: string; var Found: string): Boolean;
begin
  if Node^.Left = nil then
  begin
    Result := Node^.Symbol = Symbol;
    if Result then
      Found := Path;
  end
  else
    Result := FindPath(Node^.Left, Symbol, Path + '0', Found) or
      FindPath(Node^.Right, Symbol, Path + '1', Found);
end;

{ A tree with a single leaf still needs one bit for each symbol. }
function TCodeTree.PathOf(Symbol: Integer): string;
begin
  Result := '';
  if not FindPath(FRoot, Symbol, '', Result) then
    raise EPackError.CreateFmt('Symbol %d is not in the tree', [Symbol]);
  if Result = '' then
    Result := '0';
end;

end.
