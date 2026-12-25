unit DbfFields;

interface

uses Classes, DbfTypes;

type
  TDbfFields = class
  private
    FItems: array of TDbfField;
    FCount: Integer;
    FRecordSize: Integer;
    function GetItem(Index: Integer): TDbfField;
  public
    constructor Create;
    procedure Clear;
    procedure Add(const Name: string; Kind: TDbfKind; Size, Decimals: Integer);
    procedure Parse(const Structure: string);
    function IndexOf(const Name: string): Integer;
    function HasMemo: Boolean;
    procedure SaveToStream(Stream: TStream);
    procedure LoadFromStream(Stream: TStream; Total: Integer);
    property Count: Integer read FCount;
    property RecordSize: Integer read FRecordSize;
    property Items[Index: Integer]: TDbfField read GetItem; default;
  end;

implementation

uses SysUtils;

type
  TFieldDescriptor = packed record
    Name: array[0..10] of AnsiChar;
    Kind: AnsiChar;
    Address: Longint;
    Size: Byte;
    Decimals: Byte;
    Reserved: array[1..14] of Byte;
  end;

constructor TDbfFields.Create;
begin
  inherited Create;
  Clear;
end;

procedure TDbfFields.Clear;
begin
  SetLength(FItems, 0);
  FCount := 0;
  FRecordSize := 1;
end;

function TDbfFields.GetItem(Index: Integer): TDbfField;
begin
  if (Index < 0) or (Index >= FCount) then
    DbfFailFmt('Field %d does not exist', [Index]);
  Result := FItems[Index];
end;

procedure TDbfFields.Add(const Name: string; Kind: TDbfKind; Size, Decimals: Integer);
begin
  if (Name = '') or (Length(Name) > 10) then
    DbfFailFmt('Invalid field name "%s"', [Name]);
  if IndexOf(Name) >= 0 then
    DbfFailFmt('Field %s used twice', [Name]);
  case Kind of
    dkDate: Size := 8;
    dkLogical: Size := 1;
    dkMemo: Size := 10;
  end;
  if (Size < 1) or (Size > 254) or (Decimals > 15) or (Decimals > 0) and (Decimals > Size - 2) then
    DbfFailFmt('Invalid size of field %s', [Name]);
  if FCount = Length(FItems) then
    SetLength(FItems, FCount + 16);
  FItems[FCount].Name := UpperCase(Name);
  FItems[FCount].Kind := Kind;
  FItems[FCount].Size := Size;
  FItems[FCount].Decimals := Decimals;
  FItems[FCount].Offset := FRecordSize;
  Inc(FCount);
  Inc(FRecordSize, Size);
end;

{ NAME,C,30;PRICE,N,10,2;DAY,D }
procedure TDbfFields.Parse(const Structure: string);
var
  Fields, Parts: TStringList;
  I: Integer;
  Kind: TDbfKind;
  Size, Decimals: Integer;
  Found: Boolean;
begin
  Fields := TStringList.Create;
  Parts := TStringList.Create;
  try
    Fields.Text := StringReplace(Structure, ';', #13#10, [rfReplaceAll]);
    for I := 0 to Fields.Count - 1 do
    begin
      Parts.CommaText := Fields[I];
      if Parts.Count < 2 then
        DbfFailFmt('Invalid field "%s"', [Fields[I]]);
      Found := False;
      for Kind := Low(TDbfKind) to High(TDbfKind) do
        if UpperCase(Parts[1]) = KindLetters[Kind] then
        begin
          Size := 0;
          Decimals := 0;
          if Parts.Count > 2 then
            Size := StrToInt(Parts[2]);
          if Parts.Count > 3 then
            Decimals := StrToInt(Parts[3]);
          Add(Parts[0], Kind, Size, Decimals);
          Found := True;
        end;
      if not Found then
        DbfFailFmt('Field %s has an unknown type', [Parts[0]]);
    end;
  finally
    Parts.Free;
    Fields.Free;
  end;
  if Count = 0 then
    DbfFail('A table needs fields');
end;

function TDbfFields.IndexOf(const Name: string): Integer;
begin
  for Result := 0 to FCount - 1 do
    if SameText(FItems[Result].Name, Name) then
      Exit;
  Result := -1;
end;

function TDbfFields.HasMemo: Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to FCount - 1 do
    if FItems[I].Kind = dkMemo then
      Result := True;
end;

procedure TDbfFields.SaveToStream(Stream: TStream);
var
  I: Integer;
  Descriptor: TFieldDescriptor;
  Raw: AnsiString;
  Mark: Byte;
begin
  for I := 0 to FCount - 1 do
  begin
    FillChar(Descriptor, SizeOf(Descriptor), 0);
    Raw := AnsiString(FItems[I].Name);
    Move(Raw[1], Descriptor.Name, Length(Raw));
    Descriptor.Kind := AnsiChar(KindLetters[FItems[I].Kind]);
    Descriptor.Size := FItems[I].Size;
    Descriptor.Decimals := FItems[I].Decimals;
    Stream.WriteBuffer(Descriptor, SizeOf(Descriptor));
  end;
  Mark := EndOfFields;
  Stream.WriteBuffer(Mark, 1);
end;

procedure TDbfFields.LoadFromStream(Stream: TStream; Total: Integer);
var
  I: Integer;
  Descriptor: TFieldDescriptor;
  Kind, Found: TDbfKind;
  Known: Boolean;
begin
  Clear;
  for I := 1 to Total do
  begin
    Stream.ReadBuffer(Descriptor, SizeOf(Descriptor));
    Known := False;
    Found := dkChar;
    for Kind := Low(TDbfKind) to High(TDbfKind) do
      if KindLetters[Kind] = Char(Descriptor.Kind) then
      begin
        Found := Kind;
        Known := True;
      end;
    if not Known then
      DbfFail('The table has a field of an unknown type');
    Add(string(AnsiString(PAnsiChar(@Descriptor.Name[0]))), Found, Descriptor.Size, Descriptor.Decimals);
  end;
end;

end.
