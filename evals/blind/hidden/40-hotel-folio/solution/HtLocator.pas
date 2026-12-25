unit HtLocator;

interface

const
  LocatorLength = 6;

function LocatorOf(Room, Day, Sequence: Integer): string;
function LocatorIsValid(const Locator: string): Boolean;

implementation

uses SysUtils;

type
  TLetters = set of AnsiChar;

const
  { Without the letters that people confuse on the telephone }
  Alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

function CheckLetter(const Body: string): Char;
var
  I, Sum: Integer;
begin
  Sum := 0;
  for I := 1 to Length(Body) do
    Sum := Sum + (I + 2) * Pos(Body[I], Alphabet);
  Result := Alphabet[Sum mod Length(Alphabet) + 1];
end;

{ No letter comes twice before the check letter }
function LocatorOf(Room, Day, Sequence: Integer): string;
var
  Used: TLetters;
  Value: Cardinal;
  Place: Integer;
begin
  Result := '';
  Used := [];
  Value := Cardinal(Room) * 7919 + Cardinal(Day) * 31 + Cardinal(Sequence) * 104729;
  while Length(Result) < LocatorLength - 1 do
  begin
    Place := Value mod 32 + 1;
    while AnsiChar(Alphabet[Place]) in Used do
      Place := Place mod 32 + 1;
    Include(Used, AnsiChar(Alphabet[Place]));
    Result := Result + Alphabet[Place];
    Value := Value div 7 + Cardinal(Length(Result)) * 13;
  end;
  Result := Result + CheckLetter(Result);
end;

function LocatorIsValid(const Locator: string): Boolean;
var
  I: Integer;
  Used: TLetters;
begin
  Result := False;
  if Length(Locator) <> LocatorLength then
    Exit;
  Used := [];
  for I := 1 to LocatorLength - 1 do
  begin
    if (Pos(Locator[I], Alphabet) = 0) or (AnsiChar(Locator[I]) in Used) then
      Exit;
    Include(Used, AnsiChar(Locator[I]));
  end;
  Result := Locator[LocatorLength] = CheckLetter(Copy(Locator, 1, LocatorLength - 1));
end;

end.
