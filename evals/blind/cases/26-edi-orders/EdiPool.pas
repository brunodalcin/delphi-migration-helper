unit EdiPool;

interface

type
  { Keeps the texts of an interchange one after the other in few large blocks.
    An interchange has thousands of small texts, all freed at the same time. }
  TTextPool = class
  private
    FBlocks: array of Pointer;
    FUsed: Integer;
    FSize: Integer;
    FTotal: Integer;
    function Reserve(Size: Integer): Pointer;
  public
    destructor Destroy; override;
    procedure Clear;
    function Store(const Text: string): PString;
    property Total: Integer read FTotal;
  end;

implementation

const
  BlockSize = 32768;

destructor TTextPool.Destroy;
begin
  Clear;
  inherited Destroy;
end;

procedure TTextPool.Clear;
var
  I, Offset: Integer;
  Item: PString;
begin
  for I := 0 to High(FBlocks) do
  begin
    Offset := 0;
    while Offset + SizeOf(string) <= BlockSize do
    begin
      Item := PString(Integer(FBlocks[I]) + Offset);
      Item^ := '';
      Inc(Offset, SizeOf(string));
    end;
    FreeMem(FBlocks[I]);
  end;
  SetLength(FBlocks, 0);
  FUsed := 0;
  FSize := 0;
  FTotal := 0;
end;

function TTextPool.Reserve(Size: Integer): Pointer;
begin
  if FUsed + Size > FSize then
  begin
    SetLength(FBlocks, Length(FBlocks) + 1);
    GetMem(FBlocks[High(FBlocks)], BlockSize);
    FillChar(FBlocks[High(FBlocks)]^, BlockSize, 0);
    FSize := BlockSize;
    FUsed := 0;
  end;
  Result := Pointer(Integer(FBlocks[High(FBlocks)]) + FUsed);
  Inc(FUsed, Size);
end;

function TTextPool.Store(const Text: string): PString;
begin
  Result := Reserve(SizeOf(string));
  Result^ := Text;
  Inc(FTotal);
end;

end.
