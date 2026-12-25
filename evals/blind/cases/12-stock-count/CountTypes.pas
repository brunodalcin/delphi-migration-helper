unit CountTypes;

interface

uses SysUtils;

const
  CodeSize = 13;
  PlaceSize = 6;

type
  ECountError = class(Exception);

  TCountItem = class
  private
    FCode: string;
    FPlace: string;
    FQuantity: Integer;
    FReadings: Integer;
  public
    constructor Create(const ACode, APlace: string);
    procedure AddReading(AQuantity: Integer);
    property Code: string read FCode;
    property Place: string read FPlace;
    property Quantity: Integer read FQuantity;
    property Readings: Integer read FReadings;
  end;

function CompareKeys(const Code1, Place1, Code2, Place2: string): Integer;

implementation

constructor TCountItem.Create(const ACode, APlace: string);
begin
  inherited Create;
  FCode := Trim(ACode);
  FPlace := UpperCase(Trim(APlace));
  if (FCode = '') or (Length(FCode) > CodeSize) then
    raise ECountError.CreateFmt('Invalid product code "%s"', [ACode]);
  if (FPlace = '') or (Length(FPlace) > PlaceSize) then
    raise ECountError.CreateFmt('Invalid place "%s"', [APlace]);
end;

procedure TCountItem.AddReading(AQuantity: Integer);
begin
  if FQuantity + AQuantity < 0 then
    raise ECountError.CreateFmt('Negative count for %s at %s', [FCode, FPlace]);
  Inc(FQuantity, AQuantity);
  Inc(FReadings);
end;

function CompareKeys(const Code1, Place1, Code2, Place2: string): Integer;
begin
  Result := CompareStr(Code1, Code2);
  if Result = 0 then
    Result := CompareStr(Place1, Place2);
end;

end.
