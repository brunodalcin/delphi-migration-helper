unit LibWords;

interface

uses Classes;

{ The words of a text for the search: capital letters without accents, each one only once }
procedure SplitWords(const Text: string; Words: TStrings);

{ A text without accents and in capital letters, as for the order of the lists }
function SearchForm(const Text: string): string;

implementation

uses SysUtils;

const
  kSpace = 0;
  kDigit = 2;

  Kinds: array[AnsiChar] of Byte = (
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0,
    0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0,
    0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 1, 1,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1,
    1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1);

  Accents: array[1..13] of string = ('A'#192#193#194#195#196#197#224#225#226#227#228#229#170,
    'C'#199#231, 'D'#208#240, 'E'#200#201#202#203#232#233#234#235,
    'I'#204#205#206#207#236#237#238#239, 'N'#209#241, 'O'#210#211#212#213#214#216,
    'O'#242#243#244#245#246#248#186, 'U'#217#218#219#220#249#250#251#252, 'Y'#221#253#255,
    'S'#223, 'T'#222#254, 'E'#198#230);

  { Words that everybody writes and nobody looks for }
  Ignored: array[1..12] of string = ('A', 'AS', 'DA', 'DE', 'DO', 'E', 'EM', 'O', 'OF', 'OS',
    'THE', 'UM');

{ The table has the characters of Windows-1252. }
function KindOf(C: Char): Byte;
var
  Raw: AnsiString;
begin
  Raw := AnsiString(string(C));
  Result := Kinds[Raw[1]];
end;

function PlainLetter(C: Char): Char;
var
  I: Integer;
begin
  Result := UpCase(C);
  if C <= '~' then
    Exit;
  for I := Low(Accents) to High(Accents) do
    if Pos(C, Accents[I]) > 1 then
    begin
      Result := Accents[I][1];
      Exit;
    end;
end;

function SearchForm(const Text: string): string;
var
  I: Integer;
begin
  Result := Text;
  for I := 1 to Length(Result) do
    Result[I] := PlainLetter(Result[I]);
end;

function IsIgnored(const Word: string): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := Low(Ignored) to High(Ignored) do
    if Ignored[I] = Word then
      Exit;
  Result := False;
end;

{ Letters and digits next to each other are different words, as in Vol2. }
procedure SplitWords(const Text: string; Words: TStrings);
var
  I, Start: Integer;
  Kind: Byte;
  Found: string;
begin
  Words.Clear;
  I := 1;
  while I <= Length(Text) do
  begin
    Kind := KindOf(Text[I]);
    Start := I;
    while (I <= Length(Text)) and (KindOf(Text[I]) = Kind) do
      Inc(I);
    if Kind = kSpace then
      Continue;
    Found := SearchForm(Copy(Text, Start, I - Start));
    if ((Kind = kDigit) or not IsIgnored(Found)) and (Words.IndexOf(Found) < 0) then
      Words.Add(Found);
  end;
end;

end.
