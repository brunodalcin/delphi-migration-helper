unit PkDisplay;

interface

const
  DisplayWidth = 20;
  DisplayRows = 2;

type
  { The small display of the pay machine: two rows of 20 characters }
  TDisplay = class
  private
    FCells: array[0..DisplayRows - 1, 0..DisplayWidth - 1] of Char;
    procedure Put(Row, Column: Integer; const Text: string);
  public
    constructor Create;
    procedure Clear;
    procedure ShowLeft(Row: Integer; const Text: string);
    procedure ShowRight(Row: Integer; const Text: string);
    procedure ShowPair(Row: Integer; const Left, Right: string);
    function RowText(Row: Integer): string;
  end;

implementation

uses SysUtils, PkTypes;

constructor TDisplay.Create;
begin
  inherited Create;
  Clear;
end;

procedure TDisplay.Clear;
var
  Row, Column: Integer;
begin
  for Row := 0 to DisplayRows - 1 do
    for Column := 0 to DisplayWidth - 1 do
      FCells[Row, Column] := ' ';
end;

procedure TDisplay.Put(Row, Column: Integer; const Text: string);
var
  I: Integer;
begin
  if (Row < 0) or (Row >= DisplayRows) then
    raise EGarageError.CreateFmt('The display has no row %d', [Row]);
  for I := 1 to Length(Text) do
    if (Column + I - 1 >= 0) and (Column + I - 1 < DisplayWidth) then
      FCells[Row, Column + I - 1] := Text[I];
end;

procedure TDisplay.ShowLeft(Row: Integer; const Text: string);
begin
  Put(Row, 0, Text);
end;

procedure TDisplay.ShowRight(Row: Integer; const Text: string);
begin
  Put(Row, DisplayWidth - Length(Text), Text);
end;

procedure TDisplay.ShowPair(Row: Integer; const Left, Right: string);
begin
  ShowLeft(Row, Copy(Left, 1, DisplayWidth - Length(Right) - 1));
  ShowRight(Row, Right);
end;

function TDisplay.RowText(Row: Integer): string;
begin
  SetString(Result, PChar(@FCells[Row, 0]), DisplayWidth);
end;

end.
