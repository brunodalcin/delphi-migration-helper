unit LibCodes;

interface

uses LibTypes;

{ Six characters that are on the back of the book. They come from the author and the title,
  so that two libraries give the same code to the same book. }
function BackCode(Book: TBook): string;

{ Digits of an ISBN of 10 or 13 characters, without lines and spaces. Raises an error when
  the check digit is not right. }
function CleanIsbn(const Isbn: string): string;

implementation

uses SysUtils;

const
  CodeLetters: string = '0123456789BCDFGHJKLMNPQRSTVWXZ';

function MixText(Hash: LongWord; const Text: string): LongWord;
var
  Raw: AnsiString;
  I: Integer;
begin
  Raw := AnsiString(Text);
  Result := Hash;
  for I := 1 to Length(Raw) do
    Result := (Result * 33 + Ord(Raw[I])) and $3FFFFFF;
end;

function BackCode(Book: TBook): string;
var
  Hash: LongWord;
  I: Integer;
begin
  Hash := MixText(MixText(5381, Book.Author), Book.Title);
  Result := '';
  for I := 1 to 6 do
  begin
    Result := CodeLetters[Hash mod 30 + 1] + Result;
    Hash := Hash div 30;
  end;
end;

function CleanIsbn(const Isbn: string): string;
var
  I, Sum, Digit: Integer;
begin
  Result := '';
  for I := 1 to Length(Isbn) do
    if (Isbn[I] >= '0') and (Isbn[I] <= '9') then
      Result := Result + Isbn[I]
    else if ((Isbn[I] = 'X') or (Isbn[I] = 'x')) and (Length(Result) = 9) then
      Result := Result + 'X';
  Sum := 0;
  for I := 1 to Length(Result) do
  begin
    if Result[I] = 'X' then
      Digit := 10
    else
      Digit := Ord(Result[I]) - Ord('0');
    if Length(Result) = 10 then
      Inc(Sum, Digit * (11 - I))
    else if Odd(I) then
      Inc(Sum, Digit)
    else
      Inc(Sum, Digit * 3);
  end;
  if ((Length(Result) = 10) and (Sum mod 11 <> 0)) or
    ((Length(Result) = 13) and (Sum mod 10 <> 0)) or
    ((Length(Result) <> 10) and (Length(Result) <> 13)) then
    raise ELibraryError.CreateFmt('Invalid ISBN %s', [Isbn]);
end;

end.
