unit BxSeats;

interface

uses BxHalls;

type
  { One bit for each seat of a hall. The ticket windows exchange the map as a file, whose
    layout is in docs/seat-map.md }
  TSeatMap = class
  private
    FHall: THall;
    FBits: string;
    procedure Locate(Row, Number: Integer; var Index, Mask: Integer);
  public
    constructor Create(AHall: THall);
    function IsTaken(Row, Number: Integer): Boolean;
    procedure Take(Row, Number: Integer);
    procedure Release(Row, Number: Integer);
    function FreeCount: Integer;
    procedure SaveToFile(const FileName: string);
    procedure LoadFromFile(const FileName: string);
    property Hall: THall read FHall;
  end;

implementation

uses SysUtils, Classes, BxTypes;

const
  Mark = $50414D53;

type
  TMapHeader = packed record
    Mark: LongInt;
    Rows: Word;
    RowSize: Word;
  end;

constructor TSeatMap.Create(AHall: THall);
begin
  inherited Create;
  FHall := AHall;
  FBits := StringOfChar(#0, (AHall.SeatCount + 7) div 8);
end;

procedure TSeatMap.Locate(Row, Number: Integer; var Index, Mask: Integer);
var
  Position: Integer;
begin
  if not FHall.Contains(Row, Number) then
    raise EBoxError.CreateFmt('Hall %s has no seat %d in row %d', [FHall.Code, Number, Row]);
  Position := (Row - 1) * FHall.RowSize + Number - 1;
  Index := Position div 8 + 1;
  Mask := 1 shl (Position mod 8);
end;

function TSeatMap.IsTaken(Row, Number: Integer): Boolean;
var
  Index, Mask: Integer;
begin
  Locate(Row, Number, Index, Mask);
  Result := Ord(FBits[Index]) and Mask <> 0;
end;

procedure TSeatMap.Take(Row, Number: Integer);
var
  Index, Mask: Integer;
begin
  Locate(Row, Number, Index, Mask);
  if IsTaken(Row, Number) then
    raise EBoxError.CreateFmt('Seat %d in row %d is taken', [Number, Row]);
  FBits[Index] := Chr(Ord(FBits[Index]) or Mask);
end;

procedure TSeatMap.Release(Row, Number: Integer);
var
  Index, Mask: Integer;
begin
  Locate(Row, Number, Index, Mask);
  FBits[Index] := Chr(Ord(FBits[Index]) and not Mask);
end;

function TSeatMap.FreeCount: Integer;
var
  Row, Number: Integer;
begin
  Result := 0;
  for Row := 1 to FHall.RowCount do
    for Number := 1 to FHall.RowSize do
      if not IsTaken(Row, Number) then
        Inc(Result);
end;

procedure TSeatMap.SaveToFile(const FileName: string);
var
  F: TFileStream;
  Header: TMapHeader;
begin
  Header.Mark := Mark;
  Header.Rows := FHall.RowCount;
  Header.RowSize := FHall.RowSize;
  F := TFileStream.Create(FileName, fmCreate);
  try
    F.WriteBuffer(Header, SizeOf(Header));
    F.WriteBuffer(PChar(FBits)^, Length(FBits));
  finally
    F.Free;
  end;
end;

procedure TSeatMap.LoadFromFile(const FileName: string);
var
  F: TFileStream;
  Header: TMapHeader;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    F.ReadBuffer(Header, SizeOf(Header));
    if (Header.Mark <> Mark) or (Header.Rows <> FHall.RowCount) or
      (Header.RowSize <> FHall.RowSize) then
      raise EBoxError.CreateFmt('%s is not a map of hall %s', [FileName, FHall.Code]);
    UniqueString(FBits);
    F.ReadBuffer(PChar(FBits)^, Length(FBits));
  finally
    F.Free;
  end;
end;

end.
