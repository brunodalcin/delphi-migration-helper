unit uPrincipal;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ComCtrls, ExtCtrls,
  Menus, uProdutos, uVenda;

type
  TFormPrincipal = class(TForm)
    MenuPrincipal: TMainMenu;
    MenuRelatorios: TMenuItem;
    MenuTodos: TMenuItem;
    MenuEstoqueBaixo: TMenuItem;
    Painel: TPanel;
    LabelBusca: TLabel;
    EditBusca: TEdit;
    BotaoBuscar: TButton;
    BotaoNovo: TButton;
    BotaoAlterar: TButton;
    BotaoVenda: TButton;
    ListaProdutos: TListView;
    Barra: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure BotaoBuscarClick(Sender: TObject);
    procedure BotaoNovoClick(Sender: TObject);
    procedure BotaoAlterarClick(Sender: TObject);
    procedure BotaoVendaClick(Sender: TObject);
    procedure MenuAcaoClick(Sender: TObject);
    procedure ListaProdutosColumnClick(Sender: TObject; Column: TListColumn);
    procedure ListaProdutosCustomDrawItem(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    { Chamadas pelo nome que esta no Hint do menu }
    procedure MostrarTodos;
    procedure MostrarEstoqueBaixo;
  private
    FCadastro: TCadastro;
    FColuna: Integer;
    FLimite: Integer;
    FBusca: string;
    procedure Preencher;
    procedure PreencherItem(Item: TListItem; Produto: TProduto);
    procedure ProdutoAlterado(var Msg: TMessage); message WM_PRODUTO_ALTERADO;
  end;

var
  FormPrincipal: TFormPrincipal;

implementation

uses uProduto;

{$R *.dfm}

const
  EstoqueMinimo = 10;

type
  TAcao = procedure of object;

function CompararItens(Item1, Item2: TListItem; Parametro: Integer): Integer; stdcall;
var
  A, B: TProduto;
begin
  A := TProduto(Item1.Data);
  B := TProduto(Item2.Data);
  case TFormPrincipal(Parametro).FColuna of
    1: Result := AnsiCompareText(A.Nome, B.Nome);
    2:
      if A.Preco < B.Preco then
        Result := -1
      else
        Result := Ord(A.Preco > B.Preco);
  else
    Result := A.Codigo - B.Codigo;
  end;
end;

procedure TFormPrincipal.FormCreate(Sender: TObject);
begin
  FCadastro := TCadastro.Create;
  FCadastro.Carregar(PastaDados + 'Produtos.dat');
  FLimite := MaxInt;
  Preencher;
end;

procedure TFormPrincipal.FormDestroy(Sender: TObject);
begin
  FCadastro.Free;
end;

procedure TFormPrincipal.PreencherItem(Item: TListItem; Produto: TProduto);
begin
  Item.Data := Produto;
  Item.Caption := IntToStr(Produto.Codigo);
  Item.SubItems.Clear;
  Item.SubItems.Add(Produto.Nome);
  Item.SubItems.Add(FormatFloat('0.00', Produto.Preco));
  Item.SubItems.Add(IntToStr(Produto.Estoque) + ' ' + Produto.Unidade);
end;

procedure TFormPrincipal.Preencher;
var
  I: Integer;
  Produto: TProduto;
begin
  ListaProdutos.Items.BeginUpdate;
  try
    ListaProdutos.Items.Clear;
    for I := 0 to FCadastro.Quantidade - 1 do
    begin
      Produto := FCadastro[I];
      if (Produto.Estoque < FLimite) and ((FBusca = '') or
        (Pos(AnsiUpperCase(FBusca), AnsiUpperCase(Produto.Nome)) > 0)) then
        PreencherItem(ListaProdutos.Items.Add, Produto);
    end;
  finally
    ListaProdutos.Items.EndUpdate;
  end;
  Barra.SimpleText := IntToStr(ListaProdutos.Items.Count) + ' produtos';
end;

procedure TFormPrincipal.BotaoBuscarClick(Sender: TObject);
var
  Texto: array[0..63] of Char;
begin
  GetWindowText(EditBusca.Handle, Texto, SizeOf(Texto));
  FBusca := Trim(Texto);
  Preencher;
end;

procedure TFormPrincipal.MostrarTodos;
begin
  FLimite := MaxInt;
  Preencher;
end;

procedure TFormPrincipal.MostrarEstoqueBaixo;
begin
  FLimite := EstoqueMinimo;
  Preencher;
end;

procedure TFormPrincipal.MenuAcaoClick(Sender: TObject);
var
  Metodo: TMethod;
begin
  Metodo.Data := Self;
  Metodo.Code := MethodAddress(TMenuItem(Sender).Hint);
  if Assigned(Metodo.Code) then
    TAcao(Metodo)();
end;

procedure TFormPrincipal.ListaProdutosColumnClick(Sender: TObject; Column: TListColumn);
begin
  FColuna := Column.Index;
  ListaProdutos.CustomSort(@CompararItens, Integer(Self));
end;

procedure TFormPrincipal.ListaProdutosCustomDrawItem(Sender: TCustomListView; Item: TListItem;
  State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  if TProduto(Item.Data).Estoque < EstoqueMinimo then
    Sender.Canvas.Font.Color := clRed;
end;

procedure TFormPrincipal.BotaoNovoClick(Sender: TObject);
var
  Produto: TProduto;
begin
  Produto := TProduto.Create;
  FormProduto := TFormProduto.Create(Self);
  try
    FormProduto.Mostrar(Produto);
    if FormProduto.ShowModal = mrOk then
    begin
      with FCadastro.Novo do
      begin
        Nome := Produto.Nome;
        Unidade := Produto.Unidade;
        Preco := Produto.Preco;
        Estoque := Produto.Estoque;
      end;
      FCadastro.Salvar(PastaDados + 'Produtos.dat');
      Preencher;
    end;
  finally
    FormProduto.Free;
    Produto.Free;
  end;
end;

procedure TFormPrincipal.BotaoAlterarClick(Sender: TObject);
var
  Item: TListItem;
begin
  Item := ListaProdutos.Selected;
  if Item = nil then
    Exit;
  FormProduto := TFormProduto.Create(Self);
  try
    FormProduto.Mostrar(TProduto(Item.Data));
    if FormProduto.ShowModal = mrOk then
    begin
      PreencherItem(Item, TProduto(Item.Data));
      FCadastro.Salvar(PastaDados + 'Produtos.dat');
    end;
  finally
    FormProduto.Free;
  end;
end;

procedure TFormPrincipal.BotaoVendaClick(Sender: TObject);
begin
  FormVenda := TFormVenda.Create(Self);
  try
    FormVenda.Preparar(FCadastro, Handle);
    FormVenda.ShowModal;
  finally
    FormVenda.Free;
  end;
end;

procedure TFormPrincipal.ProdutoAlterado(var Msg: TMessage);
var
  I: Integer;
  Produto: TProduto;
begin
  Produto := TProduto(Msg.LParam);
  for I := 0 to ListaProdutos.Items.Count - 1 do
    if ListaProdutos.Items[I].Data = Produto then
      PreencherItem(ListaProdutos.Items[I], Produto);
  Barra.SimpleText := 'Estoque atualizado: ' + Produto.Nome;
end;

end.
