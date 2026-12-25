unit FxCode;

interface

uses Classes, FxVars;

type
  TOpCode = (opEnd, opNumber, opText, opVariable, opCall, opNegate, opAdd, opSubtract, opMultiply,
    opDivide, opPower, opConcat, opEqual, opDifferent, opLess, opGreater, opLessEqual,
    opGreaterEqual, opJump, opJumpFalse);

  { The compiled form of a formula: a row of bytes, each instruction with its operands behind it }
  TCode = class
  private
    FBytes: array of Byte;
    FSize: Integer;
    FPos: Integer;
    FTexts: TStringList;
    procedure Reserve(Count: Integer);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Emit(Op: TOpCode);
    procedure EmitByte(Value: Byte);
    procedure EmitNumber(Value: Double);
    procedure EmitText(const Text: string);
    procedure EmitVariable(Variable: TVariable);
    function EmitJump(Op: TOpCode): Integer;
    procedure Land(Jump: Integer);
    procedure Rewind;
    function NextOp: TOpCode;
    function NextByte: Byte;
    function NextNumber: Double;
    function NextText: string;
    function NextVariable: TVariable;
    procedure Jump(Taken: Boolean);
    property Size: Integer read FSize;
  end;

implementation

type
  PDouble = ^Double;
  PPointer = ^Pointer;

const
  NumberSize = 8;
  AddressSize = SizeOf(Pointer);
  JumpSize = 4;
  GrowBy = 64;

constructor TCode.Create;
begin
  inherited Create;
  FTexts := TStringList.Create;
end;

destructor TCode.Destroy;
begin
  FTexts.Free;
  inherited Destroy;
end;

procedure TCode.Reserve(Count: Integer);
begin
  if FSize + Count > Length(FBytes) then
    SetLength(FBytes, FSize + Count + GrowBy);
end;

procedure TCode.EmitByte(Value: Byte);
begin
  Reserve(1);
  FBytes[FSize] := Value;
  Inc(FSize);
end;

procedure TCode.Emit(Op: TOpCode);
begin
  EmitByte(Ord(Op));
end;

procedure TCode.EmitNumber(Value: Double);
begin
  Emit(opNumber);
  Reserve(NumberSize);
  PDouble(@FBytes[FSize])^ := Value;
  Inc(FSize, NumberSize);
end;

procedure TCode.EmitText(const Text: string);
begin
  Emit(opText);
  EmitByte(FTexts.Add(Text));
end;

procedure TCode.EmitVariable(Variable: TVariable);
begin
  Emit(opVariable);
  Reserve(AddressSize);
  PPointer(@FBytes[FSize])^ := Variable;
  Inc(FSize, AddressSize);
end;

{ The target is not known yet: Land puts it there. }
function TCode.EmitJump(Op: TOpCode): Integer;
begin
  Emit(Op);
  Result := FSize;
  Reserve(JumpSize);
  Inc(FSize, JumpSize);
end;

procedure TCode.Land(Jump: Integer);
begin
  PInteger(@FBytes[Jump])^ := FSize;
end;

procedure TCode.Rewind;
begin
  FPos := 0;
end;

function TCode.NextByte: Byte;
begin
  Result := FBytes[FPos];
  Inc(FPos);
end;

function TCode.NextOp: TOpCode;
begin
  Result := TOpCode(NextByte);
end;

function TCode.NextNumber: Double;
begin
  Result := PDouble(@FBytes[FPos])^;
  Inc(FPos, NumberSize);
end;

function TCode.NextText: string;
begin
  Result := FTexts[NextByte];
end;

function TCode.NextVariable: TVariable;
begin
  Result := TVariable(PPointer(@FBytes[FPos])^);
  Inc(FPos, AddressSize);
end;

procedure TCode.Jump(Taken: Boolean);
begin
  if Taken then
    FPos := PInteger(@FBytes[FPos])^
  else
    Inc(FPos, JumpSize);
end;

end.
