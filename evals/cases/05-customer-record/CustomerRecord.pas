unit CustomerRecord;

interface

procedure SaveCustomer(const FileName, Name, Code: string; Credit: Integer);
procedure LoadCustomer(const FileName: string; out Name, Code: string; out Credit: Integer);

implementation

uses SysUtils, Classes;

type
  TCustomerRec = packed record
    Name: array[0..19] of Char;
    Code: array[0..3] of Char;
    Credit: Integer;
  end;

procedure SaveCustomer(const FileName, Name, Code: string; Credit: Integer);
var
  Rec: TCustomerRec;
  F: TFileStream;
begin
  FillChar(Rec, SizeOf(Rec), 0);
  StrPLCopy(@Rec.Name[0], Name, SizeOf(Rec.Name) - 1);
  Move(Code[1], Rec.Code, SizeOf(Rec.Code));
  Rec.Credit := Credit;
  F := TFileStream.Create(FileName, fmCreate);
  try
    F.WriteBuffer(Rec, SizeOf(Rec));
  finally
    F.Free;
  end;
end;

procedure LoadCustomer(const FileName: string; out Name, Code: string; out Credit: Integer);
var
  Rec: TCustomerRec;
  F: TFileStream;
begin
  F := TFileStream.Create(FileName, fmOpenRead);
  try
    F.ReadBuffer(Rec, SizeOf(Rec));
  finally
    F.Free;
  end;
  Name := PChar(@Rec.Name[0]);
  SetString(Code, PChar(@Rec.Code[0]), SizeOf(Rec.Code));
  Credit := Rec.Credit;
end;

end.
