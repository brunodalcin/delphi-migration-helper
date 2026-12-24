unit uCupom;

{ Cupom do caixa. O formato do arquivo esta em docs/impressora.md. }

interface

uses
  SysUtils, Classes;

const
  Colunas = 40;

function LinhaItem(const Nome: string; Quantidade: Integer; Valor: Currency): string;
function MontarCupom(Linhas: TStrings; Total: Currency): string;
procedure GravarCupom(const Arquivo, Texto: string);

implementation

type
  TTexto1252 = type AnsiString(1252);

function Completar(const Texto: string; Tamanho: Integer): string;
begin
  Result := Copy(Texto, 1, Tamanho);
  while Length(Result) < Tamanho do
    Result := Result + ' ';
end;

function Direita(const Texto: string; Tamanho: Integer): string;
begin
  Result := Texto;
  while Length(Result) < Tamanho do
    Result := ' ' + Result;
end;

function LinhaItem(const Nome: string; Quantidade: Integer; Valor: Currency): string;
begin
  Result := Completar(Nome, 25) + Direita(IntToStr(Quantidade), 5) +
    Direita(FormatFloat('0.00', Valor), 10);
end;

function MontarCupom(Linhas: TStrings; Total: Currency): string;
var
  I: Integer;
begin
  Result := Completar('MERCADINHO DA PRA'#$00C7'A', Colunas) + #13#10 +
    StringOfChar('-', Colunas) + #13#10;
  for I := 0 to Linhas.Count - 1 do
    Result := Result + Linhas[I] + #13#10;
  Result := Result + StringOfChar('-', Colunas) + #13#10 +
    Completar('TOTAL', 25) + Direita(FormatFloat('0.00', Total), 15) + #13#10;
end;

procedure GravarCupom(const Arquivo, Texto: string);
const
  Inicio: array[0..1] of Byte = (27, 64);
var
  Fluxo: TFileStream;
  Dados: TTexto1252;
  Tamanho: Word;
  Soma: Byte;
  I: Integer;
begin
  Dados := TTexto1252(Texto);
  Tamanho := Length(Dados);
  Soma := 0;
  for I := 1 to Length(Dados) do
    Soma := (Soma + Ord(Dados[I])) and $FF;
  Fluxo := TFileStream.Create(Arquivo, fmCreate);
  try
    Fluxo.WriteBuffer(Inicio, SizeOf(Inicio));
    Fluxo.WriteBuffer(Tamanho, SizeOf(Tamanho));
    if Tamanho > 0 then
      Fluxo.WriteBuffer(Dados[1], Tamanho);
    Fluxo.WriteBuffer(Soma, SizeOf(Soma));
  finally
    Fluxo.Free;
  end;
end;

end.
