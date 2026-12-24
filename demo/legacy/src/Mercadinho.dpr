program Mercadinho;

uses
  Forms,
  Controls,
  uProdutos in 'uProdutos.pas',
  uSenha in 'uSenha.pas',
  uCupom in 'uCupom.pas',
  uFiltroNumerico in 'uFiltroNumerico.pas',
  uLogin in 'uLogin.pas' {FormLogin},
  uPrincipal in 'uPrincipal.pas' {FormPrincipal},
  uProduto in 'uProduto.pas' {FormProduto},
  uVenda in 'uVenda.pas' {FormVenda};

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Mercadinho';
  FormLogin := TFormLogin.Create(nil);
  try
    if FormLogin.ShowModal <> mrOk then
      Exit;
  finally
    FormLogin.Free;
  end;
  Application.CreateForm(TFormPrincipal, FormPrincipal);
  Application.Run;
end.
