unit CadFornecedor;

interface

type
  TFornecedor = record
    Razao: string;
    Cidade: string;
    Prazo: Integer;
  end;

procedure IncluirFornecedor(const Razao, Cidade: string; Prazo: Integer);
function ProcurarFornecedor(const Razao: string): Integer;
function MaiorPrazo: Integer;

implementation

uses SysUtils;

var
  Itens: array of TFornecedor;

procedure IncluirFornecedor(const Razao, Cidade: string; Prazo: Integer);
var
  N: Integer;
begin
  if Trim(Razao) = '' then
    raise Exception.Create('Razao obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Razao := Trim(Razao);
  Itens[N].Cidade := Trim(Cidade);
  Itens[N].Prazo := Prazo;
end;

function ProcurarFornecedor(const Razao: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Razao, Razao) then
    begin
      Result := I;
      Exit;
    end;
end;

function MaiorPrazo: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Prazo > Result then
      Result := Itens[I].Prazo;
end;

end.
