unit HtKeys;

interface

{ Command for the encoder of the door cards, as hexadecimal text for its serial cable.
  The frame is in docs/card-encoder.md }
function CardCommand(RoomNumber: Integer; ValidFrom, ValidTo: TDateTime; Copies: Integer): string;

implementation

uses SysUtils, Classes, HtTypes, HtText;

const
  STX = #2;
  ETX = #3;
  MaxCopies = 9;

function Stamp(Moment: TDateTime): string;
begin
  Result := FormatDateTime('yymmddhh', Moment);
end;

function CheckChar(const Body: string): Char;
var
  I, Sum: Integer;
begin
  Sum := 0;
  for I := 1 to Length(Body) do
    Sum := (Sum + Ord(Body[I])) and $FF;
  Result := Chr(Sum);
end;

function ToHex(const Frame: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Frame) do
    Result := Result + IntToHex(Ord(Frame[I]), 2);
end;

function CardCommand(RoomNumber: Integer; ValidFrom, ValidTo: TDateTime; Copies: Integer): string;
var
  Body: string;
begin
  if (Copies < 1) or (Copies > MaxCopies) then
    raise EHotelError.CreateFmt('The encoder makes 1 to %d cards', [MaxCopies]);
  if ValidTo <= ValidFrom then
    raise EHotelError.Create('The card would never open the door');
  Body := 'K' + PadZero(RoomNumber, 4) + Stamp(ValidFrom) + Stamp(ValidTo) + IntToStr(Copies);
  Result := ToHex(STX + Body + CheckChar(Body) + ETX);
end;

end.
