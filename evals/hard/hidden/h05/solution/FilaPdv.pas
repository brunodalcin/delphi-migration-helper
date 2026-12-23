unit FilaPdv;

interface

procedure EnviarMensagem(const Arquivo, Texto: string);

implementation

uses SysUtils, Classes;

const
  VERSAO_PROTOCOLO = 2;

procedure EnviarMensagem(const Arquivo, Texto: string);
var
  F: TFileStream;
  Versao: Byte;
  Tamanho: Integer;
begin
  Versao := VERSAO_PROTOCOLO;
  Tamanho := Length(Texto);
  F := TFileStream.Create(Arquivo, fmCreate);
  try
    F.WriteBuffer(Versao, 1);
    F.WriteBuffer(Tamanho, SizeOf(Tamanho));
    if Tamanho > 0 then
      F.WriteBuffer(Texto[1], Tamanho * SizeOf(Char));
  finally
    F.Free;
  end;
end;

end.
