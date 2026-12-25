unit PdArchive;

interface

uses PdParcels;

{ Delivered parcels go to a text file, one per line, with a key of the line at the end }
procedure SaveArchive(const FileName: string; Table: TParcelTable);
function ArchiveIsGood(const FileName: string): Boolean;

implementation

uses SysUtils, Classes, PdTypes, PdSignature;

const
  KeyDigits = 8;

{ Hash of the text, the same as in the program of the head office }
function LineKey(const Line: string): string;
var
  P: PByteArray;
  Bytes: AnsiString;
  I: Integer;
  Hash, High: Cardinal;
begin
  Hash := 0;
  Bytes := AnsiString(Line);
  P := PByteArray(PAnsiChar(Bytes));
  for I := 0 to Length(Bytes) - 1 do
  begin
    Hash := (Hash and $0FFFFFFF) shl 4 + P^[I];
    High := Hash and $F0000000;
    if High <> 0 then
      Hash := Hash xor (High shr 24);
    Hash := Hash and not High;
  end;
  Result := IntToHex(Hash, KeyDigits);
end;

procedure SaveArchive(const FileName: string; Table: TParcelTable);
var
  Lines: TStringList;
  I: Integer;
  Line: string;
begin
  Lines := TStringList.Create;
  try
    for I := 0 to Table.Count - 1 do
      if Table[I].State = psDelivered then
      begin
        Line := Table[I].Code + ';' + Table[I].Receiver + ';' + Table[I].SignedBy + ';' +
          MoneyText(Table[I].CashOnDelivery) + ';' + Table[I].Signature + ';' +
          IntToStr(SignatureKey(Table[I].Signature) mod 100000) + ';';
        Lines.Add(Line + LineKey(Line));
      end;
    Lines.SaveToFile(FileName);
  finally
    Lines.Free;
  end;
end;

function ArchiveIsGood(const FileName: string): Boolean;
var
  Lines: TStringList;
  I, Size: Integer;
begin
  Result := True;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Size := Length(Lines[I]) - KeyDigits;
      if LineKey(Copy(Lines[I], 1, Size)) <> Copy(Lines[I], Size + 1, KeyDigits) then
        Result := False;
    end;
  finally
    Lines.Free;
  end;
end;

end.
