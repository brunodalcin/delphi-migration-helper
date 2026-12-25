unit LbFrame;

interface

type
  TFrame = record
    Number: Integer;       { 0 to 7 }
    Text: string;
    Last: Boolean;         { False when the record goes on in the next frame }
  end;

{ Frames of the analyzer: <STX> number text <ETX or ETB> two hexadecimal digits <CR><LF> }
function ParseFrame(const Data: string): TFrame;
function BuildFrame(Number: Integer; const Text: string; Last: Boolean): string;

implementation

uses SysUtils, LbTypes, LbAscii;

const
  Overhead = 7;

{ Sum of everything after STX, up to and with ETX or ETB }
function CheckDigits(const Body: string): string;
var
  I, Sum: Integer;
  Bytes: AnsiString;
begin
  Sum := 0;
  Bytes := AnsiString(Body);
  for I := 1 to Length(Bytes) do
    Inc(Sum, Ord(Bytes[I]));
  Result := IntToHex(Sum and $FF, 2);
end;

function ParseFrame(const Data: string): TFrame;
var
  Body: string;
  Finish: Char;
begin
  if (Length(Data) < Overhead) or (Data[1] <> STX) or
    (Copy(Data, Length(Data) - 1, 2) <> CR + LF) then
    raise EFrameError.CreateFmt('Not a frame: %s', [Visible(Data)]);
  Body := Copy(Data, 2, Length(Data) - 5);
  if CheckDigits(Body) <> UpperCase(Copy(Data, Length(Data) - 3, 2)) then
    raise EFrameError.CreateFmt('Wrong check digits in frame %s', [Body[1]]);
  Finish := Body[Length(Body)];
  if not (Finish in [ETX, ETB]) or not (Body[1] in ['0'..'7']) then
    raise EFrameError.CreateFmt('Not a frame: %s', [Visible(Data)]);
  Result.Number := Ord(Body[1]) - Ord('0');
  Result.Text := Copy(Body, 2, Length(Body) - 2);
  Result.Last := Finish = ETX;
end;

function BuildFrame(Number: Integer; const Text: string; Last: Boolean): string;
var
  Body: string;
begin
  Body := IntToStr(Number and 7) + Text;
  if Last then
    Body := Body + ETX
  else
    Body := Body + ETB;
  Result := STX + Body + CheckDigits(Body) + CR + LF;
end;

end.
