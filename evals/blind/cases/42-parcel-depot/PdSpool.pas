unit PdSpool;

interface

uses Classes;

type
  { Data for the hand terminals: numbers with the low byte first, texts with their length }
  TSpool = class
  private
    FStream: TStream;
  public
    constructor Create(Stream: TStream);
    procedure Put(Value: Byte); overload;
    procedure Put(Value: Integer); overload;
    procedure Put(Value: Currency); overload;
    procedure Put(const Value: AnsiString); overload;
    { For the terminals of the new model, which show any script }
    procedure Put(const Value: WideString); overload;
    procedure PutMark(const Mark: string);
  end;

implementation

uses SysUtils, PdTypes;

const
  WideFlag = $8000;

constructor TSpool.Create(Stream: TStream);
begin
  inherited Create;
  FStream := Stream;
end;

procedure TSpool.Put(Value: Byte);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TSpool.Put(Value: Integer);
begin
  FStream.WriteBuffer(Value, SizeOf(Value));
end;

procedure TSpool.Put(Value: Currency);
var
  Cents: Integer;
begin
  Cents := Round(Value * 100);
  Put(Cents);
end;

procedure TSpool.Put(const Value: AnsiString);
var
  Size: Word;
begin
  Size := Length(Value);
  FStream.WriteBuffer(Size, SizeOf(Size));
  if Size > 0 then
    FStream.WriteBuffer(Value[1], Size);
end;

procedure TSpool.Put(const Value: WideString);
var
  Size: Word;
begin
  Size := Length(Value) or WideFlag;
  FStream.WriteBuffer(Size, SizeOf(Size));
  if Value <> '' then
    FStream.WriteBuffer(Value[1], Length(Value) * SizeOf(WideChar));
end;

procedure TSpool.PutMark(const Mark: string);
var
  I: Integer;
begin
  for I := 1 to Length(Mark) do
    Put(Byte(Ord(Mark[I])));
end;

end.
