unit DbfTable;

interface

uses Classes, DbfTypes, DbfFields, DbfHeader, DbfBuffer, DbfCache, DbfMemo, DbfIndex, DbfFilter;

type
  TDbfTable = class
  private
    FCache: TTableCache;
    FFields: TDbfFields;
    FHeader: TDbfHeader;
    FBuffer: TRecordBuffer;
    FMemo: TMemoFile;
    FIndex: TDbfIndex;
    FFilter: TDbfFilter;
    FAlias: string;
    FArea: Integer;
    FRecNo: Integer;
    FPosition: Integer;      { in the index, when there is one }
    FEof: Boolean;
    constructor CreateFor(const FileName: string; IsNew: Boolean);
    function FieldNumber(const Name: string): Integer;
    function KeyOfRecord: string;
    procedure ReadRecord(Number: Integer);
    procedure WriteRecord;
    procedure Step;
  public
    constructor Open(const FileName: string);
    constructor CreateNew(const FileName, Structure: string);
    destructor Destroy; override;
    procedure Append;
    procedure Post;
    procedure Delete;
    procedure First;
    procedure Next;
    procedure Go(Number: Integer);
    procedure Pack;
    procedure Flush;
    procedure SetFilter(const Text: string);
    procedure IndexOn(const Field: string);
    procedure SetIndex(const FileName: string);
    procedure SaveIndex(const FileName: string);
    function Seek(const Key: string; Exact: Boolean): Boolean;
    function GetText(const Field: string): string;
    function GetNumber(const Field: string): Double;
    function GetDate(const Field: string): TDateTime;
    function GetLogical(const Field: string): Boolean;
    procedure SetText(const Field, Value: string);
    procedure SetNumber(const Field: string; Value: Double);
    procedure SetDate(const Field: string; Value: TDateTime);
    procedure SetLogical(const Field: string; Value: Boolean);
    procedure SetUpdated(Day: TDateTime);
    function RecordCount: Integer;
    function FieldList: string;
    property Alias: string read FAlias;
    property Area: Integer read FArea;
    property Eof: Boolean read FEof;
    property RecNo: Integer read FRecNo;
  end;

implementation

uses SysUtils, DbfNames;

constructor TDbfTable.CreateFor(const FileName: string; IsNew: Boolean);
begin
  inherited Create;
  FFields := TDbfFields.Create;
  FHeader := TDbfHeader.Create;
  FHeader.Updated := Date;
  FCache := TTableCache.Create(WithExtension(FileName, '.dbf'), not IsNew);
  FAlias := NextAlias(FileName);
  FArea := NextArea;
end;

constructor TDbfTable.CreateNew(const FileName, Structure: string);
begin
  CreateFor(FileName, True);
  FFields.Parse(Structure);
  FHeader.Prepare(FFields);
  FCache.Truncate(0);
  FHeader.Save(FCache.Stream, FFields);
  FCache.Touch;
  if FFields.HasMemo then
    FMemo := TMemoFile.Create(WithExtension(FileName, '.dbt'), True);
  FBuffer := TRecordBuffer.Create(FFields);
  FFilter := TDbfFilter.Create(FFields);
  FEof := True;
end;

constructor TDbfTable.Open(const FileName: string);
begin
  CreateFor(FileName, False);
  FHeader.Load(FCache.Stream, FFields);
  if FFields.HasMemo then
    FMemo := TMemoFile.Create(WithExtension(FileName, '.dbt'), False);
  FBuffer := TRecordBuffer.Create(FFields);
  FFilter := TDbfFilter.Create(FFields);
  First;
end;

destructor TDbfTable.Destroy;
begin
  FFilter.Free;
  FIndex.Free;
  FBuffer.Free;
  FMemo.Free;
  FCache.Free;
  FHeader.Free;
  FFields.Free;
  inherited Destroy;
end;

