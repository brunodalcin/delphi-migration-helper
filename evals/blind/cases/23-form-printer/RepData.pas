unit RepData;

interface

uses Classes, RepTypes;

type
  TRow = class
  private
    FValues: array of Variant;
  public
    function Value(Index: Integer): Variant;
  end;

  { Rows of a text file. The first line has the fields: NAME:kind;NAME:kind... }
  TReportData = class
  private
    FFields: TStringList;
    FRows: TList;
    function GetRow(Index: Integer): TRow;
    function GetRowCount: Integer;
    procedure ReadFields(const Line: string);
    procedure ReadRow(const Line: string; Number: Integer);
    function KindOf(Index: Integer): TFieldKind;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure LoadFromFile(const FileName: string);
    function FieldIndex(const Name: string): Integer;
    function SumOf(Rows: TList; Field: Integer): Double;
    property RowCount: Integer read GetRowCount;
    property Rows[Index: Integer]: TRow read GetRow;
    property AllRows: TList read FRows;
  end;

procedure SplitLine(const Line: string; Separator: Char; Parts: TStrings);

implementation

uses SysUtils, Variants, RepFormat, RepValues;

procedure SplitLine(const Line: string; Separator: Char; Parts: TStrings);
var
  Start, I: Integer;
begin
  Parts.Clear;
  Start := 1;
  for I := 1 to Length(Line) do
    if Line[I] = Separator then
    begin
      Parts.Add(Trim(Copy(Line, Start, I - Start)));
      Start := I + 1;
    end;
  Parts.Add(Trim(Copy(Line, Start, MaxInt)));
end;

function TRow.Value(Index: Integer): Variant;
begin
  Result := FValues[Index];
end;

constructor TReportData.Create;
begin
  inherited Create;
  FFields := TStringList.Create;
  FRows := TList.Create;
end;

destructor TReportData.Destroy;
begin
  Clear;
  FRows.Free;
  FFields.Free;
  inherited Destroy;
end;

procedure TReportData.Clear;
var
  I: Integer;
begin
  for I := 0 to FRows.Count - 1 do
    TRow(FRows[I]).Free;
  FRows.Clear;
  FFields.Clear;
end;

function TReportData.GetRow(Index: Integer): TRow;
begin
  Result := TRow(FRows[Index]);
end;

function TReportData.GetRowCount: Integer;
begin
  Result := FRows.Count;
end;

function TReportData.KindOf(Index: Integer): TFieldKind;
begin
  Result := TFieldKind(Integer(FFields.Objects[Index]));
end;

procedure TReportData.ReadFields(const Line: string);
var
  Parts: TStringList;
  I, P: Integer;
  Kind, Found: TFieldKind;
  Known: Boolean;
begin
  Parts := TStringList.Create;
  try
    SplitLine(Line, ';', Parts);
    for I := 0 to Parts.Count - 1 do
    begin
      P := Pos(':', Parts[I]);
      Known := False;
      Found := fkText;
      for Kind := Low(TFieldKind) to High(TFieldKind) do
        if (P > 0) and (Copy(Parts[I], P + 1, MaxInt) = FieldLetters[Kind]) then
        begin
          Found := Kind;
          Known := True;
        end;
      if not Known then
        raise EReportError.CreateFmt('Field "%s" has no valid kind', [Parts[I]]);
      FFields.AddObject(UpperCase(Copy(Parts[I], 1, P - 1)), TObject(Ord(Found)));
    end;
  finally
    Parts.Free;
  end;
end;

procedure TReportData.ReadRow(const Line: string; Number: Integer);
var
  Parts: TStringList;
  Row: TRow;
  I: Integer;
begin
  Parts := TStringList.Create;
  try
    SplitLine(Line, ';', Parts);
    if Parts.Count <> FFields.Count then
      raise EReportError.CreateFmt('Line %d: %d fields expected', [Number, FFields.Count]);
    Row := TRow.Create;
    FRows.Add(Row);
    SetLength(Row.FValues, FFields.Count);
    for I := 0 to Parts.Count - 1 do
      if (Parts[I] = '') and (KindOf(I) <> fkText) then
        Row.FValues[I] := Null
      else
        case KindOf(I) of
          fkText: Row.FValues[I] := Parts[I];
          fkInteger: Row.FValues[I] := StrToInt(Parts[I]);
          fkNumber: Row.FValues[I] := ParseNumber(Parts[I]);
          fkDate: Row.FValues[I] := VarFromDateTime(ParseDate(Parts[I]));
        end;
  finally
    Parts.Free;
  end;
end;

procedure TReportData.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  I: Integer;
begin
  Clear;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    if Lines.Count = 0 then
      raise EReportError.Create('The data file is empty');
    ReadFields(Lines[0]);
    for I := 1 to Lines.Count - 1 do
      if Trim(Lines[I]) <> '' then
        ReadRow(Lines[I], I + 1);
  finally
    Lines.Free;
  end;
end;

function TReportData.FieldIndex(const Name: string): Integer;
begin
  Result := FFields.IndexOf(Name);
end;

function TReportData.SumOf(Rows: TList; Field: Integer): Double;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Rows.Count - 1 do
    Result := Result + ValueToNumber(TRow(Rows[I]).Value(Field));
end;

end.
