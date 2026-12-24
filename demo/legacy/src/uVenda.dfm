object FormVenda: TFormVenda
  Left = 250
  Top = 180
  BorderStyle = bsDialog
  Caption = 'Venda'
  ClientHeight = 430
  ClientWidth = 520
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
  object LabelTotal: TLabel
    Left = 16
    Top = 206
    Caption = 'Total: R$ 0,00'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clNavy
    Font.Height = -16
    Font.Name = 'MS Sans Serif'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object ComboProduto: TComboBox
    Left = 16
    Top = 16
    Width = 280
    Height = 21
    Style = csDropDownList
    ItemHeight = 13
    TabOrder = 0
  end
  object EditQuantidade: TEdit
    Left = 304
    Top = 16
    Width = 60
    Height = 21
    Text = '1'
    TabOrder = 1
  end
  object BotaoAdicionar: TButton
    Left = 376
    Top = 14
    Width = 128
    Height = 25
    Caption = 'Adicionar'
    OnClick = BotaoAdicionarClick
    TabOrder = 2
  end
  object GradeItens: TStringGrid
    Left = 16
    Top = 48
    Width = 488
    Height = 145
    ColCount = 3
    DefaultDrawing = False
    DefaultRowHeight = 20
    FixedCols = 0
    RowCount = 2
    TabOrder = 3
    OnDrawCell = GradeItensDrawCell
    ColWidths = (
      280
      80
      100)
  end
  object BotaoFinalizar: TButton
    Left = 376
    Top = 202
    Width = 128
    Height = 25
    Caption = 'Finalizar venda'
    OnClick = BotaoFinalizarClick
    TabOrder = 4
  end
  object MemoCupom: TMemo
    Left = 16
    Top = 240
    Width = 488
    Height = 175
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -13
    Font.Name = 'Courier New'
    Font.Style = []
    ParentFont = False
    ReadOnly = True
    ScrollBars = ssVertical
    TabOrder = 5
  end
end
