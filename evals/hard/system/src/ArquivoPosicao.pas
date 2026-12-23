unit ArquivoPosicao;

interface

uses TiposBase;

procedure GravarPosicao(const Arquivo: string; Produto: TRefItem; Quantidade, Lote: Integer);

implementation

uses SysUtils, Classes;

type
  TPosicaoRec = packed record
    Produto: TRefItem;
    Quantidade: Integer;
    Lote: Integer;
  end;

procedure GravarPosicao(const Arquivo: string; Produto: TRefItem; Quantidade, Lote: Integer);
var
  F: TFileStream;
  R: TPosicaoRec;
begin
  R.Produto := Produto;
  R.Quantidade := Quantidade;
  R.Lote := Lote;
  F := TFileStream.Create(Arquivo, fmCreate);
  try
    F.WriteBuffer(R, SizeOf(R));
  finally
    F.Free;
  end;
end;

end.
