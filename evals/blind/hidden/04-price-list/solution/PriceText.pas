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
  Settings: TFormatSettings;
begin
  Settings := FormatSettings;
  Settings.DecimalSeparator := ',';
  Settings.ThousandSeparator := '.';
  Result := 'R$ ' + FormatFloat('#,##0.00', Price, Settings);
end;

function DateToText(Date: TDateTime): string;
begin
  Result := FormatDateTime('dd"/"mm"/"yyyy', Date);
end;

function TagText(const Description: string): string;
begin
  Result := AnsiUpperCase(Trim(Description));
  if Length(Result) > TagWidth then
    Result := Trim(Copy(Result, 1, TagWidth));
end;

end.
