unit PxNames;

interface

{ Names in an archive have the form folder/file, without a drive. }
function CleanName(const Name: string): string;
{ * stands for any characters and ? for one. Capitals do not matter. }
function NameMatches(const Name, Mask: string): Boolean;

implementation

uses SysUtils, PxTypes;

const
  MaxName = 51;

function CleanName(const Name: string): string;
var
  P: Integer;
begin
  Result := StringReplace(Trim(Name), '\', '/', [rfReplaceAll]);
  P := Pos(':', Result);
  if P > 0 then
    Delete(Result, 1, P);
  while Copy(Result, 1, 1) = '/' do
    Delete(Result, 1, 1);
  if (Result = '') or (Pos('../', Result) > 0) then
    raise EPackError.CreateFmt('"%s" cannot go into an archive', [Name]);
  if Length(Result) > MaxName then
    raise EPackError.CreateFmt('The name %s is too long', [Name]);
end;

function Matches(const Name, Mask: string; N, M: Integer): Boolean;
begin
  Result := False;
  while M <= Length(Mask) do
  begin
    if Mask[M] = '*' then
    begin
      Result := True;
      while N <= Length(Name) + 1 do
      begin
        if Matches(Name, Mask, N, M + 1) then
          Exit;
        Inc(N);
      end;
      Result := False;
      Exit;
    end;
    if (N > Length(Name)) or ((Mask[M] <> '?') and (Mask[M] <> Name[N])) then
      Exit;
    Inc(N);
    Inc(M);
  end;
  Result := N > Length(Name);
end;

function NameMatches(const Name, Mask: string): Boolean;
begin
  Result := (Mask = '') or Matches(AnsiUpperCase(Name), AnsiUpperCase(Mask), 1, 1);
end;

end.
