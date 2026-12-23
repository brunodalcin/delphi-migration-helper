unit ConversaoDos;

interface

function OemParaAnsi(const Texto: string): string;

implementation

function OemParaAnsi(const Texto: string): string;
var
  I: Integer;
begin
  Result := Texto;
  for I := 1 to Length(Result) do
    case Ord(Result[I]) of
      $80: Result[I] := Char($C7);
      $82: Result[I] := Char($E9);
      $83: Result[I] := Char($E2);
      $87: Result[I] := Char($E7);
      $88: Result[I] := Char($EA);
      $93: Result[I] := Char($F4);
      $A0: Result[I] := Char($E1);
      $A1: Result[I] := Char($ED);
      $A2: Result[I] := Char($F3);
      $A3: Result[I] := Char($FA);
      $C6: Result[I] := Char($E3);
      $E4: Result[I] := Char($F5);
    end;
end;

end.
