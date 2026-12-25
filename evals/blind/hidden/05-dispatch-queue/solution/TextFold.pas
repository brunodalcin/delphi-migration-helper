unit TextFold;

interface

function FoldText(const Text: string): string;
function TextHas(const Part, Text: string): Boolean;

implementation

uses SysUtils;

var
  Fold: array[0..255] of Char;

function FoldText(const Text: string): string;
var
  I: Integer;
begin
  SetLength(Result, Length(Text));
  for I := 1 to Length(Text) do
    if Ord(Text[I]) <= High(Fold) then
      Result[I] := Fold[Ord(Text[I])]
    else
      Result[I] := Text[I];
end;

function TextHas(const Part, Text: string): Boolean;
begin
  Result := (Part <> '') and (Pos(FoldText(Part), FoldText(Text)) > 0);
end;

procedure MapRange(First, Last: Byte; Plain: Char);
var
  I: Integer;
begin
  for I := First to Last do
  begin
    Fold[I] := Plain;
    Fold[I + 32] := Plain;
  end;
end;

procedure BuildTable;
var
  I: Integer;
begin
  for I := 0 to 255 do
    Fold[I] := Chr(I);
  for I := Ord('a') to Ord('z') do
    Fold[I] := Chr(I - 32);
  MapRange($C0, $C5, 'A');
  MapRange($C7, $C7, 'C');
  MapRange($C8, $CB, 'E');
  MapRange($CC, $CF, 'I');
  MapRange($D1, $D1, 'N');
  MapRange($D2, $D6, 'O');
  MapRange($D9, $DC, 'U');
end;

initialization
  BuildTable;

end.
