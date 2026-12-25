unit DbfIndex;

interface

uses Classes, DbfTypes;

type
  { Record numbers in the order of a key. Kept in a file beside the table. }
  TDbfIndex = class
  private
    FKeySize: Integer;
    FField: string;
    FKeys: TStringList;
    function Normal(const Key: string): string;
  public
    constructor Create(const AField: string; AKeySize: Integer);
    destructor Destroy; override;
    procedure Clear;
    procedure Add(const Key: string; RecNo: Integer);
    procedure Remove(const Key: string; RecNo: Integer);
    function FindFirst(const Key: string; Exact: Boolean): Integer;
    function RecordAt(Position: Integer): Integer;
    function Count: Integer;
    procedure SaveToFile(const FileName: string);
    procedure LoadFromFile(const FileName: string);
    property Field: string read FField;
    property KeySize: Integer read FKeySize;
  end;

implementation

uses SysUtils;

const
  Signature = $3158444E;

type
  TIndexHeader = packed record
    Signature: Longint;
    KeySize: Word;
    Total: Longint;
    Field: string[10];
  end;

function CompareKeys(List: TStringList; Index1, Index2: Integer): Integer;
begin
  Result := CompareStr(List[Index1], List[Index2]);
  if Result = 0 then
    Result := Integer(List.Objects[Index1]) - Integer(List.Objects[Index2]);
end;

constructor TDbfIndex.Create(const AField: string; AKeySize: Integer);
begin
  inherited Create;
  FField := UpperCase(AField);
  FKeySize := AKeySize;
  FKeys := TStringList.Create;
end;

destructor TDbfIndex.Destroy;
begin
  FKeys.Free;
  inherited Destroy;
end;

procedure TDbfIndex.Clear;
begin
  FKeys.Clear;
end;

function TDbfIndex.Normal(const Key: string): string;
begin
  Result := Copy(UpperCase(Key), 1, FKeySize);
  Result := Result + StringOfChar(' ', FKeySize - Length(Result));
end;

procedure TDbfIndex.Add(const Key: string; RecNo: Integer);
begin
  FKeys.AddObject(Normal(Key), TObject(RecNo));
  FKeys.CustomSort(CompareKeys);
end;

procedure TDbfIndex.Remove(const Key: string; RecNo: Integer);
var
  I: Integer;
begin
  for I := FKeys.Count - 1 downto 0 do
    if (Integer(FKeys.Objects[I]) = RecNo) and (FKeys[I] = Normal(Key)) then
      FKeys.Delete(I);
end;

{ Position of the first key equal to Key or, when not Exact, that begins with it }
function TDbfIndex.FindFirst(const Key: string; Exact: Boolean): Integer;
var
  Low, High, Middle: Integer;
  Wanted: string;
begin
  if Exact then
    Wanted := Normal(Key)
  else
    Wanted := UpperCase(Key);
  Low := 0;
  High := FKeys.Count - 1;
  while Low <= High do
  begin
    Middle := (Low + High) div 2;
    if CompareStr(Copy(FKeys[Middle], 1, Length(Wanted)), Wanted) < 0 then
      Low := Middle + 1
    else
      High := Middle - 1;
  end;
  if (Low < FKeys.Count) and (Copy(FKeys[Low], 1, Length(Wanted)) = Wanted) then
    Result := Low
  else
    Result := -1;
end;

function TDbfIndex.RecordAt(Position: Integer): Integer;
begin
  Result := Integer(FKeys.Objects[Position]);
end;

function TDbfIndex.Count: Integer;
begin
  Result := FKeys.Count;
end;

procedure TDbfIndex.SaveToFile(const FileName: string);
var
  F: TFileStream;
  Header: TIndexHeader;
  I, RecNo: Integer;
  Key: AnsiString;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    FillChar(Header, SizeOf(Header), 0);
    Header.Signature := Signature;
    Header.KeySize := FKeySize;
    Header.Total := FKeys.Count;
    Header.Field := FField;
    F.WriteBuffer(Header, SizeOf(Header));
    for I := 0 to FKeys.Count - 1 do
    begin
      RecNo := RecordAt(I);
      F.WriteBuffer(RecNo, SizeOf(RecNo));
      Key := AnsiString(FKeys[I]);
      F.WriteBuffer(PAnsiChar(Key)^, FKeySize);
    end;
  finally
    F.Free;
  end;
end;

procedure TDbfIndex.LoadFromFile(const FileName: string);
var
  F: TFileStream;
  Header: TIndexHeader;
  I, RecNo: Integer;
  Key: AnsiString;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    F.ReadBuffer(Header, SizeOf(Header));
    if Header.Signature <> Signature then
      DbfFailFmt('%s is not an index', [FileName]);
    FField := string(Header.Field);
    FKeySize := Header.KeySize;
    FKeys.Clear;
    SetLength(Key, FKeySize);
    for I := 1 to Header.Total do
    begin
      F.ReadBuffer(RecNo, SizeOf(RecNo));
      F.ReadBuffer(Key[1], FKeySize);
      FKeys.AddObject(string(Key), TObject(RecNo));
    end;
  finally
    F.Free;
  end;
end;

end.
