unit CadCliente;

interface

type
  TCliente = record
    Nome: string;
    Cidade: string;
    Limite: Integer;
  end;

procedure IncluirCliente(const Nome, Cidade: string; Limite: Integer);
function ProcurarCliente(const Nome: string): Integer;
function TotalLimite: Integer;

implementation

uses SysUtils;

var
  Itens: array of TCliente;

procedure IncluirCliente(const Nome, Cidade: string; Limite: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Cidade := Trim(Cidade);
  Itens[N].Limite := Limite;
end;

function ProcurarCliente(const Nome: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Nome, Nome) then
    begin
      Result := I;
      Exit;
    end;
end;

function TotalLimite: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Limite;
end;

end.
