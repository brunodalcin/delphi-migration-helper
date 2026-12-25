unit PayText;

interface

function MoneyText(Value: Currency): string;
function MonthText(Month: TDateTime): string;
function DateText(Date: TDateTime): string;
function PadRight(const Text: string; Width: Integer): string;
function PadLeft(const Text: string; Width: Integer): string;
function Center(const Text: string; Width: Integer): string;

implementation

uses SysUtils;

var
  National: TFormatSettings;

function MoneyText(Value: Currency): string;
begin
  Result := FormatFloat('#,##0.00', Value, National);
end;

function MonthText(Month: TDateTime): string;
begin
  Result := AnsiUpperCase(FormatDateTime('mmmm/yyyy', Month, National));
end;

function DateText(Date: TDateTime): string;
begin
  Result := FormatDateTime(National.ShortDateFormat, Date, National);
end;

function PadRight(const Text: string; Width: Integer): string;
begin
  Result := Copy(Text, 1, Width);
  Result := Result + StringOfChar(' ', Width - Length(Result));
end;

function PadLeft(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(Text)) + Text;
end;

function Center(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', (Width - Length(Text)) div 2) + Text;
end;

procedure SetNationalFormats;
const
  Months: array[1..12] of string = ('janeiro', 'fevereiro', 'mar'#231'o', 'abril', 'maio',
    'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro');
var
  I: Integer;
begin
  {$IFDEF FPC}
  National := DefaultFormatSettings;
  {$ELSE}
  National := TFormatSettings.Create;
  {$ENDIF}
  National.DecimalSeparator := ',';
  National.ThousandSeparator := '.';
  National.DateSeparator := '/';
  National.ShortDateFormat := 'dd/mm/yyyy';
  for I := 1 to 12 do
    National.LongMonthNames[I] := Months[I];
end;

initialization
  SetNationalFormats;

end.
