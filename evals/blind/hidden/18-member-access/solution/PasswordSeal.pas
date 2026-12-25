unit PasswordSeal;

interface

function SealOf(Number: Integer; const Password: string): string;
function SameSeal(const Seal1, Seal2: string): Boolean;

implementation

uses SysUtils, IdGlobal, IdHashMessageDigest;

function SealOf(Number: Integer; const Password: string): string;
begin
  with TIdHashMessageDigest5.Create do
  try
    Result := LowerCase(HashStringAsHex(IntToStr(Number) + ':' + Password,
      IndyTextEncoding(1252)));
  finally
    Free;
  end;
end;

function SameSeal(const Seal1, Seal2: string): Boolean;
begin
  Result := (Length(Seal1) = 32) and SameText(Seal1, Seal2);
end;

end.
