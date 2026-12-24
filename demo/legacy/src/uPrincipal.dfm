object FormPrincipal: TFormPrincipal
  Left = 250
  Top = 180
  Caption = 'Mercadinho - Produtos'
  ClientHeight = 400
  ClientWidth = 600
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  Menu = MenuPrincipal
  OldCreateOrder = False
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 13
  object Painel: TPanel
    Left = 0
    Top = 0
    Width = 600
    Height = 49
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object LabelBusca: TLabel
      Left = 12
      Top = 17
      Caption = 'Busca'
    end
    object EditBusca: TEdit
      Left = 52
      Top = 13
      Width = 170
      Height = 21
      TabOrder = 0
    end
    object BotaoBuscar: TButton
      Left = 228
      Top = 11
      Width = 75
      Height = 25
      Caption = 'Buscar'
      Default = True
      OnClick = BotaoBuscarClick
      TabOrder = 1
    end
    object BotaoNovo: TButton
      Left = 330
      Top = 11
      Width = 75
      Height = 25
      Caption = 'Novo'
      OnClick = BotaoNovoClick
      TabOrder = 2
    end
    object BotaoAlterar: TButton
      Left = 411
      Top = 11
      Width = 75
      Height = 25
      Caption = 'Alterar'
      OnClick = BotaoAlterarClick
      TabOrder = 3
    end
    object BotaoVenda: TButton
      Left = 492
      Top = 11
      Width = 96
      Height = 25
      Caption = 'Nova venda'
      OnClick = BotaoVendaClick
      TabOrder = 4
    end
  end
  object ListaProdutos: TListView
    Left = 0
    Top = 49
    Width = 600
    Height = 332
    Align = alClient
    Columns = <
        item
          Caption = 'C'#243'digo'
          Width = 70
        end
        item
          Caption = 'Descri'#231#227'o'
          Width = 280
        end
        item
          Alignment = taRightJustify
          Caption = 'Pre'#231'o'
          Width = 90
        end
        item
          Alignment = taRightJustify
          Caption = 'Estoque'
          Width = 110
        end>
    HideSelection = False
    ReadOnly = True
    RowSelect = True
    TabOrder = 1
    ViewStyle = vsReport
    OnColumnClick = ListaProdutosColumnClick
    OnCustomDrawItem = ListaProdutosCustomDrawItem
  end
  object Barra: TStatusBar
    Left = 0
    Top = 381
    Width = 600
    Height = 19
    Panels = <>
    SimplePanel = True
  end
  object MenuPrincipal: TMainMenu
    Left = 520
    Top = 80
    object MenuRelatorios: TMenuItem
      Caption = 'Relat'#243'rios'
      object MenuTodos: TMenuItem
        Caption = 'Todos os produtos'
        Hint = 'MostrarTodos'
        OnClick = MenuAcaoClick
      end
      object MenuEstoqueBaixo: TMenuItem
        Caption = 'Estoque baixo'
        Hint = 'MostrarEstoqueBaixo'
        OnClick = MenuAcaoClick
      end
    end
  end
end
