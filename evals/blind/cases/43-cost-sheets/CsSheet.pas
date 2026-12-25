unit CsSheet;

interface

uses Classes, CsTypes, CsNodes;

type
  TCellKind = (ckEmpty, ckText, ckNumber, ckFormula);
  TCellState = (csOld, csBusy, csDone);

  TCell = class
  private
    FUsers: array of Integer;
    procedure AddUser(Cell: TCell);
    procedure RemoveUser(Cell: TCell);
    procedure SpoilUsers;
  public
    Col, Row: Integer;
    Text: string;
    Kind: TCellKind;
    State: TCellState;
    Number: Double;
    Error: TCellError;
    Node: TNode;
    destructor Destroy; override;
  end;

  TSheet = class(TValueSource)
  private
    FCells: TList;
    FNames: TStringList;
    FCalculated: Integer;
    function Need(Col, Row: Integer): TCell;
    procedure Link(Cell: TCell; Join: Boolean);
    procedure Calculate(Cell: TCell);
    function GetCount: Integer;
    function GetCell(Index: Integer): TCell;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Find(Col, Row: Integer): TCell;
    procedure SetText(Col, Row: Integer; const Text: string);
    procedure SetNumber(Col, Row: Integer; Value: Double);
    procedure DefineName(const Name: string; Value: Double);
    procedure Refresh(Cell: TCell);
    function CellNumber(Col, Row: Integer): Double; override;
    function CellIsNumber(Col, Row: Integer): Boolean; override;
    function NamedNumber(const Name: string): Double; override;
    { Number of formulas that were calculated since the start }
    property Calculated: Integer read FCalculated;
    property Count: Integer read GetCount;
    property Cells[Index: Integer]: TCell read GetCell; default;
  end;

implementation

uses SysUtils, CsParser, CsEval;

destructor TCell.Destroy;
begin
  Node.Free;
  inherited Destroy;
end;

{ The cells whose formulas use this one }
procedure TCell.AddUser(Cell: TCell);
begin
  SetLength(FUsers, Length(FUsers) + 1);
  FUsers[High(FUsers)] := Integer(Cell);
end;

procedure TCell.RemoveUser(Cell: TCell);
var
  I, Last: Integer;
begin
  Last := High(FUsers);
  for I := Last downto 0 do
    if FUsers[I] = Integer(Cell) then
    begin
      FUsers[I] := FUsers[Last];
      SetLength(FUsers, Last);
      Break;
    end;
end;

procedure TCell.SpoilUsers;
var
  I: Integer;
begin
  for I := 0 to High(FUsers) do
    with TCell(FUsers[I]) do
      if State <> csOld then
      begin
        State := csOld;
        SpoilUsers;
      end;
end;

constructor TSheet.Create;
begin
  inherited Create;
  FCells := TList.Create;
  FNames := TStringList.Create;
end;

destructor TSheet.Destroy;
begin
  Clear;
  FNames.Free;
  FCells.Free;
  inherited Destroy;
end;

procedure TSheet.Clear;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    Cells[I].Free;
  FCells.Clear;
end;

function TSheet.GetCount: Integer;
begin
  Result := FCells.Count;
end;

function TSheet.GetCell(Index: Integer): TCell;
begin
  Result := TCell(FCells[Index]);
end;

function TSheet.Find(Col, Row: Integer): TCell;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if (Cells[I].Row = Row) and (Cells[I].Col = Col) then
    begin
      Result := Cells[I];
      Exit;
    end;
end;

{ The list is in the order of the rows, and in a row in the order of the columns }
function TSheet.Need(Col, Row: Integer): TCell;
var
  Place: Integer;
begin
  Result := Find(Col, Row);
  if Result <> nil then
    Exit;
  Result := TCell.Create;
  Result.Col := Col;
  Result.Row := Row;
  Place := Count;
  while (Place > 0) and ((Cells[Place - 1].Row > Row) or
    ((Cells[Place - 1].Row = Row) and (Cells[Place - 1].Col > Col))) do
    Dec(Place);
  FCells.Insert(Place, Result);
