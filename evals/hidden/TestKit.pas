unit TestKit;

interface

procedure Check(Ok: Boolean; const Msg: string);
procedure WriteHex(const FileName, Hex: string);
function ReadHex(const FileName: string): string;
function FakePointer: Pointer;
function Txt(const Codes: array of Word): string;
procedure UseOtherCodePage;

implementation

uses SysUtils, Classes;

procedure Check(Ok: Boolean; const Msg: string);
begin
  if not Ok then
  begin
    Writeln('FAIL: ', Msg);
    Halt(1);
  end;
end;

procedure WriteHex(const FileName, Hex: string);
var
  F: TFileStream;
  I: Integer;
  B: Byte;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    for I := 1 to Length(Hex) div 2 do
    begin
      B := StrToInt('$' + Copy(Hex, I * 2 - 1, 2));
      F.WriteBuffer(B, 1);
    end;
  finally
    F.Free;
  end;
end;

function ReadHex(const FileName: string): string;
var
  F: TFileStream;
  I: Integer;
  B: Byte;
begin
  Result := '';
  B := 0;
  F := TFileStream.Create(FileName, fmOpenRead);
  try
    for I := 1 to F.Size do
    begin
      F.ReadBuffer(B, 1);
      Result := Result + IntToHex(B, 2);
    end;
  finally
    F.Free;
  end;
end;

{ Never dereferenced. On 64-bit it does not fit in 32 bits. }
function FakePointer: Pointer;
begin
  {$IF SizeOf(Pointer) = 8}
  Result := Pointer($123456789A);
  {$ELSE}
  Result := Pointer($12345678);
  {$IFEND}
end;

{ Builds text from Unicode code points; old Delphi gets the Windows-1252 bytes. }
function Txt(const Codes: array of Word): string;
var
  I: Integer;
  Code: Word;
begin
  Result := '';
  for I := 0 to High(Codes) do
  begin
    Code := Codes[I];
    if SizeOf(Char) = 1 then
      case Code of
        $20AC: Code := $80;
        $2013: Code := $96;
      end;
    Result := Result + Char(Code);
  end;
end;

{ Simulates a machine whose ANSI code page is not Windows-1252. }
procedure UseOtherCodePage;
begin
  if SizeOf(Char) = 2 then
    {$IFDEF FPC}
    SetMultiByteConversionCodePage(65001);
    {$ELSE}
    DefaultSystemCodePage := 65001;
    {$ENDIF}
end;

end.
