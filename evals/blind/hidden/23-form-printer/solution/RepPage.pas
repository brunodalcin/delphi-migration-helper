unit RepPage;

interface

uses RepTypes;

type
  { A page of characters, written in any order and read line by line }
  TReportPage = class
  private
    FCells: PChar;
    FStyles: array of TLineStyle;
    FRows: Integer;
    FColumns: Integer;
    FUsed: Integer;
    function CellAt(Row, Column: Integer): PChar;
  public
    constructor Create(ARows, AColumns: Integer);
    destructor Destroy; override;
    procedure Clear;
    procedure Write(Row, Column: Integer; const Text: string);
    procedure SetStyle(Row: Integer; Style: TLineStyle);
    function Line(Row: Integer): string;
    function Style(Row: Integer): TLineStyle;
    property Rows: Integer read FRows;
    property Columns: Integer read FColumns;
    property Used: Integer read FUsed;       { last row with something }
  end;

implementation

uses SysUtils;

constructor TReportPage.Create(ARows, AColumns: Integer);
begin
  inherited Create;
  FRows := ARows;
  FColumns := AColumns;
  GetMem(FCells, FRows * FColumns * SizeOf(Char));
  SetLength(FStyles, FRows + 1);
  Clear;
end;

destructor TReportPage.Destroy;
begin
  FreeMem(FCells);
  inherited Destroy;
end;

procedure TReportPage.Clear;
var
  I: Integer;
begin
  for I := 0 to FRows * FColumns - 1 do
    FCells[I] := ' ';
  for I := 0 to High(FStyles) do
    FStyles[I] := lsNormal;
  FUsed := 0;
end;

function TReportPage.CellAt(Row, Column: Integer): PChar;
begin
  Result := FCells + (Row - 1) * FColumns + Column - 1;
end;

procedure TReportPage.Write(Row, Column: Integer; const Text: string);
var
  I: Integer;
begin
  if (Row < 1) or (Row > FRows) then
    raise EReportError.CreateFmt('Row %d is out of the page', [Row]);
  for I := 1 to Length(Text) do
    if (Column + I - 1 >= 1) and (Column + I - 1 <= FColumns) then
      CellAt(Row, Column + I - 1)^ := Text[I];
  if Row > FUsed then
    FUsed := Row;
end;

procedure TReportPage.SetStyle(Row: Integer; Style: TLineStyle);
begin
  FStyles[Row] := Style;
end;

function TReportPage.Style(Row: Integer): TLineStyle;
begin
  Result := FStyles[Row];
end;

function TReportPage.Line(Row: Integer): string;
begin
  SetString(Result, CellAt(Row, 1), FColumns);
  Result := TrimRight(Result);
end;

end.
