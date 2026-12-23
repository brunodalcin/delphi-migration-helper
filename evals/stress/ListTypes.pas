unit ListTypes;
{ The list types of Classes as Delphi 7 declares them or, with MODERN, as Delphi 13 does. }
interface
uses Classes;
type
{$IFDEF MODERN}
  TPointerList = array of Pointer;
{$ELSE}
  TPointerList = array[0..MaxInt div 16 - 1] of Pointer;
{$ENDIF}
  PPointerList = ^TPointerList;
{$IFDEF MODERN}
  TItems = TPointerList;
{$ELSE}
  TItems = PPointerList;
{$ENDIF}
  TList = class(Classes.TList)
  private
    function GetItems: TItems;
  public
    property List: TItems read GetItems;
  end;
implementation

function TList.GetItems: TItems;
{$IFDEF MODERN}
var I: Integer;
begin
  SetLength(Result, Count);
  for I := 0 to Count - 1 do Result[I] := Items[I];
end;
{$ELSE}
begin
  Result := PPointerList(inherited List);
end;
{$ENDIF}

end.
