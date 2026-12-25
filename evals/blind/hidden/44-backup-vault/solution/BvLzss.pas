unit BvLzss;

interface

uses Classes;

{ Both read Source from the start and write at the place where Dest is }
procedure Pack(Source, Dest: TMemoryStream);
procedure Unpack(Source, Dest: TStream; Size: Integer);

implementation

uses SysUtils, BvTypes;

const
  WindowSize = 4096;
  LongestMatch = 18;
  ShortestMatch = 3;
  MaxTries = 64;

type
  TPacker = class
  private
    FText: PAnsiChar;
    FSize: Integer;
    FLast: array[0..4095] of Integer;
    FPrevious: array of Integer;
    FDest: TStream;
    FFlags: Byte;
    FUsed: Integer;
    FGroup: array[0..15] of Byte;
    FGroupSize: Integer;
    function KeyAt(Place: Integer): Integer;
    procedure Remember(Place: Integer);
    function FindMatch(Place: Integer; var Start: Integer): Integer;
    procedure Flush;
    procedure PutLiteral(Value: Byte);
    procedure PutMatch(Distance, Count: Integer);
  public
    procedure Run(Source: TMemoryStream; Dest: TStream);
  end;

function TPacker.KeyAt(Place: Integer): Integer;
begin
  Result := (Ord(FText[Place]) * 33 xor Ord(FText[Place + 1]) * 7 xor Ord(FText[Place + 2])) and 4095;
end;

procedure TPacker.Remember(Place: Integer);
var
  Key: Integer;
begin
  if Place + ShortestMatch > FSize then
    Exit;
  Key := KeyAt(Place);
  FPrevious[Place] := FLast[Key];
  FLast[Key] := Place;
end;

{ Returns the size of the longest piece that was there before, the nearest one when two are equal }
function TPacker.FindMatch(Place: Integer; var Start: Integer): Integer;
var
  Candidate, Count, Tries: Integer;
begin
  Result := 0;
  if Place + ShortestMatch > FSize then
    Exit;
  Candidate := FLast[KeyAt(Place)];
  Tries := MaxTries;
  while (Candidate >= 0) and (Place - Candidate <= WindowSize) and (Tries > 0) do
  begin
    Count := 0;
    while (Count < LongestMatch) and (Place + Count < FSize) and
      (FText[Candidate + Count] = FText[Place + Count]) do
      Inc(Count);
    if Count > Result then
    begin
      Result := Count;
      Start := Candidate;
    end;
    Candidate := FPrevious[Candidate];
    Dec(Tries);
  end;
end;

procedure TPacker.Flush;
begin
  if FUsed = 0 then
    Exit;
  FDest.WriteBuffer(FFlags, 1);
  FDest.WriteBuffer(FGroup, FGroupSize);
  FFlags := 0;
  FUsed := 0;
  FGroupSize := 0;
end;

procedure TPacker.PutLiteral(Value: Byte);
begin
  FFlags := FFlags or (1 shl FUsed);
  FGroup[FGroupSize] := Value;
  Inc(FGroupSize);
  Inc(FUsed);
  if FUsed = 8 then
    Flush;
end;

{ 12 bits for the distance and 4 for the size }
procedure TPacker.PutMatch(Distance, Count: Integer);
begin
  Dec(Distance);
  Dec(Count, ShortestMatch);
  FGroup[FGroupSize] := Distance and $FF;
  FGroup[FGroupSize + 1] := (Distance shr 8) shl 4 or Count;
  Inc(FGroupSize, 2);
  Inc(FUsed);
  if FUsed = 8 then
    Flush;
end;

procedure TPacker.Run(Source: TMemoryStream; Dest: TStream);
var
  Place, Count, Start, I: Integer;
begin
  FText := Source.Memory;
  FSize := Source.Size;
  FDest := Dest;
  SetLength(FPrevious, FSize);
  for I := 0 to High(FLast) do
    FLast[I] := -1;
  Place := 0;
  while Place < FSize do
  begin
    Start := 0;
    Count := FindMatch(Place, Start);
    if Count >= ShortestMatch then
      PutMatch(Place - Start, Count)
    else
    begin
      Count := 1;
      PutLiteral(Ord(FText[Place]));
    end;
    for I := 1 to Count do
    begin
      Remember(Place);
      Inc(Place);
    end;
  end;
  Flush;
end;

procedure Pack(Source, Dest: TMemoryStream);
var
  Packer: TPacker;
begin
  Packer := TPacker.Create;
  try
    Packer.Run(Source, Dest);
  finally
    Packer.Free;
  end;
end;

procedure Unpack(Source, Dest: TStream; Size: Integer);
var
  Window: array[0..WindowSize - 1] of Byte;
  Place, I, Distance, Count: Integer;
  Flags, Value: Byte;
  Pair: array[0..1] of Byte;

  procedure Emit(B: Byte);
  begin
    Window[Place mod WindowSize] := B;
    Inc(Place);
    Dest.WriteBuffer(B, 1);
  end;

begin
  Place := 0;
  while Place < Size do
  begin
    Source.ReadBuffer(Flags, 1);
    for I := 0 to 7 do
    begin
      if Place >= Size then
        Break;
      if Flags and (1 shl I) <> 0 then
      begin
        Source.ReadBuffer(Value, 1);
        Emit(Value);
        Continue;
      end;
      Source.ReadBuffer(Pair, 2);
      Distance := Pair[0] + (Pair[1] shr 4) shl 8 + 1;
      Count := Pair[1] and 15 + ShortestMatch;
      if Distance > Place then
        raise EVaultError.Create('Packed data is damaged');
      while Count > 0 do
      begin
        Emit(Window[(Place - Distance) mod WindowSize]);
        Dec(Count);
      end;
    end;
  end;
end;

end.
