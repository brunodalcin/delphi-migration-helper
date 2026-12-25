unit FleetParts;

interface

uses Classes;

type
  TPart = class
  public
    Code: string;
    Description: string;
    Price: Currency;
  end;

  { The price list that the dealer sends: code;description;price, a part in each line }
  TPartList = class
  private
    FParts: TList;
    function GetCount: Integer;
    procedure AddLine(const Line: string; LineNumber: Integer);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Load(Stream: TStream);
    function Find(const Code: string): TPart;
    property Count: Integer read GetCount;
  end;

implementation

uses SysUtils, FleetModel;

constructor TPartList.Create;
begin
  inherited Create;
  FParts := TList.Create;
end;

destructor TPartList.Destroy;
begin
  Clear;
  FParts.Free;
  inherited Destroy;
end;

procedure TPartList.Clear;
var
  I: Integer;
begin
  for I := 0 to FParts.Count - 1 do
    TPart(FParts[I]).Free;
  FParts.Clear;
end;

function TPartList.GetCount: Integer;
begin
  Result := FParts.Count;
end;

function ReadTextLine(Stream: TStream; var Line: string): Boolean;
var
  C: AnsiChar;
  Raw: AnsiString;
begin
  Raw := '';
  Result := False;
  C := #0;
  while (C <> #10) and (Stream.Read(C, 1) = 1) do
  begin
    Result := True;
    if (C <> #13) and (C <> #10) then
      Raw := Raw + C;
  end;
  Line := string(Raw);
end;

{ 1234.50, or 1234,50 }
function PriceOf(const Text: string; LineNumber: Integer): Currency;
var
  I, Decimals: Integer;
  Value: Int64;
begin
  Value := 0;
  Decimals := -1;
  for I := 1 to Length(Text) do
    if (Text[I] = '.') or (Text[I] = ',') then
      Decimals := 0
    else if (Text[I] >= '0') and (Text[I] <= '9') and (Decimals < 2) then
    begin
      Value := Value * 10 + Ord(Text[I]) - Ord('0');
      if Decimals >= 0 then
        Inc(Decimals);
    end
    else
      raise EFleetError.CreateFmt('Line %d: invalid price "%s"', [LineNumber, Text]);
  if Decimals < 0 then
    Decimals := 0;
  while Decimals < 2 do
  begin
    Value := Value * 10;
    Inc(Decimals);
  end;
  Result := Value;
  Result := Result / 100;
end;

procedure TPartList.AddLine(const Line: string; LineNumber: Integer);
var
  Part: TPart;
  Code, Rest: string;
  P: Integer;
begin
  P := Pos(';', Line);
  Code := Trim(Copy(Line, 1, P - 1));
  Rest := Copy(Line, P + 1, MaxInt);
  P := LastDelimiter(';', Rest);
  if (Code = '') or (P = 0) then
    raise EFleetError.CreateFmt('Line %d of the price list is not complete', [LineNumber]);
  Part := Find(Code);
  if Part = nil then
  begin
    Part := TPart.Create;
    FParts.Add(Part);
  end;
  Part.Code := Code;
  Part.Description := Trim(Copy(Rest, 1, P - 1));
  Part.Price := PriceOf(Trim(Copy(Rest, P + 1, MaxInt)), LineNumber);
end;

procedure TPartList.Load(Stream: TStream);
var
  Line: string;
  Number: Integer;
begin
  Number := 0;
  while ReadTextLine(Stream, Line) do
  begin
    Inc(Number);
    if Trim(Line) <> '' then
      AddLine(Line, Number);
  end;
end;

function TPartList.Find(const Code: string): TPart;
var
  I: Integer;
begin
  for I := 0 to FParts.Count - 1 do
  begin
    Result := TPart(FParts[I]);
    if SameText(Result.Code, Code) then
      Exit;
  end;
  Result := nil;
end;

end.
