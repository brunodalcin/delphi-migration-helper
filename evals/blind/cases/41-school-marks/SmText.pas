unit SmText;

interface

{$IFDEF VER140}
  {$DEFINE DELPHI6UP}
{$ENDIF}
{$IFDEF VER150}
  {$DEFINE DELPHI6UP}
{$ENDIF}

uses Classes;

procedure SplitFields(const Line: string; Fields: TStrings);
function ParseMark(const S: string): Currency;
function MarkText(Mark: Currency): string;
function ParseDay(const S: string): TDateTime;
function DayText(Day: TDateTime): string;
function Fit(const S: string; Width: Integer): string;
function FitRight(const S: string; Width: Integer): string;

implementation

uses SysUtils, SmTypes;

{ Fields are separated by semicolons; quotes hold the ones with spaces or separators }
procedure SplitFields(const Line: string; Fields: TStrings);
{$IFDEF DELPHI6UP}
begin
  Fields.Delimiter := ';';
  Fields.QuoteChar := '"';
  Fields.DelimitedText := Line;
end;
{$ELSE}
begin
  Fields.CommaText := StringReplace(Line, ';', ',', [rfReplaceAll]);
end;
{$ENDIF}

{ The office types marks with a comma and one decimal }
function ParseMark(const S: string): Currency;
var
  P, Tenths: Integer;
  Text: string;
begin
  Text := Trim(S);
  P := Pos(',', Text);
  if P = 0 then
  begin
    Text := Text + ',0';
    P := Length(Text) - 1;
  end;
  Tenths := StrToIntDef(Copy(Text, 1, P - 1), -100) * 10 + StrToIntDef(Copy(Text, P + 1, 1), -100);
  if (Tenths < 0) or (Tenths > 100) or (Length(Text) <> P + 1) then
    raise ESchoolError.CreateFmt('Wrong mark: %s', [S]);
  Result := Tenths;
  Result := Result / 10;
end;

function MarkText(Mark: Currency): string;
var
  Tenths: Integer;
begin
  Tenths := Round(Mark * 10);
  Result := IntToStr(Tenths div 10) + ',' + IntToStr(Tenths mod 10);
end;

function ParseDay(const S: string): TDateTime;
var
  D, M, Y: Integer;
begin
  D := StrToIntDef(Copy(S, 1, 2), 0);
  M := StrToIntDef(Copy(S, 4, 2), 0);
  Y := StrToIntDef(Copy(S, 7, 4), 0);
  if not TryEncodeDate(Y, M, D, Result) then
    raise ESchoolError.CreateFmt('Wrong date: %s', [S]);
end;

function DayText(Day: TDateTime): string;
var
  Y, M, D: Word;
begin
  DecodeDate(Day, Y, M, D);
  Result := Format('%.2d-%.2d-%.4d', [D, M, Y]);
end;

function Fit(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function FitRight(const S: string; Width: Integer): string;
begin
  Result := Copy(S, 1, Width);
  Result := StringOfChar(' ', Width - Length(Result)) + Result;
end;

end.
