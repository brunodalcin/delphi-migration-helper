unit ImportaDos;

interface

function LerNomeDos(const Arquivo: string; Indice: Integer): string;

implementation

uses SysUtils, Classes, ConversaoDos;

function LerNomeDos(const Arquivo: string; Indice: Integer): string;
var
  F: TFileStream;
  Buf: array[0..19] of Char;
begin
  F := TFileStream.Create(Arquivo, fmOpenRead);
  try
    F.Position := Indice * SizeOf(Buf);
    F.ReadBuffer(Buf, SizeOf(Buf));
  finally
    F.Free;
  end;
  SetString(Result, PChar(@Buf[0]), SizeOf(Buf));
  Result := TrimRight(OemParaAnsi(Result));
end;

end.
