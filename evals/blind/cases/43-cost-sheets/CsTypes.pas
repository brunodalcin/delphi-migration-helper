unit CsTypes;

interface

uses SysUtils;

const
  ColumnCount = 26;
  RowCount = 999;

type
  TCellError = (ceNone, ceDivZero, ceNumber, ceName, ceValue, ceCycle, ceSyntax);

  ESheetError = class(Exception);

  { Stops the calculation of one cell }
  ECellError = class(Exception)
  public
    Code: TCellError;
    constructor Create(ACode: TCellError);
  end;

const
  ErrorTexts: array[TCellError] of string = ('', '#DIV/0!', '#NUM!', '#NAME?', '#VALUE!',
    '#CYCLE!', '#ERROR!');

function RefName(Col, Row: Integer): string;
{ Accepts B12 and $B$12 }
function ParseRef(const S: string; var Col, Row: Integer): Boolean;
function NeedRef(const S: string; var Col, Row: Integer): Boolean;

implementation

constructor ECellError.Create(ACode: TCellError);
begin
  inherited Create(ErrorTexts[ACode]);
  Code := ACode;
end;

function RefName(Col, Row: Integer): string;
begin
  Result := Chr(Ord('A') + Col) + IntToStr(Row + 1);
end;

function ParseRef(const S: string; var Col, Row: Integer): Boolean;
var
  Clean: string;
  Letter: Char;
begin
  Result := False;
  Clean := StringReplace(S, '$', '', [rfReplaceAll]);
  if Length(Clean) < 2 then
    Exit;
  Letter := UpCase(Clean[1]);
  if (Letter < 'A') or (Letter > 'Z') or (Clean[2] < '0') or (Clean[2] > '9') then
    Exit;
  Col := Ord(Letter) - Ord('A');
  Row := StrToIntDef(Copy(Clean, 2, MaxInt), 0) - 1;
  Result := (Row >= 0) and (Row < RowCount);
end;

function NeedRef(const S: string; var Col, Row: Integer): Boolean;
begin
  Result := ParseRef(S, Col, Row);
  if not Result then
    raise ESheetError.CreateFmt('%s is not a cell', [S]);
end;

end.
