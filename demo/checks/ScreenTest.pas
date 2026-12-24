unit ScreenTest;

{ Opens the real screens, types, clicks and reads what they show. One scenario per process:
  PROGRAM scenario data_folder. Writes result.txt in the data folder. }

interface

procedure RunScenario;

implementation

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls, Vcl.ComCtrls, Vcl.Grids, Vcl.Menus, Vcl.ExtCtrls,
  uProdutos, uLogin, uPrincipal, uProduto, uVenda;

type
  TModalStep = reference to procedure(Form: TForm);

  TGuard = class
    Timer: TTimer;
    Wanted: string;
    Step: TModalStep;
    Done: Boolean;
    procedure Tick(Sender: TObject);
    procedure Failure(Sender: TObject; E: Exception);
  end;

var
  Folder: string;
  Guard: TGuard;

procedure Finish(const Text: string; Code: Integer);
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  Lines.Add(Text);
  Lines.SaveToFile(Folder + 'result.txt', TEncoding.UTF8);
  ExitProcess(Code);
end;

procedure Same(const What, Got, Wanted: string);
begin
  if Got <> Wanted then
    Finish(What + ': got "' + Got + '", expected "' + Wanted + '"', 1);
end;

procedure TGuard.Failure(Sender: TObject; E: Exception);
begin
  Finish(E.ClassName + ': ' + E.Message, 1);
end;