end;

procedure TSheet.Link(Cell: TCell; Join: Boolean);
var
  Refs: TStringList;
  I, Col, Row: Integer;
begin
  if Cell.Node = nil then
    Exit;
  Refs := TStringList.Create;
  try
    Cell.Node.ListRefs(Refs);
    for I := 0 to Refs.Count - 1 do
    begin
      ParseRef(Refs[I], Col, Row);
      if Join then
        Need(Col, Row).AddUser(Cell)
      else
        Need(Col, Row).RemoveUser(Cell);
    end;
  finally
    Refs.Free;
  end;
end;

procedure TSheet.SetText(Col, Row: Integer; const Text: string);
var
  Cell: TCell;
  Error: Integer;
begin
  Cell := Need(Col, Row);
  Link(Cell, False);
  FreeAndNil(Cell.Node);
  Cell.Text := Text;
  Cell.Error := ceNone;
  Cell.Number := 0;
  Cell.State := csDone;
  if Text = '' then
    Cell.Kind := ckEmpty
  else if Text[1] = '=' then
  begin
    Cell.Kind := ckFormula;
    try
      Cell.Node := ParseFormula(Copy(Text, 2, MaxInt));
      Cell.State := csOld;
    except
      on E: ECellError do
        Cell.Error := E.Code;
    end;
    Link(Cell, True);
  end
  else
  begin
    Cell.Kind := ckNumber;
    Val(Text, Cell.Number, Error);
    if Error <> 0 then
    begin
      Cell.Kind := ckText;
      Cell.Number := 0;
    end;
  end;
  Cell.SpoilUsers;
end;

procedure TSheet.SetNumber(Col, Row: Integer; Value: Double);
var
  S: string;
begin
  Str(Value: 0: 6, S);
  while S[Length(S)] = '0' do
    SetLength(S, Length(S) - 1);
  if S[Length(S)] = '.' then
    SetLength(S, Length(S) - 1);
  SetText(Col, Row, S);
end;

procedure TSheet.DefineName(const Name: string; Value: Double);
var
  Index, I: Integer;
  Upper: string;
  S: string;
begin
  Upper := AnsiUpperCase(Name);
  Str(Value, S);
  Index := FNames.IndexOfName(Upper);
  if Index < 0 then
    FNames.Add(Upper + '=' + S)
  else
    FNames[Index] := Upper + '=' + S;
  for I := 0 to Count - 1 do
    if Cells[I].Node <> nil then
      Cells[I].State := csOld;
end;

procedure TSheet.Calculate(Cell: TCell);
begin
  Cell.State := csBusy;
  Cell.Number := Evaluate(Cell.Node, Self, Cell.Error);
  Cell.State := csDone;
  Inc(FCalculated);
end;

procedure TSheet.Refresh(Cell: TCell);
begin
  if Cell.State = csOld then
    Calculate(Cell);
end;

function TSheet.CellNumber(Col, Row: Integer): Double;
var
  Cell: TCell;
begin
  Result := 0;
  Cell := Find(Col, Row);
  if Cell = nil then
    Exit;
  if Cell.State = csBusy then
    raise ECellError.Create(ceCycle);
  Refresh(Cell);
  if Cell.Error <> ceNone then
    raise ECellError.Create(Cell.Error);
  if Cell.Kind = ckText then
    raise ECellError.Create(ceValue);
  Result := Cell.Number;
end;

function TSheet.CellIsNumber(Col, Row: Integer): Boolean;
var
  Cell: TCell;
begin
  Cell := Find(Col, Row);
  Result := (Cell <> nil) and (Cell.Kind in [ckNumber, ckFormula]);
end;

function TSheet.NamedNumber(const Name: string): Double;
var
  Index, Error: Integer;
begin
  Index := FNames.IndexOfName(Name);
  if Index < 0 then
    raise ECellError.Create(ceName);
  Val(Trim(Copy(FNames[Index], Length(Name) + 2, MaxInt)), Result, Error);
end;

end.
