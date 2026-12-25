unit PriceText;

interface

const
  TagWidth = 20;

type
  TTagText = array[0..TagWidth - 1] of Char;

function PriceToText(Price: Currency): string;
function DateToText(Date: TDateTime): string;
function TagText(const Description: string): string;

implementation

uses SysUtils;

function PriceToText(Price: Currency): string;
var
  OldDecimal, OldThousand: Char;
begin
  OldDecimal := DecimalSeparator;
  OldThousand := ThousandSeparator;
  DecimalSeparator := ',';
  ThousandSeparator := '.';
  try
    Result := 'R$ ' + FormatFloat('#,##0.00', Price);
  finally
    DecimalSeparator := OldDecimal;
    ThousandSeparator := OldThousand;
  end;
end;

function DateToText(Date: TDateTime): string;
begin
  Result := FormatDateTime('dd"/"mm"/"yyyy', Date);
end;

function TagText(const Description: string): string;
begin
  Result := AnsiUpperCase(Trim(Description));
  if Length(Result) > SizeOf(TTagText) then
    Result := Trim(Copy(Result, 1, SizeOf(TTagText)));
end;

end.
