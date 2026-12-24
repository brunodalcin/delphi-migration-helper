program TesteArquivos;

{$APPTYPE CONSOLE}

{ Confere byte a byte os arquivos descritos em docs/arquivos.md e docs/impressora.md. }

uses
  SysUtils, Classes,
  uProdutos in '..\src\uProdutos.pas',
  uSenha in '..\src\uSenha.pas',
  uCupom in '..\src\uCupom.pas';

const
  Arquivo = 'teste_mercadinho.tmp';

var
  Falhas: Integer;

procedure Conferir(Certo: Boolean; const Nome: string);
begin
  if not Certo then
  begin
    Inc(Falhas);
    Writeln('FALHOU: ', Nome);
  end;
end;

function LerHex: string;
var
  Fluxo: TFileStream;
  B: Byte;
begin
  Result := '';
  Fluxo := TFileStream.Create(Arquivo, fmOpenRead);
  try
    while Fluxo.Read(B, 1) = 1 do
      Result := Result + IntToHex(B, 2);
  finally
    Fluxo.Free;
  end;
end;

procedure GravarHex(const Hex: string);
var
  Fluxo: TFileStream;
  I: Integer;
  B: Byte;
begin
  Fluxo := TFileStream.Create(Arquivo, fmCreate);
  try
    for I := 0 to Length(Hex) div 2 - 1 do
    begin
      B := StrToInt('$' + Copy(Hex, I * 2 + 1, 2));
      Fluxo.WriteBuffer(B, 1);
    end;
  finally
    Fluxo.Free;
  end;
end;

function Repetir(const Texto: string; Vezes: Integer): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Vezes do
    Result := Result + Texto;
end;

procedure TestarProdutos;
var
  C: TCadastro;
  P: TProduto;
  Preco: Currency;
  Hex: string;
begin
  { codigo 7, nome 'Ma' + cedilha + a til + euro, 'kg', preco 12,3456, estoque 5 }
  Hex := '07000000' + '4D61E7E380' + Repetir('00', 25) + '6B670000' +
    '40E2010000000000' + '05000000';
  GravarHex(Hex);
  C := TCadastro.Create;
  try
    C.Carregar(Arquivo);
    Conferir(C.Quantidade = 1, 'produtos: quantidade');
    if C.Quantidade <> 1 then
      Exit;
    Preco := 12.3456;
    Conferir(C[0].Codigo = 7, 'produtos: codigo');
    Conferir(C[0].Nome = 'Ma'#$00E7#$00E3#$20AC, 'produtos: nome');
    Conferir(C[0].Unidade = 'kg', 'produtos: unidade');
    Conferir(C[0].Preco = Preco, 'produtos: preco');
    Conferir(C[0].Estoque = 5, 'produtos: estoque');
    P := C.Novo;
    Conferir(P.Codigo = 8, 'produtos: codigo novo');
    P.Nome := Repetir(#$00E7, 35);
    P.Unidade := 'caixa';
    P.Preco := 1;
    P.Estoque := -1;
    C.Salvar(Arquivo);
  finally
    C.Free;
  end;
  Hex := Hex + '08000000' + Repetir('E7', 29) + '00' + '63616900' +
    '1027000000000000' + 'FFFFFFFF';
  Conferir(LerHex = Hex, 'produtos: bytes gravados');
end;

procedure TestarSenhas;
var
  Acentos: string;
begin
  { Codigos esperados calculados por fora, em Python }
  Acentos := 'ma'#$00E7#$00E3#$20AC;
  Conferir(CodigoSenha('') = $00015050, 'senha: vazia');
  Conferir(CodigoSenha('1234') = $4E555048, 'senha: numeros');
  Conferir(CodigoSenha(Acentos) = $18065067, 'senha: acentos');
  Conferir(CodigoSenha(Repetir(#$00E7, 19) + 'abc') = $000150A1, 'senha: mais de 20 letras');
  { 'ana' com senha 1234, e 'Joao' com til com senha acentuada }
  GravarHex('03616E61' + Repetir('00', 12) + '4850554E' +
    '044A6FE36F' + Repetir('00', 11) + '67500618');
  Conferir(SenhaConfere(Arquivo, 'ANA', '1234'), 'login: ana');
  Conferir(not SenhaConfere(Arquivo, 'ana', '1235'), 'login: senha errada');
  Conferir(SenhaConfere(Arquivo, 'Jo'#$00E3'o', Acentos), 'login: com acento');
  Conferir(not SenhaConfere(Arquivo, 'maria', '1234'), 'login: usuario inexistente');
end;

procedure TestarCupom;
var
  Linhas: TStringList;
  Texto, Linha: string;
begin
  { 97 + 231 + 128 + 13 + 10 = 479 = 256 + 223 (DF) }
  GravarCupom(Arquivo, 'a'#$00E7#$20AC#13#10);
  Conferir(LerHex = '1B40' + '0500' + '61E7800D0A' + 'DF', 'cupom: bytes gravados');
  Linha := LinhaItem('P'#$00E3'o franc'#$00EA's', 2, 3.5);
  Conferir(Length(Linha) = 40, 'cupom: largura do item');
  Linhas := TStringList.Create;
  try
    Linhas.Add(Linha);
    Texto := MontarCupom(Linhas, 3.5);
  finally
    Linhas.Free;
  end;
  Conferir(Copy(Texto, 1, 19) = 'MERCADINHO DA PRA'#$00C7'A', 'cupom: titulo');
  Conferir(Length(Texto) = 5 * 42, 'cupom: 5 linhas de 40 colunas');
  GravarCupom(Arquivo, Texto);
  { 2 + 2 + 210 + 1 bytes }
  Conferir(Length(LerHex) = 215 * 2, 'cupom: tamanho do arquivo');
  Conferir(Copy(LerHex, 1, 8) = '1B40D200', 'cupom: inicio');
  Conferir(Copy(LerHex, 9 + 17 * 2, 2) = 'C7', 'cupom: cedilha do titulo');
end;

begin
  Conferir(SizeOf(Char) = 2, 'o teste precisa de Char com 2 bytes');
  TestarProdutos;
  TestarSenhas;
  TestarCupom;
  DeleteFile(Arquivo);
  if Falhas > 0 then
    Halt(1);
  Writeln('OK');
end.
