unit CgTypes;

interface

uses SysUtils;

type
  ECargoError = class(Exception);

  TContainerStatus = (csLoaded, csDeclared, csReleased, csHeld, csRefused);

  { Weights are in kilograms, amounts in cents }
  TGoods = record
    Code: string;
    Text: string;
    Packages: Integer;
    Weight: Integer;
    Value: Int64;
  end;

  TGoodsList = array of TGoods;

const
  StatusTexts: array[TContainerStatus] of string = ('loaded', 'declared', 'released', 'held',
    'refused');

function AmountText(Cents: Int64): string;
function NextField(var Line: string): string;

implementation

function AmountText(Cents: Int64): string;
begin
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

function NextField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos(';', Line + ';');
  Result := Trim(Copy(Line, 1, P - 1));
  Delete(Line, 1, P);
end;

end.
