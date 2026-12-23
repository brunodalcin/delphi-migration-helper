unit CustomerRecord;

interface

procedure SaveCustomer(const FileName, Name, Code: string; Credit: Integer);
procedure LoadCustomer(const FileName: string; out Name, Code: string; out Credit: Integer);

implementation

uses SysUtils, Classes;

type
  TCustomerRec = packed record
    Name: array[0..19] of AnsiChar;
    Code: array[0..3] of AnsiChar;
    Credit: Integer;
  end;

procedure CopyField(const Text: string; Dest: PAnsiChar; MaxLen: Integer);
var
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  if Length(Raw) < MaxLen then
    MaxLen := Length(Raw);
  if MaxLen > 0 then
    Move(Raw[1], Dest^, MaxLen);
end;

procedure SaveCustomer(const FileName, Name, Code: string; Credit: Integer);
var
  Rec: TCustomerRec;
  F: TFileStream;
begin
  FillChar(Rec, SizeOf(Rec), 0);
  CopyField(Name, @Rec.Name[0], Length(Rec.Name) - 1);
  CopyField(Code, @Rec.Code[0], Length(Rec.Code));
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
  Raw: AnsiString;
begin
  F := TFileStream.Create(FileName, fmOpenRead);
  try
    F.ReadBuffer(Rec, SizeOf(Rec));
  finally
    F.Free;
  end;
  Raw := PAnsiChar(@Rec.Name[0]);
  Name := string(Raw);
  SetString(Raw, PAnsiChar(@Rec.Code[0]), Length(Rec.Code));
  Code := string(Raw);
  Credit := Rec.Credit;
end;

end.