function TDbfTable.FieldNumber(const Name: string): Integer;
begin
  Result := FFields.IndexOf(Name);
  if Result < 0 then
    DbfFailFmt('Table %s has no field %s', [FAlias, Name]);
end;

function TDbfTable.RecordCount: Integer;
begin
  Result := FHeader.RecordCount;
end;

procedure TDbfTable.ReadRecord(Number: Integer);
begin
  if (Number < 1) or (Number > RecordCount) then
    DbfFailFmt('Table %s has no record %d', [FAlias, Number]);
  FCache.Stream.Position := FHeader.HeaderSize + (Number - 1) * FHeader.RecordSize;
  FBuffer.ReadFrom(FCache.Stream);
  FRecNo := Number;
end;

procedure TDbfTable.WriteRecord;
var
  Mark: Byte;
begin
  FCache.Stream.Position := FHeader.HeaderSize + (FRecNo - 1) * FHeader.RecordSize;
  FBuffer.WriteTo(FCache.Stream);
  if FRecNo = RecordCount then
  begin
    Mark := EndOfFile;
    FCache.Stream.WriteBuffer(Mark, 1);
  end;
  FHeader.SaveCount(FCache.Stream);
  FCache.Touch;
end;

procedure TDbfTable.Append;
begin
  FHeader.RecordCount := RecordCount + 1;
  FRecNo := RecordCount;
  FBuffer.Clear;
  WriteRecord;
  FEof := False;
  if FIndex <> nil then
    FIndex.Add('', FRecNo);
end;

function TDbfTable.KeyOfRecord: string;
begin
  Result := FBuffer.AsText(FieldNumber(FIndex.Field));
end;

procedure TDbfTable.Post;
var
  Changed: TRecordBuffer;
begin
  if FRecNo = 0 then
    DbfFail('There is no record to save');
  if FIndex <> nil then
  begin
    { The index still has the key that is in the file. }
    Changed := FBuffer;
    FBuffer := TRecordBuffer.Create(FFields);
    try
      ReadRecord(FRecNo);
      FIndex.Remove(KeyOfRecord, FRecNo);
    finally
      FBuffer.Free;
      FBuffer := Changed;
    end;
    FIndex.Add(KeyOfRecord, FRecNo);
  end;
  WriteRecord;
end;

procedure TDbfTable.Delete;
begin
  FBuffer.Deleted := True;
  WriteRecord;
end;

procedure TDbfTable.Step;
begin
  repeat
    Inc(FPosition);
    FEof := FPosition > RecordCount;
    if not FEof then
      if FIndex <> nil then
        ReadRecord(FIndex.RecordAt(FPosition - 1))
      else
        ReadRecord(FPosition);
  until FEof or not FBuffer.Deleted and FFilter.Accepts(FBuffer);
end;

procedure TDbfTable.First;
begin
  FPosition := 0;
  Step;
end;

procedure TDbfTable.Next;
begin
  if not FEof then
    Step;
end;

procedure TDbfTable.Go(Number: Integer);
begin
  ReadRecord(Number);
  FPosition := Number;
  FEof := False;
end;

procedure TDbfTable.Pack;
var
  I, Kept: Integer;
begin
  Kept := 0;
  for I := 1 to RecordCount do
  begin
    ReadRecord(I);
    if FBuffer.Deleted then
      Continue;
    Inc(Kept);
    FRecNo := Kept;
    FCache.Stream.Position := FHeader.HeaderSize + (Kept - 1) * FHeader.RecordSize;
    FBuffer.WriteTo(FCache.Stream);
  end;
  FHeader.RecordCount := Kept;
  FCache.Truncate(FHeader.HeaderSize + Kept * FHeader.RecordSize);
  if Kept > 0 then
  begin
    ReadRecord(Kept);
    WriteRecord;
  end
  else
    FHeader.SaveCount(FCache.Stream);
  if FIndex <> nil then
    IndexOn(FIndex.Field);
  First;
end;

