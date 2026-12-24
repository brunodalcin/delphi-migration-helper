program LogicTest;

{ The units without screens, for Free Pascal. LogicTest data_folder reads the two data files,
  writes the products again to Copia.dat, and writes a receipt to Cupom.prn. }

{$APPTYPE CONSOLE}

uses SysUtils, Classes, uProdutos, uSenha, uCupom;

var
  Folder: string;
  List: TCadastro;
  Lines: TStringList;
begin
  Folder := ParamStr(1) + '\';
  DecimalSeparator := ',';
  if not SenhaConfere(Folder + 'Usuarios.dat', 'maria', 'ma'#$E7#$E3'2004') then
    Halt(3);
  List := TCadastro.Create;
  Lines := TStringList.Create;
  List.Carregar(Folder + 'Produtos.dat');
  List.Salvar(Folder + 'Copia.dat');
  Lines.Add(LinhaItem(List[0].Nome, 10, List[0].Preco * 10));
  Lines.Add(LinhaItem(List[2].Nome, 2, List[2].Preco * 2));
  GravarCupom(Folder + 'Cupom.prn', MontarCupom(Lines, 186.5));
  Lines.Free;
  List.Free;
end.
