unit EtiquetaBalanca;

interface

procedure GravarEtiqueta(const Arquivo, Descricao: string; PrecoCentavos: Integer);

implementation

uses SysUtils, Classes;

procedure GravarEtiqueta(const Arquivo, Descricao: string; PrecoCentavos: Integer);
var
  F: TFileStream;
  Linha: string;
begin
  Linha := Copy(Descricao, 1, 20);
  while Length(Linha) < 20 do
    Linha := Linha + ' ';
  Linha := Linha + Format('%.8d', [PrecoCentavos]);
  F := TFileStream.Create(Arquivo, fmCreate);
  try
    F.WriteBuffer(Linha[1], Length(Linha));
  finally
    F.Free;
  end;
end;

end.
