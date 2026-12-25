unit BinStore;

interface

uses Classes;

procedure PutValue(Stream: TStream; Value: Integer); overload;
procedure PutValue(Stream: TStream; Value: Int64); overload;
procedure PutValue(Stream: TStream; const Value: string); overload;
procedure GetValue(Stream: TStream; var Value: Integer); overload;
procedure GetValue(Stream: TStream; var Value: Int64); overload;
procedure GetValue(Stream: TStream; var Value: string); overload;

implementation

uses SysUtils;

procedure PutValue(Stream: TStream; Value: Integer);
begin
  Stream.WriteBuffer(Value, SizeOf(Value));
end;

procedure PutValue(Stream: TStream; Value: Int64);
begin
  Stream.WriteBuffer(Value, SizeOf(Value));
end;

procedure PutValue(Stream: TStream; const Value: string);
var
  Size: Byte;
begin
  if Length(Value) > 255 then
    raise EStreamError.Create('Text is too long');
  Size := Length(Value);
  Stream.WriteBuffer(Size, 1);
  Stream.WriteBuffer(Pointer(Value)^, Size);
end;

procedure GetValue(Stream: TStream; var Value: Integer);
begin
  Stream.ReadBuffer(Value, SizeOf(Value));
end;

procedure GetValue(Stream: TStream; var Value: Int64);
begin
  Stream.ReadBuffer(Value, SizeOf(Value));
end;

procedure GetValue(Stream: TStream; var Value: string);
var
  Size: Byte;
begin
  Stream.ReadBuffer(Size, 1);
  SetLength(Value, Size);
  Stream.ReadBuffer(Pointer(Value)^, Size);
end;

end.
