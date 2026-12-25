unit FxTables;

interface

uses Classes;

type
  { Tables of steps, such as the price for each quantity: LOOKUP("PRICE", 25) }
  TStepTables = class
  private
    FRows: TList;
    procedure Clear;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Find(const Table: string; From: Double; var Value: Double): Boolean;
  end;

implementation

uses SysUtils, FxTypes, FxNumber;

type
  TStepRow = class
    Table: string;
    From: Double;
    Value: Double;
  end;

constructor TStepTables.Create;
begin
  inherited Create;
  FRows := TList.Create;
end;

destructor TStepTables.Destroy;
begin
  Clear;
  FRows.Free;
  inherited Destroy;
end;

procedure TStepTables.Clear;
var
  I: Integer;
begin
  for I := 0 to FRows.Count - 1 do
    TStepRow(FRows[I]).Free;
  FRows.Clear;
end;

{ table;from;value }
procedure TStepTables.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line: string;
  Row: TStepRow;
  I, P: Integer;
begin
  Clear;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      if Line = '' then
        Continue;
      Row := TStepRow.Create;
      FRows.Add(Row);
      P := Pos(';', Line);
      Row.Table := UpperCase(Copy(Line, 1, P - 1));
      Delete(Line, 1, P);
      P := Pos(';', Line);
      if (P = 0) or not ParseNumber(Copy(Line, 1, P - 1), Row.From) or
        not ParseNumber(Copy(Line, P + 1, Length(Line)), Row.Value) then
        raise EFormulaError.CreateFmt('Line %d of the tables is wrong', [I + 1]);
    end;
  finally
    Lines.Free;
  end;
end;

{ Takes the highest step that is not above the number. }
function TStepTables.Find(const Table: string; From: Double; var Value: Double): Boolean;
var
  I: Integer;
  Row, Best: TStepRow;
begin
  Best := nil;
  for I := 0 to FRows.Count - 1 do
  begin
    Row := TStepRow(FRows[I]);
    if (Row.Table = UpperCase(Table)) and (Row.From <= From) and
      ((Best = nil) or (Row.From > Best.From)) then
      Best := Row;
  end;
  Result := Best <> nil;
  if Result then
    Value := Best.Value;
end;

end.