procedure TDbfTable.Flush;
begin
  FCache.Flush;
  if FMemo <> nil then
    FMemo.Flush;
end;

procedure TDbfTable.SetFilter(const Text: string);
begin
  FFilter.Parse(Text);
  First;
end;

procedure TDbfTable.IndexOn(const Field: string);
var
  I: Integer;
  NewIndex: TDbfIndex;
begin
  NewIndex := TDbfIndex.Create(Field, FFields[FieldNumber(Field)].Size);
  FIndex.Free;
  FIndex := NewIndex;
  for I := 1 to RecordCount do
  begin
    ReadRecord(I);
    FIndex.Add(KeyOfRecord, I);
  end;
  First;
end;

procedure TDbfTable.SetIndex(const FileName: string);
var
  NewIndex: TDbfIndex;
begin
  NewIndex := TDbfIndex.Create('', 0);
  try
    NewIndex.LoadFromFile(WithExtension(FileName, '.idx'));
    FieldNumber(NewIndex.Field);
    if NewIndex.Count <> RecordCount then
      DbfFailFmt('Index %s is not of this table', [FileName]);
  except
    NewIndex.Free;
    raise;
  end;
  FIndex.Free;
  FIndex := NewIndex;
  First;
end;

procedure TDbfTable.SaveIndex(const FileName: string);
begin
  if FIndex = nil then
    DbfFail('The table has no index');
  FIndex.SaveToFile(WithExtension(FileName, '.idx'));
end;

function TDbfTable.Seek(const Key: string; Exact: Boolean): Boolean;
var
  Position: Integer;
begin
  if FIndex = nil then
    DbfFail('Seek needs an index');
  Position := FIndex.FindFirst(Key, Exact);
  Result := Position >= 0;
  if Result then
  begin
    ReadRecord(FIndex.RecordAt(Position));
    FPosition := Position + 1;
    FEof := False;
  end;
end;

function TDbfTable.GetText(const Field: string): string;
var
  Number: Integer;
begin
  Number := FieldNumber(Field);
  Result := FBuffer.AsText(Number);
  if FFields[Number].Kind = dkMemo then
    Result := FMemo.Read(StrToIntDef(Result, 0));
end;

function TDbfTable.GetNumber(const Field: string): Double;
begin
  Result := FBuffer.AsNumber(FieldNumber(Field));
end;

function TDbfTable.GetDate(const Field: string): TDateTime;
begin
  Result := FBuffer.AsDate(FieldNumber(Field));
end;

function TDbfTable.GetLogical(const Field: string): Boolean;
begin
  Result := FBuffer.AsLogical(FieldNumber(Field));
end;

procedure TDbfTable.SetText(const Field, Value: string);
var
  Number: Integer;
begin
  Number := FieldNumber(Field);
  if FFields[Number].Kind = dkMemo then
    FBuffer.SetText(Number, Format('%10d', [FMemo.Append(Value)]))
  else
    FBuffer.SetText(Number, Value);
end;

procedure TDbfTable.SetNumber(const Field: string; Value: Double);
begin
  FBuffer.SetNumber(FieldNumber(Field), Value);
end;

procedure TDbfTable.SetDate(const Field: string; Value: TDateTime);
begin
  FBuffer.SetDate(FieldNumber(Field), Value);
end;

procedure TDbfTable.SetLogical(const Field: string; Value: Boolean);
begin
  FBuffer.SetLogical(FieldNumber(Field), Value);
end;

procedure TDbfTable.SetUpdated(Day: TDateTime);
begin
  FHeader.Updated := Day;
  FHeader.SaveCount(FCache.Stream);
  FCache.Touch;
end;

function TDbfTable.FieldList: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to FFields.Count - 1 do
  begin
    if I > 0 then
      Result := Result + ';';
    Result := Result + Format('%s,%s,%d,%d', [FFields[I].Name, string(KindLetters[FFields[I].Kind]),
      FFields[I].Size, FFields[I].Decimals]);
  end;
end;

end.