procedure TGuard.Tick(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to Screen.FormCount - 1 do
    if Screen.Forms[I].Visible and SameText(Screen.Forms[I].ClassName, Wanted) then
    begin
      Timer.Enabled := False;
      Done := True;
      Step(Screen.Forms[I]);
      if Screen.Forms[I].ModalResult = mrNone then
        Screen.Forms[I].ModalResult := mrCancel;
      Exit;
    end;
end;

{ Clicks a button that opens a modal screen, and runs Step while that screen is open. }
procedure ClickModal(Button: TButton; const Wanted: string; const Step: TModalStep);
begin
  Guard.Wanted := Wanted;
  Guard.Step := Step;
  Guard.Done := False;
  Guard.Timer.Enabled := True;
  Button.Click;
  if not Guard.Done then
    Finish('the screen ' + Wanted + ' did not open', 1);
end;

function Part(Form: TForm; const Name: string): TComponent;
begin
  Result := Form.FindComponent(Name);
  if Result = nil then
    Finish('no component ' + Name, 1);
end;

function Edit(Form: TForm; const Name: string): TEdit;
begin
  Result := Part(Form, Name) as TEdit;
end;

function Button(Form: TForm; const Name: string): TButton;
begin
  Result := Part(Form, Name) as TButton;
end;

function Main: TFormPrincipal;
begin
  FormPrincipal := TFormPrincipal.Create(Application);
  FormPrincipal.Show;
  Application.ProcessMessages;
  Result := FormPrincipal;
end;

function List: TListView;
begin
  Result := Part(FormPrincipal, 'ListaProdutos') as TListView;
end;

function Codes: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to List.Items.Count - 1 do
    Result := Result + List.Items[I].Caption + ' ';
  Result := Trim(Result);
end;

function Row(const Code: string): TListItem;
begin
  Result := List.FindCaption(0, Code, False, True, False);
  if Result = nil then
    Finish('no product ' + Code, 1);
end;

function RowText(const Code: string): string;
begin
  Result := string.Join('|', Row(Code).SubItems.ToStringArray);
end;

procedure TypeKeys(Target: TEdit; const Text: string);
var
  C: Char;
begin
  Target.Clear;
  for C in Text do
    SendMessage(Target.Handle, WM_CHAR, Ord(C), 1);
end;

procedure DoLogin(const Password: string; Good: Boolean);
begin
  FormLogin := TFormLogin.Create(Application);
  FormLogin.Show;
  Edit(FormLogin, 'EditLogin').Text := 'jos'#$E9;
  Edit(FormLogin, 'EditSenha').Text := Password;
  Button(FormLogin, 'BotaoEntrar').Click;
  if Good then
    Same('entered', BoolToStr(FormLogin.ModalResult = mrOk, True), 'True')
  else
  begin
    Same('entered', BoolToStr(FormLogin.ModalResult = mrOk, True), 'False');
    Same('message', (Part(FormLogin, 'LabelAviso') as TLabel).Caption,
      'Usu'#$E1'rio ou senha incorretos');
  end;
end;

procedure DoList;
begin
  Main;
  Same('codes', Codes, '1 2 3 4 5 6');
  Same('product 1', RowText('1'), 'P'#$E3'o franc'#$EA's|14,90|80 kg');
  Same('product 3', RowText('3'), 'Caf'#$E9' Extra '#$2013' 500g|18,75|5 pct');
  Same('column', List.Columns[1].Caption, 'Descri'#$E7#$E3'o');
end;

procedure DoSort(Column: Integer; const Wanted: string);
begin
  Main;
  List.OnColumnClick(List, List.Columns[Column]);
  Same('order', Codes, Wanted);
end;

procedure Find(const Text, Wanted: string);
begin
  Edit(FormPrincipal, 'EditBusca').Text := Text;
  Button(FormPrincipal, 'BotaoBuscar').Click;
  Same('found for ' + Copy(Text, 1, 12), Codes, Wanted);
end;

procedure DoSearch;
begin
  Main;
  Find('P'#$C3'O', '1 6');
  Find('zzz', '');
  Find('', '1 2 3 4 5 6');
end;

procedure DoLongSearch;
begin
  Main;
  { Only the first 63 letters count, and here they are blanks. }
  Find(StringOfChar(' ', 63) + 'zzz', '1 2 3 4 5 6');
  Find(StringOfChar('x', 3000), '');
  Find('leite', '2');
end;

procedure DoMenu;
begin
  Main;
  (Part(FormPrincipal, 'MenuEstoqueBaixo') as TMenuItem).Click;
  Same('low stock', Codes, '3 5');
  (Part(FormPrincipal, 'MenuTodos') as TMenuItem).Click;
  Same('all', Codes, '1 2 3 4 5 6');
end;

procedure DoEdit;
begin
  Main;
  List.Selected := Row('6');
  ClickModal(Button(FormPrincipal, 'BotaoAlterar'), 'TFormProduto',
    procedure(Form: TForm)
    begin
      Same('name', Edit(Form, 'EditNome').Text, 'P'#$E3'o de a'#$E7#$FA'car');
      Same('price', Edit(Form, 'EditPreco').Text, '7,50');
      Edit(Form, 'EditNome').Text := 'P'#$E3'o de queijo';
      Edit(Form, 'EditPreco').Text := '8,25';
      Button(Form, 'BotaoSalvar').Click;
    end);
  Same('product 6', RowText('6'), 'P'#$E3'o de queijo|8,25|40 un');
end;

procedure DoNew;
begin
  Main;
  ClickModal(Button(FormPrincipal, 'BotaoNovo'), 'TFormProduto',
    procedure(Form: TForm)
    begin
      Edit(Form, 'EditNome').Text := 'Biscoito de coco com a'#$E7#$FA'car e canela';
      Edit(Form, 'EditUnidade').Text := 'caixa';
      Edit(Form, 'EditPreco').Text := '3,10';
      Edit(Form, 'EditEstoque').Text := '12';
      Button(Form, 'BotaoSalvar').Click;
    end);
  Same('codes', Codes, '1 2 3 4 5 6 7');
end;

procedure DoNumbers;
begin
  Main;
  List.Selected := Row('1');
  ClickModal(Button(FormPrincipal, 'BotaoAlterar'), 'TFormProduto',
    procedure(Form: TForm)
    begin
      TypeKeys(Edit(Form, 'EditPreco'), '1a2,'#$E7'5');
      Same('price', Edit(Form, 'EditPreco').Text, '12,5');
      TypeKeys(Edit(Form, 'EditEstoque'), '9x'#8'8');
      Same('stock', Edit(Form, 'EditEstoque').Text, '8');
      TypeKeys(Edit(Form, 'EditNome'), 'a'#$E7);
      Same('name', Edit(Form, 'EditNome').Text, 'a'#$E7);
    end);
end;

procedure DoSale;
begin
  Main;
  ClickModal(Button(FormPrincipal, 'BotaoVenda'), 'TFormVenda',
    procedure(Form: TForm)
    var
      Combo: TComboBox;
      Grid: TStringGrid;
    begin
      Combo := Part(Form, 'ComboProduto') as TComboBox;
      Grid := Part(Form, 'GradeItens') as TStringGrid;
      Combo.ItemIndex := 0;
      TypeKeys(Edit(Form, 'EditQuantidade'), '1x0');
      Button(Form, 'BotaoAdicionar').Click;
      Combo.ItemIndex := 2;
      Edit(Form, 'EditQuantidade').Text := '2';
      Button(Form, 'BotaoAdicionar').Click;
      Same('grid', Grid.Cells[0, 1] + '|' + Grid.Cells[1, 1] + '|' + Grid.Cells[2, 2],
        'P'#$E3'o franc'#$EA's|10|37,50');
      Same('total', (Part(Form, 'LabelTotal') as TLabel).Caption, 'Total: R$ 186,50');
      Button(Form, 'BotaoFinalizar').Click;
      Same('receipt', Copy((Part(Form, 'MemoCupom') as TMemo).Lines[0], 1, 19),
        'MERCADINHO DA PRA'#$C7'A');
    end);
  Application.ProcessMessages;
  Same('stock 1', RowText('1'), 'P'#$E3'o franc'#$EA's|14,90|70 kg');
  Same('stock 3', RowText('3'), 'Caf'#$E9' Extra '#$2013' 500g|18,75|3 pct');
  Same('status', (Part(FormPrincipal, 'Barra') as TStatusBar).SimpleText,
    'Estoque atualizado: Caf'#$E9' Extra '#$2013' 500g');
end;

{$IFDEF WIN64}
{ Uses up the addresses below 4 GB, so that a pointer kept in 32 bits is always wrong. A real
  program gets there by chance, which would make the checks unstable. }
procedure UseLowAddresses;
var
  Info: TMemoryBasicInformation;
  Address, Next: NativeUInt;
begin
  Address := $10000;
  while (Address < $100000000) and
    (VirtualQuery(Pointer(Address), Info, SizeOf(Info)) = SizeOf(Info)) do
  begin
    Next := NativeUInt(Info.BaseAddress) + Info.RegionSize;
    if Info.State = MEM_FREE then
    begin
      Address := (Address + $FFFF) and not NativeUInt($FFFF);
      if Next > $100000000 then
        Next := $100000000;
      if Next > Address then
        VirtualAlloc(Pointer(Address), Next - Address, MEM_RESERVE, PAGE_NOACCESS);
    end;
    Address := Next;
  end;
end;

procedure UseLowHeap;
var
  Size, I: Integer;
begin
  { Blocks already owned by the memory manager are still low: use them up too. }
  for Size := 1 to 40 do
    for I := 1 to 3000 do
      GetMemory(Size * 16);
end;
{$ENDIF}

procedure RunScenario;
var
  Name: string;
begin
  SetErrorMode(SEM_FAILCRITICALERRORS or SEM_NOGPFAULTERRORBOX);
  Name := ParamStr(1);
  Folder := IncludeTrailingPathDelimiter(ParamStr(2));
  {$IFDEF WIN64}
  UseLowAddresses;
  UseLowHeap;
  {$ENDIF}
  FormatSettings.DecimalSeparator := ',';
  Application.Initialize;
  Guard := TGuard.Create;
  Guard.Timer := TTimer.Create(nil);
  Guard.Timer.Enabled := False;
  Guard.Timer.Interval := 50;
  Guard.Timer.OnTimer := Guard.Tick;
  Application.OnException := Guard.Failure;
  PastaDados := Folder;
  try
    if Name = 'login' then DoLogin('ma'#$E7#$E3'2004', True)
    else if Name = 'login-wrong' then DoLogin('maca2004', False)
    else if Name = 'list' then DoList
    else if Name = 'sort-name' then DoSort(1, '4 3 2 6 1 5')
    else if Name = 'sort-price' then DoSort(2, '4 2 6 5 1 3')
    else if Name = 'search' then DoSearch
    else if Name = 'search-long' then DoLongSearch
    else if Name = 'menu' then DoMenu
    else if Name = 'edit' then DoEdit
    else if Name = 'new' then DoNew
    else if Name = 'numbers' then DoNumbers
    else if Name = 'sale' then DoSale
    else Finish('unknown scenario', 2);
  except
    on E: Exception do
      Finish(E.ClassName + ': ' + E.Message, 1);
  end;
  Finish('pass', 0);
end;

end.
