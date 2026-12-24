unit uProdutos;

{ Cadastro de produtos. O formato do arquivo esta em docs/arquivos.md. }

interface

uses
  SysUtils, Classes;

type
  TProduto = class
  public
    Codigo: Integer;
    Nome: string;
    Unidade: string;
    Preco: Currency;
    Estoque: Integer;
  end;

  TCadastro = class
  private
    FItens: TList;
    function GetItem(Indice: Integer): TProduto;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Limpar;
    procedure Carregar(const Arquivo: string);
    procedure Salvar(const Arquivo: string);
    function Novo: TProduto;
    function Quantidade: Integer;
    property Itens[Indice: Integer]: TProduto read GetItem; default;
  end;

var
  PastaDados: string;

implementation

type
  TTexto1252 = type AnsiString(1252);

  TRegProduto = packed record
    Codigo: Integer;
    Nome: array[0..29] of AnsiChar;
    Unidade: array[0..3] of AnsiChar;
    Preco: Currency;
    Estoque: Integer;
  end;

function LerTexto(const Campo: array of AnsiChar): string;
var
  Texto: TTexto1252;
  Tamanho: Integer;
begin
  Tamanho := 0;
  while (Tamanho < Length(Campo)) and (Campo[Tamanho] <> #0) do
    Inc(Tamanho);
  SetString(Texto, PAnsiChar(@Campo[0]), Tamanho);
  Result := string(Texto);
end;

{ O campo ja deve estar zerado. O ultimo byte fica sempre em zero. }
procedure GravarTexto(var Campo: array of AnsiChar; const Valor: string);
var
  Texto: TTexto1252;
  Tamanho: Integer;
begin
  Texto := TTexto1252(Valor);
  Tamanho := Length(Texto);
  if Tamanho > Length(Campo) - 1 then
    Tamanho := Length(Campo) - 1;
  if Tamanho > 0 then
    Move(Texto[1], Campo[0], Tamanho);
end;

constructor TCadastro.Create;
begin
  inherited Create;
  FItens := TList.Create;
end;

destructor TCadastro.Destroy;
begin
  Limpar;
  FItens.Free;
  inherited Destroy;
end;

procedure TCadastro.Limpar;
var
  I: Integer;
begin
  for I := 0 to FItens.Count - 1 do
    TProduto(FItens[I]).Free;
  FItens.Clear;
end;

function TCadastro.GetItem(Indice: Integer): TProduto;
begin
  Result := TProduto(FItens[Indice]);
end;

function TCadastro.Quantidade: Integer;
begin
  Result := FItens.Count;
end;

function TCadastro.Novo: TProduto;
var
  I, Maior: Integer;
begin
  Maior := 0;
  for I := 0 to Quantidade - 1 do
    if Itens[I].Codigo > Maior then
      Maior := Itens[I].Codigo;
  Result := TProduto.Create;
  Result.Codigo := Maior + 1;
  FItens.Add(Result);
end;

procedure TCadastro.Carregar(const Arquivo: string);
var
  Fluxo: TFileStream;
  Reg: TRegProduto;
  P: TProduto;
begin
  Limpar;
  if not FileExists(Arquivo) then
    Exit;
  Fluxo := TFileStream.Create(Arquivo, fmOpenRead or fmShareDenyWrite);
  try
    while Fluxo.Read(Reg, SizeOf(Reg)) = SizeOf(Reg) do
    begin
      P := TProduto.Create;
      P.Codigo := Reg.Codigo;
      P.Nome := LerTexto(Reg.Nome);
      P.Unidade := LerTexto(Reg.Unidade);
      P.Preco := Reg.Preco;
      P.Estoque := Reg.Estoque;
      FItens.Add(P);
    end;
  finally
    Fluxo.Free;
  end;
end;

procedure TCadastro.Salvar(const Arquivo: string);
var
  Fluxo: TFileStream;
  Reg: TRegProduto;
  I: Integer;
begin
  Fluxo := TFileStream.Create(Arquivo, fmCreate);
  try
    for I := 0 to Quantidade - 1 do
    begin
      FillChar(Reg, SizeOf(Reg), 0);
      Reg.Codigo := Itens[I].Codigo;
      GravarTexto(Reg.Nome, Itens[I].Nome);
      GravarTexto(Reg.Unidade, Itens[I].Unidade);
      Reg.Preco := Itens[I].Preco;
      Reg.Estoque := Itens[I].Estoque;
      Fluxo.WriteBuffer(Reg, SizeOf(Reg));
    end;
  finally
    Fluxo.Free;
  end;
end;

initialization
  PastaDados := ExtractFilePath(ParamStr(0));

end.
