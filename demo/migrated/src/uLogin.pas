unit uLogin;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls;

type
  TFormLogin = class(TForm)
    LabelLogin: TLabel;
    LabelSenha: TLabel;
    LabelAviso: TLabel;
    EditLogin: TEdit;
    EditSenha: TEdit;
    BotaoEntrar: TButton;
    procedure BotaoEntrarClick(Sender: TObject);
  end;

var
  FormLogin: TFormLogin;

implementation

uses uProdutos, uSenha;

{$R *.dfm}

procedure TFormLogin.BotaoEntrarClick(Sender: TObject);
begin
  if SenhaConfere(PastaDados + 'Usuarios.dat', EditLogin.Text, EditSenha.Text) then
    ModalResult := mrOk
  else
    LabelAviso.Caption := 'Usu'#$00E1'rio ou senha incorretos';
end;

end.
