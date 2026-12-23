unit ImportaDos;

interface

function LerNomeDos(const Arquivo: string; Indice: Integer): string;

implementation

uses SysUtils, Classes, ConversaoDos;

function LerNomeDos(const Arquivo: string; Indice: Integer): string;
var
  F: TFileStream;
  Buf: array[0..19] of Byte;
  I: Integer;
begin
  F := TFileStream.Create(Arquivo, fmOpenRead);
  try
    F.Position := Indice * SizeOf(Buf);
    F.ReadBuffer(Buf, SizeOf(Buf));
  finally
    F.Free;
  end;
  SetLength(Result, Length(Buf));
  for I := 0 to High(Buf) do
    Result[I + 1] := Char(Buf[I]);
  Result := OemParaAnsi(Result);
  I := Length(Result);
  while (I > 0) and (Result[I] <= ' ') do
    Dec(I);
  SetLength(Result, I);
end;

end.
