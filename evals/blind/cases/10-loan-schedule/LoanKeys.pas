unit LoanKeys;

interface

uses LoanTypes;

function FindLoan(Book: TLoanBook; const Code: string): TLoan;

implementation

type
  PCodeKey = ^TCodeKey;
  TCodeKey = packed record
    Office: Integer;
    Serial: Integer;
  end;

function SameKey(const A, B: string): Boolean;
var
  KeyA, KeyB: PCodeKey;
begin
  KeyA := Pointer(A);
  KeyB := Pointer(B);
  Result := (KeyA^.Serial = KeyB^.Serial) and (KeyA^.Office = KeyB^.Office);
end;

function FindLoan(Book: TLoanBook; const Code: string): TLoan;
var
  I: Integer;
begin
  Result := nil;
  if Length(Code) <> SizeOf(TCodeKey) then
    Exit;
  for I := 0 to Book.Count - 1 do
    if SameKey(Book[I].Code, Code) then
    begin
      Result := Book[I];
      Break;
    end;
end;

end.
