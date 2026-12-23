unit CadDeposito;

interface

type
  TDeposito = record
    Nome: string;
    Rua: string;
    Capacidade: Integer;
  end;

procedure IncluirDeposito(const Nome, Rua: string; Capacidade: Integer);
function ProcurarDeposito(const Nome: string): Integer;
function TotalCapacidade: Integer;

implementation

uses SysUtils;

var
  Itens: array of TDeposito;

procedure IncluirDeposito(const Nome, Rua: string; Capacidade: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Rua := Trim(Rua);
  Itens[N].Capacidade := Capacidade;
end;

function ProcurarDeposito(const Nome: string): Integer;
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

function TotalCapacidade: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Capacidade;
end;

end.
