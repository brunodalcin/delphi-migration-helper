unit LbAscii;

interface

const
  NUL = #0;
  STX = #2;
  ETX = #3;
  EOT = #4;
  ENQ = #5;
  ACK = #6;
  LF = #10;
  CR = #13;
  NAK = #21;
  ETB = #23;

{ Shows control characters by name, for the trace on the screen. }
function Visible(const Data: string): string;

implementation

uses SysUtils;

const
  Names: array[#0..#31] of string = ('NUL', 'SOH', 'STX', 'ETX', 'EOT', 'ENQ', 'ACK', 'BEL', 'BS',
    'HT', 'LF', 'VT', 'FF', 'CR', 'SO', 'SI', 'DLE', 'DC1', 'DC2', 'DC3', 'DC4', 'NAK', 'SYN',
    'ETB', 'CAN', 'EM', 'SUB', 'ESC', 'FS', 'GS', 'RS', 'US');

function Visible(const Data: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Data) do
    if Data[I] < ' ' then
      Result := Result + '<' + Names[Data[I]] + '>'
    else
      Result := Result + Data[I];
end;

end.
