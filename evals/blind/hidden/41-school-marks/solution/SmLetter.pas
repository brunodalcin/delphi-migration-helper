unit SmLetter;

interface

uses Classes;

type
  { A letter with places, names between braces, which are filled for each family }
  TLetter = class
  private
    FBuffer: string;
    FText: PChar;
    procedure Clear;
  public
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Merge(Values: TStrings): string;
    function CountPlaces: Integer;
  end;

implementation

uses SysUtils, SmTypes;

const
  LongestName = 30;

destructor TLetter.Destroy;
begin
  Clear;
  inherited Destroy;
end;

procedure TLetter.Clear;
begin
  FText := nil;
  FBuffer := '';
end;

procedure TLetter.LoadFromFile(const FileName: string);
var
  F: TFileStream;
  Bytes: AnsiString;
begin
  Clear;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Bytes, F.Size);
    F.ReadBuffer(PAnsiChar(Bytes)^, Length(Bytes));
    FBuffer := string(Bytes);
    FText := PChar(FBuffer);
  finally
    F.Free;
  end;
end;

{ Returns the name between the braces, or nothing when they are only braces }
function PlaceAt(P: PChar): string;
var
  Finish: PChar;
begin
  Result := '';
  Finish := StrScan(P, '}');
  if (Finish <> nil) and (Finish - P - 1 <= LongestName) then
    SetString(Result, P + 1, Finish - P - 1);
end;

function TLetter.CountPlaces: Integer;
var
  P: PChar;
begin
  Result := 0;
  P := FText;
  while (P <> nil) and (P^ <> #0) do
  begin
    if (P^ = '{') and (PlaceAt(P) <> '') then
      Inc(Result);
    Inc(P);
  end;
end;

function TLetter.Merge(Values: TStrings): string;
var
  P, Start: PChar;
  Name, Piece: string;
begin
  Result := '';
  if FText = nil then
    raise ESchoolError.Create('No letter was loaded');
  P := FText;
  Start := P;
  while P^ <> #0 do
  begin
    Name := '';
    if P^ = '{' then
      Name := PlaceAt(P);
    if Name = '' then
    begin
      Inc(P);
      Continue;
    end;
    SetString(Piece, Start, P - Start);
    if Values.IndexOfName(Name) < 0 then
      raise ESchoolError.CreateFmt('The letter asks for %s', [Name]);
    Result := Result + Piece + Values.Values[Name];
    Inc(P, Length(Name) + 2);
    Start := P;
  end;
  SetString(Piece, Start, P - Start);
  Result := Result + Piece;
end;

end.
