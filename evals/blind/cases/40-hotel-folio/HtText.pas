unit HtText;

interface

function CutField(var S: string; Separator: Char): string;
function FitLeft(const S: string; Width: Integer): string;
function FitRight(const S: string; Width: Integer): string;
function Digits(Value: Int64; Width: Integer): string;

implementation

uses SysUtils;

function CutField(var S: string; Separator: Char): string;
var
  P: Integer;
begin
  P := Pos(Separator, S);
  if P = 0 then
    P := Length(S) + 1;
  Result := Trim(Copy(S, 1, P - 1));
  Delete(S, 1, P);
end;

function FitLeft(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  while Length(Result) < Width do
    Result := Result + ' ';
end;

function FitRight(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  while Length(Result) < Width do
    Result := ' ' + Result;
end;

function Digits(Value: Int64; Width: Integer): string;
begin
  Result := IntToStr(Value);
  while Length(Result) < Width do
    Result := '0' + Result;
end;

end.
