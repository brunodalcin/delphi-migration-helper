unit PhDrugs;

interface

uses Classes, PhTypes;

type
  TDrugTable = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TDrug;
    function FindPlace(Code: Integer; var Place: Integer): Boolean;
    procedure AddLine(Line: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure LoadFromFile(const FileName: string);
    function Find(Code: Integer): TDrug;
    function Get(Code: Integer): TDrug;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TDrug read GetItem; default;
  end;

implementation

uses SysUtils, PhText, PhMoney;

constructor TDrugTable.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TDrugTable.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TDrugTable.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TDrug(FItems[I]).Free;
  FItems.Clear;
end;

function TDrugTable.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TDrugTable.GetItem(Index: Integer): TDrug;
begin
  Result := TDrug(FItems[Index]);
end;

{ The table is always in the order of the codes }
function TDrugTable.FindPlace(Code: Integer; var Place: Integer): Boolean;
var
  Low, High, Middle: Integer;
begin
  Result := False;
  Low := 0;
  High := FItems.Count - 1;
  while Low <= High do
  begin
    Middle := (Low + High) div 2;
    if Items[Middle].Code = Code then
    begin
      Place := Middle;
      Result := True;
      Exit;
    end;
    if Items[Middle].Code < Code then
      Low := Middle + 1
    else
      High := Middle - 1;
  end;
  Place := Low;
end;

procedure TDrugTable.AddLine(Line: string);
var
  Drug: TDrug;
  Letter: string;
  Place: Integer;
begin
  Drug := TDrug.Create;
  try
    Drug.Code := StrToIntDef(NextField(Line, ';'), 0);
    if Drug.Code <= 0 then
      raise EPharmacyError.Create('Drug without a code');
    Drug.Name := NextField(Line, ';');
    Drug.Form := NextField(Line, ';');
    Drug.Price := ParseMoney(NextField(Line, ';'));
    Letter := NextField(Line, ';');
    if Letter = '' then
      Letter := 'F';
    Drug.DrugClass := DrugClassOf(Letter[1]);
    Drug.Substance := AnsiLowerCase(NextField(Line, ';'));
    if FindPlace(Drug.Code, Place) then
      raise EPharmacyError.CreateFmt('Drug %d is there twice', [Drug.Code]);
    FItems.Insert(Place, Drug);
  except
    Drug.Free;
    raise;
  end;
end;

procedure TDrugTable.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  I: Integer;
begin
  Clear;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
      if (Trim(Lines[I]) <> '') and (Lines[I][1] <> '#') then
        AddLine(Lines[I]);
  finally
    Lines.Free;
  end;
end;

function TDrugTable.Find(Code: Integer): TDrug;
var
  Place: Integer;
begin
  Result := nil;
  if FindPlace(Code, Place) then
    Result := Items[Place];
end;

function TDrugTable.Get(Code: Integer): TDrug;
begin
  Result := Find(Code);
  if Result = nil then
    raise EPharmacyError.CreateFmt('There is no drug %d', [Code]);
end;

end.
