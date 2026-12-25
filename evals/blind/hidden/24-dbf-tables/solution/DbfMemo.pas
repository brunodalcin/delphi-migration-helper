unit DbfMemo;

interface

uses Classes, DbfCache;

type
  { Long texts in blocks of 512 bytes. The first block has the number of the next free one. }
  TMemoFile = class
  private
    FCache: TTableCache;
    function GetNextBlock: Integer;
    procedure SetNextBlock(Value: Integer);
  public
    constructor Create(const FileName: string; IsNew: Boolean);
    destructor Destroy; override;
    function Append(const Text: string): Integer;
    function Read(Block: Integer): string;
    procedure Flush;
    property NextBlock: Integer read GetNextBlock write SetNextBlock;
  end;

implementation

uses SysUtils, DbfTypes;

const
  MemoBlock = 512;

constructor TMemoFile.Create(const FileName: string; IsNew: Boolean);
begin
  inherited Create;
  FCache := TTableCache.Create(FileName, not IsNew);
  if IsNew then
  begin
    FCache.Truncate(0);
    SetNextBlock(1);
  end;
end;

destructor TMemoFile.Destroy;
begin
  FCache.Free;
  inherited Destroy;
end;

function TMemoFile.GetNextBlock: Integer;
begin
  FCache.Stream.Position := 0;
  FCache.Stream.ReadBuffer(Result, SizeOf(Result));
end;

procedure TMemoFile.SetNextBlock(Value: Integer);
var
  Empty: array[0..MemoBlock - 1] of Byte;
begin
  FCache.Stream.Position := 0;
  if FCache.Stream.Size < MemoBlock then
  begin
    FillChar(Empty, SizeOf(Empty), 0);
    FCache.Stream.WriteBuffer(Empty, SizeOf(Empty));
    FCache.Stream.Position := 0;
  end;
  FCache.Stream.WriteBuffer(Value, SizeOf(Value));
  FCache.Touch;
end;

{ Two bytes 1A close the text. The rest of the block has zeros. }
function TMemoFile.Append(const Text: string): Integer;
var
  Size, Blocks: Integer;
  Block: array of Byte;
  Raw: AnsiString;
begin
  Result := GetNextBlock;
  Raw := AnsiString(Text);
  Size := Length(Raw);
  Blocks := (Size + 2 + MemoBlock - 1) div MemoBlock;
  SetLength(Block, Blocks * MemoBlock);
  if Size > 0 then
    Move(Raw[1], Block[0], Size);
  Block[Size] := EndOfFile;
  Block[Size + 1] := EndOfFile;
  FCache.Stream.Position := Result * MemoBlock;
  FCache.Stream.WriteBuffer(Block[0], Length(Block));
  SetNextBlock(Result + Blocks);
end;

function TMemoFile.Read(Block: Integer): string;
var
  Part: array[0..MemoBlock - 1] of AnsiChar;
  Raw: AnsiString;
  Count, I: Integer;
begin
  Result := '';
  if Block <= 0 then
    Exit;
  if Block * MemoBlock >= FCache.Stream.Size then
    DbfFailFmt('Block %d is out of the memo file', [Block]);
  FCache.Stream.Position := Block * MemoBlock;
  repeat
    Count := FCache.Stream.Read(Part, SizeOf(Part));
    for I := 0 to Count - 1 do
    begin
      if Ord(Part[I]) = EndOfFile then
      begin
        Result := string(Raw);
        Exit;
      end;
      Raw := Raw + Part[I];
    end;
  until Count < SizeOf(Part);
  Result := string(Raw);
end;

procedure TMemoFile.Flush;
begin
  FCache.Flush;
end;

end.
