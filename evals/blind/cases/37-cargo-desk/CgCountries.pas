unit CgCountries;

interface

type
  TCountry = record
    Key: Word;
    Code: string;
    Name: string;
    Area: Char;       { U customs union, P preference, O others }
  end;

  TCountries = class
  private
    FItems: array of TCountry;
    FCount: Integer;
    procedure Insert(const Country: TCountry);
    function IndexOf(const Code: string): Integer;
  public
    procedure LoadFromFile(const FileName: string);
    function NameOf(const Code: string): string;
    function AreaOf(const Code: string): Char;
    property Count: Integer read FCount;
  end;

implementation

uses SysUtils, Classes, CgTypes;

type
  PWord = ^Word;

{ The two letters of a code as one number, which is quicker to look for }
function KeyOf(const Code: string): Word;
begin
  if Length(Code) <> 2 then
    raise ECargoError.CreateFmt('"%s" is not a country', [Code]);
  Result := PWord(PChar(Code))^;
end;

{ The list stays in the order of the keys. }
procedure TCountries.Insert(const Country: TCountry);
var
  Index: Integer;
begin
  if FCount = Length(FItems) then
    SetLength(FItems, FCount + 32);
  Index := FCount;
  while (Index > 0) and (FItems[Index - 1].Key > Country.Key) do
  begin
    FItems[Index] := FItems[Index - 1];
    Dec(Index);
  end;
  FItems[Index] := Country;
  Inc(FCount);
end;

{ code;name;area }
procedure TCountries.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line, Area: string;
  Country: TCountry;
  I: Integer;
begin
  FCount := 0;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Trim(Line) = '' then
        Continue;
      Country.Code := UpperCase(NextField(Line));
      Country.Key := KeyOf(Country.Code);
      Country.Name := NextField(Line);
      Area := UpperCase(NextField(Line)) + 'O';
      Country.Area := Area[1];
      Insert(Country);
    end;
  finally
    Lines.Free;
  end;
end;

function TCountries.IndexOf(const Code: string): Integer;
var
  Low, High: Integer;
  Key: Word;
begin
  Key := KeyOf(UpperCase(Code));
  Low := 0;
  High := FCount - 1;
  while Low <= High do
  begin
    Result := (Low + High) div 2;
    if FItems[Result].Key = Key then
      Exit;
    if FItems[Result].Key < Key then
      Low := Result + 1
    else
      High := Result - 1;
  end;
  raise ECargoError.CreateFmt('Country %s is not in the list', [Code]);
end;

function TCountries.NameOf(const Code: string): string;
begin
  Result := FItems[IndexOf(Code)].Name;
end;

function TCountries.AreaOf(const Code: string): Char;
begin
  Result := FItems[IndexOf(Code)].Area;
end;

end.
