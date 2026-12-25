unit PxPairs;

interface

uses Classes;

{ Packing with pairs of a distance and a length for text that came before. The layout is in
  docs/archive-format.md }
procedure PackPairs(Source: TCustomMemoryStream; Target: TStream);
procedure UnpackPairs(Source: TStream; Target: TMemoryStream; Size: Integer);

implementation

uses SysUtils, PxTypes;

const
  WindowSize = 4096;
  MinMatch = 3;
  MaxMatch = 18;
  GroupSize = 8;

type
  PBytes = ^TByteBlock;
  TByteBlock = array[0..MaxBlock - 1] of Byte;

{ The longest match wins, and of two with the same length the one that is nearer. }
procedure FindMatch(Data: PBytes; Position, Size: Integer; var Distance, Count: Integer);
var
  Start, Same, Limit: Integer;
begin
  Count := 0;
  Distance := 0;
  Limit := Size - Position;
  if Limit > MaxMatch then
    Limit := MaxMatch;
  Start := Position - 1;
  while (Start >= 0) and (Position - Start <= WindowSize) and (Count < Limit) do
  begin
    Same := 0;
    while (Same < Limit) and (Data^[Start + Same] = Data^[Position + Same]) do
      Inc(Same);
    if Same > Count then
    begin
      Count := Same;
      Distance := Position - Start;
    end;
    Dec(Start);
  end;
end;

procedure PackPairs(Source: TCustomMemoryStream; Target: TStream);
var
  Data: PBytes;
  Group: array[0..GroupSize * 2] of Char;
  Position, Items, Used, Flags, Distance, Count, Size: Integer;

  procedure SendGroup;
  begin
    if Items = 0 then
      Exit;
    Group[0] := Chr(Flags);
    Target.WriteBuffer(Group, Used);
    Items := 0;
    Flags := 0;
    Used := 1;
  end;

begin
  Data := Source.Memory;
  Size := Source.Size;
  Position := 0;
  Items := 0;
  Flags := 0;
  Used := 1;
  while Position < Size do
  begin
    FindMatch(Data, Position, Size, Distance, Count);
    if Count >= MinMatch then
    begin
      Group[Used] := Chr((Distance - 1) and $FF);
      Group[Used + 1] := Chr(((Distance - 1) shr 8 shl 4) or (Count - MinMatch));
      Inc(Used, 2);
      Flags := Flags or (1 shl Items);
      Inc(Position, Count);
    end
    else
    begin
      Group[Used] := Chr(Data^[Position]);
      Inc(Used);
      Inc(Position);
    end;
    Inc(Items);
    if Items = GroupSize then
      SendGroup;
  end;
  SendGroup;
end;

procedure UnpackPairs(Source: TStream; Target: TMemoryStream; Size: Integer);
var
  Data: PBytes;
  Position, Items, Distance, Count: Integer;
  Flags, Low, High: Byte;
begin
  Target.SetSize(Size);
  Data := Target.Memory;
  Position := 0;
  Items := 0;
  Flags := 0;
  while Position < Size do
  begin
    if Items = 0 then
    begin
      Source.ReadBuffer(Flags, 1);
      Items := GroupSize;
    end;
    Source.ReadBuffer(Low, 1);
    if Flags and 1 = 0 then
    begin
      Data^[Position] := Low;
      Inc(Position);
    end
    else
    begin
      Source.ReadBuffer(High, 1);
      Distance := (High shr 4) shl 8 + Low + 1;
      Count := High and 15 + MinMatch;
      if (Distance > Position) or (Position + Count > Size) then
        raise EPackError.Create('The packed data is damaged');
      while Count > 0 do
      begin
        Data^[Position] := Data^[Position - Distance];
        Inc(Position);
        Dec(Count);
      end;
    end;
    Flags := Flags shr 1;
    Dec(Items);
  end;
  Target.Position := 0;
end;

end.
