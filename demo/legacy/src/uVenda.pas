unit uVenda;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, Grids, uProdutos;

type
  TFormVenda = class(TForm)
    ComboProduto: TComboBox;
    EditQuantidade: TEdit;
    BotaoAdicionar: TButton;
    GradeItens: TStringGrid;
    LabelTotal: TLabel;
    BotaoFinalizar: TButton;
    MemoCupom: TMemo;
    procedure FormShow(Sender: TObject);
    procedure BotaoAdicionarClick(Sender: TObject);
    procedure BotaoFinalizarClick(Sender: TObject);
    procedure GradeItensDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect;
      State: TGridDrawState);
  private
    FCadastro: TCadastro;
    FItens: Integer;
    FTotal: Currency;
    FAvisar: HWND;
  public
    procedure Preparar(Cadastro: TCadastro; Avisar: HWND);
  end;

const
  WM_PRODUTO_ALTERADO = WM_USER + 100;

var
  FormVenda: TFormVenda;

implementation

uses uCupom, uFiltroNumerico;

{$R *.dfm}

procedure TFormVenda.Preparar(Cadastro: TCadastro; Avisar: HWND);
var
  I: Integer;
begin
  FCadastro := Cadastro;
  FAvisar := Avisar;
  for I := 0 to Cadastro.Quantidade - 1 do
    ComboProduto.Items.AddObject(Cadastro[I].Nome, Cadastro[I]);
  GradeItens.Cells[0, 0] := 'Produto';
  GradeItens.Cells[1, 0] := 'Qtd.';
  GradeItens.Cells[2, 0] := 'Valor';
end;

procedure TFormVenda.FormShow(Sender: TObject);
begin
  SoNumeros(EditQuantidade);
end;

procedure TFormVenda.BotaoAdicionarClick(Sender: TObject);
var
  Produto: TProduto;
  Quantidade: Integer;
begin
  if ComboProduto.ItemIndex < 0 then
    Exit;
  Produto := TProduto(ComboProduto.Items.Objects[ComboProduto.ItemIndex]);
  Quantidade := StrToIntDef(EditQuantidade.Text, 0);
  if Quantidade <= 0 then
    Exit;
  Inc(FItens);
  GradeItens.RowCount := FItens + 1;
  GradeItens.Objects[0, FItens] := Produto;
  GradeItens.Cells[0, FItens] := Produto.Nome;
  GradeItens.Cells[1, FItens] := IntToStr(Quantidade);
  GradeItens.Cells[2, FItens] := FormatFloat('0.00', Produto.Preco * Quantidade);
  FTotal := FTotal + Produto.Preco * Quantidade;
  LabelTotal.Caption := 'Total: R$ ' + FormatFloat('0.00', FTotal);
end;

procedure TFormVenda.BotaoFinalizarClick(Sender: TObject);
var
  Linhas: TStringList;
  Produto: TProduto;
  I, Quantidade: Integer;
  Texto: string;
begin
  if FItens = 0 then
    Exit;
  Linhas := TStringList.Create;
  try
    for I := 1 to FItens do
    begin
      Produto := TProduto(GradeItens.Objects[0, I]);
      Quantidade := StrToInt(GradeItens.Cells[1, I]);
      Linhas.Add(LinhaItem(Produto.Nome, Quantidade, Produto.Preco * Quantidade));
      Dec(Produto.Estoque, Quantidade);
      PostMessage(FAvisar, WM_PRODUTO_ALTERADO, 0, Integer(Produto));
    end;
    Texto := MontarCupom(Linhas, FTotal);
  finally
    Linhas.Free;
  end;
  MemoCupom.Text := Texto;
  GravarCupom(PastaDados + 'Cupom.prn', Texto);
  FCadastro.Salvar(PastaDados + 'Produtos.dat');
  BotaoFinalizar.Enabled := False;
  BotaoAdicionar.Enabled := False;
end;

procedure TFormVenda.GradeItensDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect;
  State: TGridDrawState);
var
  Texto: string;
  Alinhar: Integer;
begin
  Texto := GradeItens.Cells[ACol, ARow];
  Alinhar := DT_LEFT;
  if ACol > 0 then
    Alinhar := DT_RIGHT;
  GradeItens.Canvas.FillRect(Rect);
  InflateRect(Rect, -4, -2);
  DrawText(GradeItens.Canvas.Handle, PChar(Texto), Length(Texto), Rect,
    Alinhar or DT_SINGLELINE or DT_VCENTER);
end;

end.
