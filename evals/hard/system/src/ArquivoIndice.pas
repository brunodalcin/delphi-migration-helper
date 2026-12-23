unit ArquivoIndice;

interface

procedure GravarIndice(const Arquivo, Nome: string; Posicao: Integer);
function ProcurarIndice(const Arquivo, Nome: string): Integer;

implementation

uses SysUtils, Classes, IndiceClientes;

type
  TEntradaIndice = packed record
    Chave: Cardinal;
    Posicao: Integer;
  end;

procedure GravarIndice(const Arquivo, Nome: string; Posicao: Integer);
var
  F: TFileStream;
  E: TEntradaIndice;
begin
  E.Chave := ChaveCliente(Nome);
  E.Posicao := Posicao;
  F := TFileStream.Create(Arquivo, fmCreate);
  try
    F.WriteBuffer(E, SizeOf(E));
  finally
    F.Free;
  end;
end;

function ProcurarIndice(const Arquivo, Nome: string): Integer;
var
  F: TFileStream;
  E: TEntradaIndice;
  Chave: Cardinal;
begin
  Result := -1;
  Chave := ChaveCliente(Nome);
  F := TFileStream.Create(Arquivo, fmOpenRead);
  try
    while F.Read(E, SizeOf(E)) = SizeOf(E) do
      if E.Chave = Chave then
      begin
        Result := E.Posicao;
        Exit;
      end;
  finally
    F.Free;
  end;
end;

end.
