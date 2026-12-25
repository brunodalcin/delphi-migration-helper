unit CsColumns;

interface

uses CsTypes;

type
  TColumn = record
    Caption: array[0..15] of Char;
    Width: Integer;
    Decimals: Integer;
  end;

  TColumns = class
  private
    FItems: array[0..ColumnCount - 1] of TColumn;
    function GetColumn(Index: Integer): TColumn;
  public
    constructor Create;
    procedure Reset;
    procedure Define(Index: Integer; const Caption: string; Width, Decimals: Integer);
    function LastUsed: Integer;
    function NumberText(Index: Integer; Value: Double): string;
    property Items[Index: Integer]: TColumn read GetColumn; default;
  end;

implementation

uses SysUtils;

const
  UsualWidth = 10;
  UsualDecimals = 2;

constructor TColumns.Create;
begin
  inherited Create;
  Reset;
end;

procedure TColumns.Reset;
var
  I: Integer;
begin
  for I := 0 to ColumnCount - 1 do
    Define(I, '', UsualWidth, UsualDecimals);
end;

function TColumns.GetColumn(Index: Integer): TColumn;
begin
  Result := FItems[Index];
end;

{ A long caption is cut }
procedure TColumns.Define(Index: Integer; const Caption: string; Width, Decimals: Integer);
begin
  if (Index < 0) or (Index >= ColumnCount) then
    raise ESheetError.CreateFmt('There is no column %d', [Index]);
  if (Width < 1) or (Width > 60) or (Decimals < 0) or (Decimals > 6) then
    raise ESheetError.Create('Wrong width or decimals');
  FItems[Index].Width := Width;
  FItems[Index].Decimals := Decimals;
  StrPLCopy(FItems[Index].Caption, Caption, SizeOf(FItems[Index].Caption) - 1);
end;

function TColumns.LastUsed: Integer;
begin
  Result := ColumnCount - 1;
  while (Result >= 0) and (FItems[Result].Caption[0] = #0) do
    Dec(Result);
end;

{ A point for the decimals and a space between the thousands }
function TColumns.NumberText(Index: Integer; Value: Double): string;
var
  P: Integer;
begin
  Str(Abs(Value): 0: FItems[Index].Decimals, Result);
  P := Pos('.', Result);
  if P = 0 then
    P := Length(Result) + 1;
  Dec(P, 3);
  while P > 1 do
  begin
    Insert(' ', Result, P);
    Dec(P, 3);
  end;
  if Value < 0 then
    Result := '-' + Result;
end;

end.
