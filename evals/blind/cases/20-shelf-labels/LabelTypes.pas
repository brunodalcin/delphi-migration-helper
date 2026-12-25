unit LabelTypes;

interface

uses SysUtils, Classes, Types;

type
  ELabelError = class(Exception);

  TLabelText = string[31];

  TPlacedText = packed record
    X: SmallInt;
    Y: SmallInt;
    Font: Byte;
    Text: TLabelText;
  end;

  TShelfLabel = class
  private
    FCode: string;
    FName: string;
    FPrice: Currency;
    FPlace: string;
  public
    constructor Create(const ACode, AName, APlace: string; APrice: Currency);
    function PriceText: string;
    property Code: string read FCode;
    property Name: string read FName;
    property Place: string read FPlace;
    property Price: Currency read FPrice;
  end;

const
  SmallFont = 1;
  LargeFont = 2;

implementation

constructor TShelfLabel.Create(const ACode, AName, APlace: string; APrice: Currency);
begin
  inherited Create;
  if APrice <= 0 then
    raise ELabelError.CreateFmt('Product %s has no price', [ACode]);
  FCode := ACode;
  FName := Copy(Trim(AName), 1, 31);
  FPlace := UpperCase(Trim(APlace));
  FPrice := APrice;
end;

function TShelfLabel.PriceText: string;
var
  Cents: Integer;
begin
  Cents := Round(FPrice * 100);
  Result := Format('%d,%.2d', [Cents div 100, Cents mod 100]);
end;

end.
