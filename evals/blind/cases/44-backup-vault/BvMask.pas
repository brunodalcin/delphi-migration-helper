unit BvMask;

interface

uses Classes;

{ * is any text, ? is any character }
function FitsMask(const Text, Mask: string): Boolean;
function FitsOne(const Text, Masks: string): Boolean;
{ The path as it is kept in the vault: no drive, only \ and nothing that goes up }
function CleanPath(const Path: string): string;

implementation

uses SysUtils, BvTypes;

function Fits(T, M: PChar): Boolean;
begin
  Result := False;
  while M^ <> #0 do
  begin
    if M^ = '*' then
    begin
      Inc(M);
      if M^ = #0 then
      begin
        Result := True;
        Exit;
      end;
      while T^ <> #0 do
      begin
        if Fits(T, M) then
        begin
          Result := True;
          Exit;
        end;
        Inc(T);
      end;
      Exit;
    end;
    if (T^ = #0) or ((M^ <> '?') and (M^ <> T^)) then
      Exit;
    Inc(T);
    Inc(M);
  end;
  Result := T^ = #0;
end;

function FitsMask(const Text, Mask: string): Boolean;
var
  UpperText, UpperMask: string;
begin
  UpperText := AnsiUpperCase(Text);
  UpperMask := AnsiUpperCase(Mask);
  Result := Fits(PChar(UpperText), PChar(UpperMask));
end;

{ Masks are separated by semicolons }
function FitsOne(const Text, Masks: string): Boolean;
var
  Rest, Mask: string;
  P: Integer;
begin
  Result := False;
  Rest := Masks;
  while (Rest <> '') and not Result do
  begin
    P := Pos(';', Rest);
    if P = 0 then
      P := Length(Rest) + 1;
    Mask := Trim(Copy(Rest, 1, P - 1));
    Delete(Rest, 1, P);
    if Mask <> '' then
      Result := FitsMask(Text, Mask);
  end;
end;

function CleanPath(const Path: string): string;
var
  P: Integer;
begin
  Result := StringReplace(Path, '/', '\', [rfReplaceAll]);
  P := Pos(':', Result);
  if P > 0 then
    Delete(Result, 1, P);
  while (Result <> '') and (Result[1] = '\') do
    Delete(Result, 1, 1);
  if (Result = '') or (Pos('..\', Result) > 0) then
    raise EVaultError.CreateFmt('Wrong path: %s', [Path]);
end;

end.
