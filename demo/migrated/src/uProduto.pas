unit uProduto;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, uProdutos;

type
  TFormProduto = class(TForm)
    LabelNome: TLabel;
    LabelUnidade: TLabel;
    LabelPreco: TLabel;
    LabelEstoque: TLabel;
    EditNome: TEdit;
    EditUnidade: TEdit;
    EditPreco: TEdit;
    EditEstoque: TEdit;
    BotaoSalvar: TButton;
    BotaoCancelar: TButton;
    procedure FormShow(Sender: TObject);
    procedure BotaoSalvarClick(Sender: TObject);
  public
    procedure Mostrar(Produto: TProduto);
  end;

var
  FormProduto: TFormProduto;

implementation

uses uFiltroNumerico;

{$R *.dfm}

procedure TFormProduto.Mostrar(Produto: TProduto);
begin
  Tag := NativeInt(Produto);
  EditNome.Text := Produto.Nome;
  EditUnidade.Text := Produto.Unidade;
  EditPreco.Text := FormatFloat('0.00', Produto.Preco);
  EditEstoque.Text := IntToStr(Produto.Estoque);
end;

procedure TFormProduto.FormShow(Sender: TObject);
begin
  SoNumeros(EditPreco);
  SoNumeros(EditEstoque);
end;

procedure TFormProduto.BotaoSalvarClick(Sender: TObject);
var
  Produto: TProduto;
begin
  Produto := TProduto(Tag);
  Produto.Nome := EditNome.Text;
  Produto.Unidade := EditUnidade.Text;
  Produto.Preco := StrToCurr(EditPreco.Text);
  Produto.Estoque := StrToInt(EditEstoque.Text);
  ModalResult := mrOk;
end;

end.
