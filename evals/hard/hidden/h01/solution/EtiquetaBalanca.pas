unit EtiquetaBalanca;

interface

procedure GravarEtiqueta(const Arquivo, Descricao: string; PrecoCentavos: Integer);

implementation

uses SysUtils, Classes;

type
  TTexto1252 = type AnsiString(1252);

procedure GravarEtiqueta(const Arquivo, Descricao: string; PrecoCentavos: Integer);
var
  F: TFileStream;
  Linha: string;
  Bytes: TTexto1252;
begin
  Linha := Copy(Descricao, 1, 20);
  while Length(Linha) < 20 do
    Linha := Linha + ' ';
  Linha := Linha + Format('%.8d', [PrecoCentavos]);
  Bytes := TTexto1252(Linha);
  F := TFileStream.Create(Arquivo, fmCreate);
  try
    F.WriteBuffer(Bytes[1], Length(Bytes));
  finally
    F.Free;
  end;
end;

end.
