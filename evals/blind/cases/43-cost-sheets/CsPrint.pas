unit CsPrint;

interface

uses CsSheet, CsColumns;

function CellText(Sheet: TSheet; Columns: TColumns; Col, Row: Integer): string;
function SheetReport(Sheet: TSheet; Columns: TColumns; const Title: string): string;

implementation

uses SysUtils, CsTypes;

function CellText(Sheet: TSheet; Columns: TColumns; Col, Row: Integer): string;
var
  Cell: TCell;
begin
  Result := '';
  Cell := Sheet.Find(Col, Row);
  if Cell = nil then
    Exit;
  Sheet.Refresh(Cell);
  if Cell.Error <> ceNone then
    Result := ErrorTexts[Cell.Error]
  else if Cell.Kind = ckText then
    Result := Cell.Text
  else if Cell.Kind <> ckEmpty then
    Result := Columns.NumberText(Col, Cell.Number);
end;

{ Numbers that do not fit become signs, texts are cut }
function Fitted(const S: string; Width: Integer; IsText: Boolean): string;
begin
  if IsText then
    Result := Copy(S, 1, Width) + StringOfChar(' ', Width - Length(S))
  else if Length(S) > Width then
    Result := StringOfChar('#', Width)
  else
    Result := StringOfChar(' ', Width - Length(S)) + S;
end;

function SheetReport(Sheet: TSheet; Columns: TColumns; const Title: string): string;
var
  C, R, LastRow: Integer;
  Line: string;
  Cell: TCell;
begin
  LastRow := -1;
  if Sheet.Count > 0 then
    LastRow := Sheet[Sheet.Count - 1].Row;
  Result := Title + #13#10;
  Line := '    ';
  for C := 0 to Columns.LastUsed do
    Line := Line + ' ' + Fitted(Columns[C].Caption, Columns[C].Width, True);
  Result := Result + TrimRight(Line) + #13#10;
  for R := 0 to LastRow do
  begin
    Line := Fitted(IntToStr(R + 1), 4, False);
    for C := 0 to Columns.LastUsed do
    begin
      Cell := Sheet.Find(C, R);
      Line := Line + ' ' + Fitted(CellText(Sheet, Columns, C, R), Columns[C].Width,
        (Cell = nil) or (Cell.Kind = ckText));
    end;
    Result := Result + TrimRight(Line) + #13#10;
  end;
end;

end.
