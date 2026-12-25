unit FxNumber;

{ Whole numbers of a formula. Delphi 3 had no integer of 64 bits, so there a shorter one has to do. }

{$IFDEF VER120} {$DEFINE LONGNUMBERS} {$ENDIF}
{$IFDEF VER130} {$DEFINE LONGNUMBERS} {$ENDIF}
{$IFDEF VER140} {$DEFINE LONGNUMBERS} {$ENDIF}
{$IFDEF VER150} {$DEFINE LONGNUMBERS} {$ENDIF}

interface

type
  {$IFDEF LONGNUMBERS}
  TWhole = Int64;
  {$ELSE}
  TWhole = LongInt;
  {$ENDIF}

function IsWhole(Value: Double): Boolean;
function WholeOf(Value: Double): TWhole;
function DivideWhole(A, B: Double): Double;
function RemainderWhole(A, B: Double): Double;
function RoundHalfUp(Value: Double; Digits: Integer): Double;
{ Up to six decimals, without zeros at the end }
function NumberText(Value: Double): string;
function ParseNumber(const Text: string; var Value: Double): Boolean;

implementation

uses SysUtils, FxTypes;

const
  Decimals = 6;

function IsWhole(Value: Double): Boolean;
begin
  Result := Int(Value) = Value;
end;

function WholeOf(Value: Double): TWhole;
begin
  Result := Trunc(Value);
end;

function DivideWhole(A, B: Double): Double;
begin
  if WholeOf(B) = 0 then
    raise ECellError.Create(DivisionText);
  Result := WholeOf(A) div WholeOf(B);
end;

function RemainderWhole(A, B: Double): Double;
begin
  if WholeOf(B) = 0 then
    raise ECellError.Create(DivisionText);
  Result := WholeOf(A) mod WholeOf(B);
end;

function RoundHalfUp(Value: Double; Digits: Integer): Double;
var
  Scale: Double;
  I: Integer;
begin
  Scale := 1;
  for I := 1 to Digits do
    Scale := Scale * 10;
  Result := Int(Abs(Value) * Scale + 0.5) / Scale;
  if Value < 0 then
    Result := -Result;
end;

function NumberText(Value: Double): string;
var
  Last: Integer;
begin
  if IsWhole(Value) and (Abs(Value) < 1E15) then
  begin
    Result := IntToStr(WholeOf(Value));
    Exit;
  end;
  Str(Value:0:Decimals, Result);
  Last := Length(Result);
  while (Last > 1) and (Result[Last] = '0') do
    Dec(Last);
  if Result[Last] = '.' then
    Dec(Last);
  SetLength(Result, Last);
  if Result = '-0' then
    Result := '0';
end;

function ParseNumber(const Text: string; var Value: Double): Boolean;
var
  Code: Integer;
begin
  Val(Trim(Text), Value, Code);
  Result := (Code = 0) and (Trim(Text) <> '');
end;

end.
