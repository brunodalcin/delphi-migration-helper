unit HtKeyCard;

interface

{ 24 hexadecimal digits for the writer of key cards }
function EncodeCard(HotelKey, Room, FirstDay, LastDay: Integer; const Guest: string): string;
function CardOpens(HotelKey: Integer; const Card: string; Room, Day: Integer): Boolean;

implementation

uses SysUtils;

const
  CardBytes = 12;

type
  TCardHead = packed record
    Room: Word;
    FirstDay: Word;
    Nights: Byte;
    Initials: array[0..1] of Byte;
  end;

{ The same function hides and shows }
procedure Mix(var Data: AnsiString; HotelKey: Integer);
var
  I: Integer;
  Key: Cardinal;
begin
  Key := Cardinal(HotelKey);
  for I := 1 to Length(Data) do
  begin
    Key := (Key * 25173 + 13849) and $FFFF;
    Data[I] := AnsiChar(Ord(Data[I]) xor (Key shr 8));
  end;
end;

function SumOf(const Data: AnsiString; Count: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Count do
    Result := (Result * 2 + Ord(Data[I])) mod 65521;
end;

function EncodeCard(HotelKey, Room, FirstDay, LastDay: Integer; const Guest: string): string;
var
  Head: TCardHead;
  Data: AnsiString;
  I, Sum: Integer;
begin
  Head.Room := Room;
  Head.FirstDay := FirstDay - 30000;
  Head.Nights := LastDay - FirstDay;
  Head.Initials[0] := Ord('?');
  Head.Initials[1] := Ord('?');
  if Length(Guest) >= 2 then
  begin
    Head.Initials[0] := Ord(UpCase(Guest[1]));
    Head.Initials[1] := Ord(UpCase(Guest[2]));
  end;
  SetLength(Data, CardBytes);
  for I := 1 to CardBytes do
    Data[I] := #0;
  Move(Head, Data[1], SizeOf(Head));
  Sum := SumOf(Data, CardBytes - 2);
  Move(Sum, Data[CardBytes - 1], 2);
  Mix(Data, HotelKey);
  Result := '';
  for I := 1 to CardBytes do
    Result := Result + IntToHex(Ord(Data[I]), 2);
end;

function CardOpens(HotelKey: Integer; const Card: string; Room, Day: Integer): Boolean;
var
  Data: AnsiString;
  Head: TCardHead;
  I, Sum: Integer;
begin
  Result := False;
  if Length(Card) <> CardBytes * 2 then
    Exit;
  SetLength(Data, CardBytes);
  for I := 1 to CardBytes do
    Data[I] := AnsiChar(StrToInt('$' + Copy(Card, I * 2 - 1, 2)));
  Mix(Data, HotelKey);
  Sum := 0;
  Move(Data[CardBytes - 1], Sum, 2);
  if Sum <> SumOf(Data, CardBytes - 2) then
    Exit;
  Move(Data[1], Head, SizeOf(Head));
  Dec(Day, 30000);
  Result := (Head.Room = Room) and (Day >= Head.FirstDay) and (Day <= Head.FirstDay + Head.Nights);
end;

end.
