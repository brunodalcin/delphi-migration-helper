unit CallPrefix;

interface

uses CallTypes;

type
  PPrefixNode = ^TPrefixNode;
  TPrefixNode = record
    Next: array[0..9] of PPrefixNode;
    Name: string;
    Kind: TCallKind;
    IsEnd: Boolean;
  end;

  { Finds the longest prefix of a number }
  TPrefixTree = class
  private
    FRoot: PPrefixNode;
    FCount: Integer;
    function NewNode: PPrefixNode;
    procedure FreeNode(Node: PPrefixNode);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Add(const Prefix, Name: string; Kind: TCallKind);
    function Find(const Number: string; var Name: string; var Kind: TCallKind): Boolean;
    property Count: Integer read FCount;
  end;

implementation

uses SysUtils;

constructor TPrefixTree.Create;
begin
  inherited Create;
  FRoot := NewNode;
end;

destructor TPrefixTree.Destroy;
begin
  FreeNode(FRoot);
  inherited Destroy;
end;

function TPrefixTree.NewNode: PPrefixNode;
var
  I: Integer;
begin
  New(Result);
  for I := 0 to 9 do
    Result^.Next[I] := nil;
  Result^.IsEnd := False;
end;

procedure TPrefixTree.FreeNode(Node: PPrefixNode);
var
  I: Integer;
begin
  if Node = nil then
    Exit;
  for I := 0 to 9 do
    FreeNode(Node^.Next[I]);
  Dispose(Node);
end;

procedure TPrefixTree.Clear;
begin
  FreeNode(FRoot);
  FRoot := NewNode;
  FCount := 0;
end;

procedure TPrefixTree.Add(const Prefix, Name: string; Kind: TCallKind);
var
  Node: PPrefixNode;
  I, Digit: Integer;
begin
  Node := FRoot;
  for I := 1 to Length(Prefix) do
  begin
    Digit := Ord(Prefix[I]) - Ord('0');
    if (Digit < 0) or (Digit > 9) then
      raise ECallError.CreateFmt('Prefix "%s" must have only digits', [Prefix]);
    if Node^.Next[Digit] = nil then
      Node^.Next[Digit] := NewNode;
    Node := Node^.Next[Digit];
  end;
  if Node^.IsEnd then
    raise ECallError.CreateFmt('Prefix %s used twice', [Prefix]);
  Node^.IsEnd := True;
  Node^.Name := Name;
  Node^.Kind := Kind;
  Inc(FCount);
end;

function TPrefixTree.Find(const Number: string; var Name: string; var Kind: TCallKind): Boolean;
var
  Node: PPrefixNode;
  I, Digit: Integer;
begin
  Result := False;
  Node := FRoot;
  for I := 1 to Length(Number) do
  begin
    Digit := Ord(Number[I]) - Ord('0');
    if (Digit < 0) or (Digit > 9) or (Node^.Next[Digit] = nil) then
      Exit;
    Node := Node^.Next[Digit];
    if Node^.IsEnd then
    begin
      Result := True;
      Name := Node^.Name;
      Kind := Node^.Kind;
    end;
  end;
end;

end.
