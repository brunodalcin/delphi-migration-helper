unit CadBanco;

interface

type
  TBanco = record
    Nome: string;
    Agencia: string;
    Conta: Integer;
  end;

procedure IncluirBanco(const Nome, Agencia: string; Conta: Integer);
function ProcurarBanco(const Nome: string): Integer;
function TotalConta: Integer;

implementation

uses SysUtils;

var
  Itens: array of TBanco;

procedure IncluirBanco(const Nome, Agencia: string; Conta: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Agencia := Trim(Agencia);
  Itens[N].Conta := Conta;
end;

function ProcurarBanco(const Nome: string): Integer;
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

function TotalConta: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Conta;
end;

end.
