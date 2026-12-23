unit CadTransportadora;

interface

type
  TTransportadora = record
    Nome: string;
    Placa: string;
    Frete: Integer;
  end;

procedure IncluirTransportadora(const Nome, Placa: string; Frete: Integer);
function ProcurarTransportadora(const Nome: string): Integer;
function TotalFrete: Integer;

implementation

uses SysUtils;

var
  Itens: array of TTransportadora;

procedure IncluirTransportadora(const Nome, Placa: string; Frete: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Placa := Trim(Placa);
  Itens[N].Frete := Frete;
end;

function ProcurarTransportadora(const Nome: string): Integer;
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

function TotalFrete: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Frete;
end;

end.
