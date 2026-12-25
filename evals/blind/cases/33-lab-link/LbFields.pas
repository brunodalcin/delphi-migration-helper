unit LbFields;

interface

{ A record such as "R|1|^^^GLU|5.4|mmol/L" is cut into fields with | and into parts with ^.
  Both count from 1. "&F&" and "&S&" stand for | and ^ inside a text. }
function FieldOf(const Rec: string; Index: Integer): string;
function PartOf(const Field: string; Index: Integer): string;
function Unescape(const Text: string): string;
function EscapeText(const Text: string): string;

implementation

uses SysUtils;

function PieceOf(const Text: string; Separator: Char; Index: Integer): string;
var
  Rest: string;
  P: Integer;
begin
  Rest := Text;
  while Index > 1 do
  begin
    P := Pos(Separator, Rest);
    if P = 0 then
    begin
      Result := '';
      Exit;
    end;
    Delete(Rest, 1, P);
    Dec(Index);
  end;
  P := Pos(Separator, Rest);
  if P = 0 then
    P := Length(Rest) + 1;
  Result := Copy(Rest, 1, P - 1);
end;

function FieldOf(const Rec: string; Index: Integer): string;
begin
  Result := PieceOf(Rec, '|', Index);
end;

function PartOf(const Field: string; Index: Integer): string;
begin
  Result := PieceOf(Field, '^', Index);
end;

function Unescape(const Text: string): string;
begin
  Result := StringReplace(Text, '&F&', '|', [rfReplaceAll]);
  Result := StringReplace(Result, '&S&', '^', [rfReplaceAll]);
  Result := StringReplace(Result, '&E&', '&', [rfReplaceAll]);
end;

function EscapeText(const Text: string): string;
begin
  Result := StringReplace(Text, '&', '&E&', [rfReplaceAll]);
  Result := StringReplace(Result, '|', '&F&', [rfReplaceAll]);
  Result := StringReplace(Result, '^', '&S&', [rfReplaceAll]);
end;

end.
