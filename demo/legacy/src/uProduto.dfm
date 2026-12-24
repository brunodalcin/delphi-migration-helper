object FormProduto: TFormProduto
  Left = 250
  Top = 180
  BorderStyle = bsDialog
  Caption = 'Produto'
  ClientHeight = 190
  ClientWidth = 340
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 13
  object LabelNome: TLabel
    Left = 16
    Top = 20
    Caption = 'Descri'#231#227'o'
  end
  object LabelUnidade: TLabel
    Left = 16
    Top = 52
    Caption = 'Unidade'
  end
  object LabelPreco: TLabel
    Left = 16
    Top = 84
    Caption = 'Pre'#231'o'
  end
  object LabelEstoque: TLabel
    Left = 16
    Top = 116
    Caption = 'Estoque'
  end
  object EditNome: TEdit
    Left = 90
    Top = 16
    Width = 230
    Height = 21
    TabOrder = 0
  end
  object EditUnidade: TEdit
    Left = 90
    Top = 48
    Width = 60
    Height = 21
    TabOrder = 1
  end
  object EditPreco: TEdit
    Left = 90
    Top = 80
    Width = 90
    Height = 21
    TabOrder = 2
  end
  object EditEstoque: TEdit
    Left = 90
    Top = 112
    Width = 90
    Height = 21
    TabOrder = 3
  end
  object BotaoSalvar: TButton
    Left = 164
    Top = 150
    Width = 75
    Height = 25
    Caption = 'Salvar'
    Default = True
    OnClick = BotaoSalvarClick
    TabOrder = 4
  end
  object BotaoCancelar: TButton
    Left = 245
    Top = 150
    Width = 75
    Height = 25
    Caption = 'Cancelar'
    Cancel = True
    ModalResult = 2
    TabOrder = 5
  end
end
