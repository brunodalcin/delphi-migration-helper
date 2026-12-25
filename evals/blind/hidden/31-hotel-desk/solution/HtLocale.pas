unit HtLocale;

interface

{ Every screen, paper and file of the hotel uses the same formats, whatever the
  regional settings of the machine are. }
procedure UseHotelFormats;
function MoneyText(Value: Currency): string;
function AmountText(Value: Currency): string;
function DayText(Value: TDateTime): string;
function ClockText(Value: TDateTime): string;
function ParseDay(const Text: string): TDateTime;
function ParseAmount(const Text: string): Currency;

implementation

uses SysUtils, HtTypes;

procedure UseHotelFormats;
begin
  FormatSettings.DecimalSeparator := '.';
  FormatSettings.ThousandSeparator := ',';
  FormatSettings.CurrencyString := 'EUR ';
  FormatSettings.CurrencyFormat := 0;
  FormatSettings.NegCurrFormat := 1;
  FormatSettings.CurrencyDecimals := 2;
  FormatSettings.DateSeparator := '/';
  FormatSettings.ShortDateFormat := 'dd/mm/yyyy';
  FormatSettings.TimeSeparator := ':';
  FormatSettings.ShortTimeFormat := 'hh:nn';
end;

function MoneyText(Value: Currency): string;
begin
  Result := CurrToStrF(Value, ffCurrency, 2);
end;

function AmountText(Value: Currency): string;
begin
  Result := FormatCurr('#,##0.00', Value);
end;

function DayText(Value: TDateTime): string;
begin
  Result := DateToStr(Value);
end;

function ClockText(Value: TDateTime): string;
begin
  Result := FormatDateTime('hh:nn', Value);
end;

function ParseDay(const Text: string): TDateTime;
begin
  if Length(Text) <> 10 then
    raise EHotelError.CreateFmt('"%s" is not a date', [Text]);
  Result := StrToDate(Text);
end;

function ParseAmount(const Text: string): Currency;
begin
  Result := StrToCurr(Trim(Text));
end;

initialization
  UseHotelFormats;

end.
