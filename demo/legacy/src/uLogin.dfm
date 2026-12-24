object FormLogin: TFormLogin
  Left = 250
  Top = 180
  BorderStyle = bsDialog
  Caption = 'Mercadinho - Entrada'
  ClientHeight = 150
  ClientWidth = 280
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  PixelsPerInch = 96
  TextHeight = 13
  object LabelLogin: TLabel
    Left = 16
    Top = 20
    Caption = 'Usu'#225'rio'
  end
  object LabelSenha: TLabel
    Left = 16
    Top = 52
    Caption = 'Senha'
  end
  object LabelAviso: TLabel
    Left = 16
    Top = 84
    Caption = ''
  end
  object EditLogin: TEdit
    Left = 80
    Top = 16
    Width = 180
    Height = 21
    TabOrder = 0
  end
  object EditSenha: TEdit
    Left = 80
    Top = 48
    Width = 180
    Height = 21
    PasswordChar = '*'
    TabOrder = 1
  end
  object BotaoEntrar: TButton
    Left = 185
    Top = 112
    Width = 75
    Height = 25
    Caption = 'Entrar'
    Default = True
    OnClick = BotaoEntrarClick
    TabOrder = 2
  end
end
