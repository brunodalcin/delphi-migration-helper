unit DbfBuffer;

interface

uses Classes, DbfTypes, DbfFields;

type
  { One record in memory, in the format of the file }
  TRecordBuffer = class
  private
    FFields: TDbfFields;
    FData: PAnsiChar;
    FSize: Integer;
    function GetDeleted: Boolean;
    procedure SetDeleted(Value: Boolean);
    procedure PutRaw(const Field: TDbfField; const Text: string);
    function GetRaw(const Field: TDbfField): string;
  public
    constructor Create(AFields: TDbfFields);
    destructor Destroy; override;
    procedure Clear;
    procedure ReadFrom(Stream: TStream);
    procedure WriteTo(Stream: TStream);
    function AsText(Index: Integer): string;
    function AsNumber(Index: Integer): Double;
    function AsDate(Index: Integer): TDateTime;
    function AsLogical(Index: Integer): Boolean;
    procedure SetText(Index: Integer; const Value: string);
    procedure SetNumber(Index: Integer; Value: Double);
    procedure SetDate(Index: Integer; Value: TDateTime);
    procedure SetLogical(Index: Integer; Value: Boolean);
    property Deleted: Boolean read GetDeleted write SetDeleted;
  end;

implementation

uses SysUtils;

constructor TRecordBuffer.Create(AFields: TDbfFields);
begin
  inherited Create;
  FFields := AFields;
  FSize := AFields.RecordSize;
  GetMem(FData, FSize);
  Clear;
end;

destructor TRecordBuffer.Destroy;
begin
  FreeMem(FData);
  inherited Destroy;
end;

procedure TRecordBuffer.Clear;
begin
  FillChar(FData^, FSize, ' ');
end;

procedure TRecordBuffer.ReadFrom(Stream: TStream);
begin
  Stream.ReadBuffer(FData^, FSize);
end;

procedure TRecordBuffer.WriteTo(Stream: TStream);
begin
  Stream.WriteBuffer(FData^, FSize);
end;

function TRecordBuffer.GetDeleted: Boolean;
begin
  Result := FData[0] = '*';
end;

procedure TRecordBuffer.SetDeleted(Value: Boolean);
begin
  if Value then
    FData[0] := '*'
  else
    FData[0] := ' ';
end;

procedure TRecordBuffer.PutRaw(const Field: TDbfField; const Text: string);
var
  Raw: AnsiString;
  Count: Integer;
begin
  Raw := AnsiString(Text);
  FillChar((FData + Field.Offset)^, Field.Size, ' ');
  Count := Length(Raw);
  if Count > Field.Size then
    Count := Field.Size;
  if Count > 0 then
    Move(Raw[1], (FData + Field.Offset)^, Count);
end;

function TRecordBuffer.GetRaw(const Field: TDbfField): string;
var
  Raw: AnsiString;
begin
  SetString(Raw, FData + Field.Offset, Field.Size);
  Result := string(Raw);
end;

function TRecordBuffer.AsText(Index: Integer): string;
begin
  if FFields[Index].Kind = dkChar then
    Result := TrimRight(GetRaw(FFields[Index]))
  else
    Result := Trim(GetRaw(FFields[Index]));
end;

function TRecordBuffer.AsNumber(Index: Integer): Double;
var
  Text: string;
  Code: Integer;
begin
  Text := AsText(Index);
  Result := 0;
  if Text = '' then
    Exit;
  Val(Text, Result, Code);
  if Code <> 0 then
    DbfFailFmt('Field %s has no number: %s', [FFields[Index].Name, Text]);
end;

function TRecordBuffer.AsDate(Index: Integer): TDateTime;
var
  Value: Integer;
begin
  Value := StrToIntDef(AsText(Index), 0);
  if Value = 0 then
    Result := 0
  else
    Result := EncodeDate(Value div 10000, Value div 100 mod 100, Value mod 100);
end;

function TRecordBuffer.AsLogical(Index: Integer): Boolean;
var
  Text: string;
begin
  Text := UpperCase(AsText(Index));
  Result := (Text = 'T') or (Text = 'Y');
end;

procedure TRecordBuffer.SetText(Index: Integer; const Value: string);
begin
  if Length(TrimRight(Value)) > FFields[Index].Size then
    DbfFailFmt('Text too long for field %s', [FFields[Index].Name]);
  PutRaw(FFields[Index], TrimRight(Value));
end;

procedure TRecordBuffer.SetNumber(Index: Integer; Value: Double);
var
  Text: string;
begin
  Str(Value: FFields[Index].Size: FFields[Index].Decimals, Text);
  if Length(Text) > FFields[Index].Size then
    DbfFailFmt('Number too large for field %s', [FFields[Index].Name]);
  PutRaw(FFields[Index], Text);
end;

procedure TRecordBuffer.SetDate(Index: Integer; Value: TDateTime);
begin
  if Value = 0 then
    PutRaw(FFields[Index], '')
  else
    PutRaw(FFields[Index], FormatDateTime('yyyymmdd', Value));
end;

procedure TRecordBuffer.SetLogical(Index: Integer; Value: Boolean);
begin
  if Value then
    PutRaw(FFields[Index], 'T')
  else
    PutRaw(FFields[Index], 'F');
end;

end.
