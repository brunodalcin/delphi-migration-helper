unit Barcode;

interface

function Ean13Digit(const Digits: string): Integer;
function IsEan13(const Code: string): Boolean;

{ Bars and spaces of the code, 1 is a black module: 95 modules }
function Ean13Modules(const Code: string): string;

{ Widths of bars and spaces in Code 128, set B, with start, check and stop }
function Code128Widths(const Text: string): string;

implementation

uses SysUtils, StkTypes;

const
  LeftOdd: array[0..9] of string = ('0001101', '0011001', '0010011', '0111101', '0100011',
    '0110001', '0101111', '0111011', '0110111', '0001011');
  Parity: array[0..9] of string = ('OOOOOO', 'OOEOEE', 'OOEEOE', 'OOEEEO', 'OEOOEE', 'OEEOOE',
    'OEEEOO', 'OEOEOE', 'OEOEEO', 'OEEOEO');
  { Eleven modules for each value from 0 to 102, then the three starts, six widths each }
  Widths128: string =
    '212222222122222221121223121322131222122213122312132212221213221312231212112232122132' +
    '122231113222123122123221223211221132221231213212223112312131311222321122321221312212' +
    '322112322211212123212321232121111323131123131321112313132113132311211313231113231311' +
    '112133112331132131113123113321133121313121211331231131213113213311213131311123311321' +
    '331121312113312311332111314111221411431111111224111422121124121421141122141221112214' +
    '112412122114122411142112142211241211221114413111241112134111111242121142121241114212' +
    '124112124211411212421112421211212141214121412121111143111341131141114113114311411113' +
    '411311113141114131311141411131211412211214211232';
  StartB = 104;

function Ean13Digit(const Digits: string): Integer;
var
  I, Sum: Integer;
begin
  Sum := 0;
  for I := 1 to 12 do
    if Odd(I) then
      Inc(Sum, Ord(Digits[I]) - Ord('0'))
    else
      Inc(Sum, 3 * (Ord(Digits[I]) - Ord('0')));
  Result := (10 - Sum mod 10) mod 10;
end;

function IsEan13(const Code: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Length(Code) <> 13 then
    Exit;
  for I := 1 to 13 do
    if (Code[I] < '0') or (Code[I] > '9') then
      Exit;
  Result := Ean13Digit(Code) = Ord(Code[13]) - Ord('0');
end;

function Inverted(const Modules: string): string;
var
  I: Integer;
begin
  Result := Modules;
  for I := 1 to Length(Result) do
    if Result[I] = '0' then
      Result[I] := '1'
    else
      Result[I] := '0';
end;

function Mirrored(const Modules: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := Length(Modules) downto 1 do
    Result := Result + Modules[I];
end;

function Ean13Modules(const Code: string): string;
var
  I, Digit: Integer;
  Pattern: string;
begin
  if not IsEan13(Code) then
    raise EStockError.CreateFmt('%s is not an EAN-13 code', [Code]);
  Pattern := Parity[Ord(Code[1]) - Ord('0')];
  Result := '101';
  for I := 2 to 7 do
  begin
    Digit := Ord(Code[I]) - Ord('0');
    if Pattern[I - 1] = 'O' then
      Result := Result + LeftOdd[Digit]
    else
      Result := Result + Mirrored(Inverted(LeftOdd[Digit]));
  end;
  Result := Result + '01010';
  for I := 8 to 13 do
    Result := Result + Inverted(LeftOdd[Ord(Code[I]) - Ord('0')]);
  Result := Result + '101';
end;

function WidthsOf(Value: Integer): string;
begin
  Result := Copy(Widths128, Value * 6 + 1, 6);
end;

function Code128Widths(const Text: string): string;
var
  I, Value, Sum: Integer;
begin
  Sum := StartB;
  Result := WidthsOf(StartB);
  for I := 1 to Length(Text) do
  begin
    Value := Ord(Text[I]) - 32;
    if (Value < 0) or (Value > 94) then
      raise EStockError.CreateFmt('Character %d has no bar code', [I]);
    Inc(Sum, I * Value);
    Result := Result + WidthsOf(Value);
  end;
  Result := Result + WidthsOf(Sum mod 103) + '2331112';
end;

end.
