unit uFiltroNumerico;

{ Faz um campo aceitar so numeros, trocando o tratador de mensagens da janela. }

interface

uses
  Windows, Messages, SysUtils, Classes, StdCtrls;

procedure SoNumeros(Campo: TEdit);

implementation

type
  TFiltro = class(TComponent)
  private
    FCampo: TEdit;
    FAnterior: Pointer;
    FNovo: Pointer;
    procedure Tratar(var Msg: TMessage);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

constructor TFiltro.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCampo := TEdit(AOwner);
  FNovo := MakeObjectInstance(Tratar);
  FAnterior := Pointer(SetWindowLongPtr(FCampo.Handle, GWLP_WNDPROC, LONG_PTR(FNovo)));
end;

destructor TFiltro.Destroy;
begin
  FreeObjectInstance(FNovo);
  inherited Destroy;
end;

procedure TFiltro.Tratar(var Msg: TMessage);
begin
  if (Msg.Msg = WM_CHAR) and not CharInSet(Char(Msg.WParam), ['0'..'9', ',', #8]) then
  begin
    Msg.Result := 0;
    Exit;
  end;
  Msg.Result := CallWindowProc(FAnterior, FCampo.Handle, Msg.Msg, Msg.WParam, Msg.LParam);
end;

procedure SoNumeros(Campo: TEdit);
begin
  TFiltro.Create(Campo);
end;

end.
