unit PriceCache;

interface

uses PriceTypes;

procedure WriteCache(const FileName: string; Table: TPriceTable);
procedure ReadCache(const FileName: string; Table: TPriceTable);

implementation

uses SysUtils, Classes;

const
  CacheMark: array[0..3] of Byte = ($50, $52, $43, $31);

type
  TBarcode = string[13];

procedure WriteText(Stream: TStream; const Text: string);
var
  Size: Word;
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  Size := Length(Raw);
  Stream.WriteBuffer(Size, SizeOf(Size));
  if Size > 0 then
    Stream.WriteBuffer(Raw[1], Size);
end;

function ReadText(Stream: TStream): string;
var
  Size: Word;
  Raw: AnsiString;
begin
  Stream.ReadBuffer(Size, SizeOf(Size));
  SetLength(Raw, Size);
  if Size > 0 then
    Stream.ReadBuffer(Raw[1], Size);
  Result := string(Raw);
end;

procedure WriteCache(const FileName: string; Table: TPriceTable);
var
  F: TFileStream;
  I, Count: Integer;
  Code: TBarcode;
  Item: TPriceItem;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    F.WriteBuffer(CacheMark, SizeOf(CacheMark));
    Count := Table.Count;
    F.WriteBuffer(Count, SizeOf(Count));
    for I := 0 to Count - 1 do
    begin
      Item := Table[I];
      Code := TBarcode(Item.Code);
      F.WriteBuffer(Code, SizeOf(Code));
      WriteText(F, Item.Description);
      F.WriteBuffer(Item.Price, SizeOf(Item.Price));
      F.WriteBuffer(Item.ValidFrom, SizeOf(Item.ValidFrom));
    end;
  finally
    F.Free;
  end;
end;

procedure ReadCache(const FileName: string; Table: TPriceTable);
var
  F: TFileStream;
  I, Count: Integer;
  Mark: array[0..3] of Byte;
  Code: TBarcode;
  Item: TPriceItem;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    F.ReadBuffer(Mark, SizeOf(Mark));
    if not CompareMem(@Mark, @CacheMark, SizeOf(Mark)) then
      raise EPriceError.Create('Not a price cache');
    F.ReadBuffer(Count, SizeOf(Count));
    for I := 1 to Count do
    begin
      F.ReadBuffer(Code, SizeOf(Code));
      Item := Table.Obtain(string(Code));
      Item.Description := ReadText(F);
      F.ReadBuffer(Item.Price, SizeOf(Item.Price));
      F.ReadBuffer(Item.ValidFrom, SizeOf(Item.ValidFrom));
    end;
  finally
    F.Free;
  end;
end;

end.
