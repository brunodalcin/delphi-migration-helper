unit CadProduto;

interface

type
  TProduto = record
    Descricao: string;
    Unidade: string;
    Preco: Integer;
  end;

procedure IncluirProduto(const Descricao, Unidade: string; Preco: Integer);
function ProcurarProduto(const Descricao: string): Integer;
function TotalPreco: Integer;

implementation

uses SysUtils;

var
  Itens: array of TProduto;

procedure IncluirProduto(const Descricao, Unidade: string; Preco: Integer);
var
  N: Integer;
begin
  if Trim(Descricao) = '' then
    raise Exception.Create('Descricao obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Descricao := Trim(Descricao);
  Itens[N].Unidade := Trim(Unidade);
  Itens[N].Preco := Preco;
end;

function ProcurarProduto(const Descricao: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Descricao, Descricao) then
    begin
      Result := I;
      Exit;
    end;
end;

function TotalPreco: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Preco;
end;

end.
