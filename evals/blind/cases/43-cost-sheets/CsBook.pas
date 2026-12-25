unit CsBook;

interface

procedure NewSheet(const Title: string);
procedure CloseSheet;
{ Column is a letter }
procedure DefineColumn(const Column, Caption: string; Width, Decimals: Integer);
procedure DefineName(const Name: string; Value: Double);
procedure Enter(const Cell, Text: string);
function TextOf(const Cell: string): string;
function NumberOf(const Cell: string): Double;
function SourceOf(const Cell: string): string;
function ErrorCount: Integer;
function CalculationCount: Integer;
function Report: string;
procedure SaveToFile(const FileName: string);
procedure LoadFromFile(const FileName: string);
function ImportWk1(const FileName: string): Integer;

implementation

uses SysUtils, CsTypes, CsSheet, CsColumns, CsPrint, CsSheetFile, CsLotus;

var
  SheetTitle: string;
  Sheet: TSheet;
  Columns: TColumns;

procedure NeedSheet;
begin
  if Sheet = nil then
    raise ESheetError.Create('No sheet is open');
end;

procedure CloseSheet;
begin
  FreeAndNil(Sheet);
  FreeAndNil(Columns);
end;

procedure NewSheet(const Title: string);
begin
  CloseSheet;
  SheetTitle := Title;
  Sheet := TSheet.Create;
  Columns := TColumns.Create;
end;

procedure DefineColumn(const Column, Caption: string; Width, Decimals: Integer);
var
  Col, Row: Integer;
begin
  NeedSheet;
  NeedRef(Column + '1', Col, Row);
  Columns.Define(Col, Caption, Width, Decimals);
end;

procedure DefineName(const Name: string; Value: Double);
begin
  NeedSheet;
  Sheet.DefineName(Name, Value);
end;

procedure Enter(const Cell, Text: string);
var
  Col, Row: Integer;
begin
  NeedSheet;
  NeedRef(Cell, Col, Row);
  Sheet.SetText(Col, Row, Text);
end;

function TextOf(const Cell: string): string;
var
  Col, Row: Integer;
begin
  NeedSheet;
  NeedRef(Cell, Col, Row);
  Result := CellText(Sheet, Columns, Col, Row);
end;

function NumberOf(const Cell: string): Double;
var
  Col, Row: Integer;
begin
  NeedSheet;
  NeedRef(Cell, Col, Row);
  Result := Sheet.CellNumber(Col, Row);
end;

function SourceOf(const Cell: string): string;
var
  Col, Row: Integer;
begin
  NeedSheet;
  NeedRef(Cell, Col, Row);
  Result := '';
  if Sheet.Find(Col, Row) <> nil then
    Result := Sheet.Find(Col, Row).Text;
end;

function ErrorCount: Integer;
var
  I: Integer;
begin
  NeedSheet;
  Result := 0;
  for I := 0 to Sheet.Count - 1 do
  begin
    Sheet.Refresh(Sheet[I]);
    if Sheet[I].Error <> ceNone then
      Inc(Result);
  end;
end;

function CalculationCount: Integer;
begin
  NeedSheet;
  Result := Sheet.Calculated;
end;

function Report: string;
begin
  NeedSheet;
  Result := SheetReport(Sheet, Columns, SheetTitle);
end;

procedure SaveToFile(const FileName: string);
begin
  NeedSheet;
  SaveSheet(FileName, Sheet, Columns);
end;

procedure LoadFromFile(const FileName: string);
begin
  NeedSheet;
  LoadSheet(FileName, Sheet, Columns);
end;

function ImportWk1(const FileName: string): Integer;
begin
  NeedSheet;
  Result := ImportLotus(FileName, Sheet);
end;

initialization

finalization
  CloseSheet;

end.
