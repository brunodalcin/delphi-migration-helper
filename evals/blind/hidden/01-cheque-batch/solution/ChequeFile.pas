unit ChequeFile;

interface

uses ChequeTypes;

procedure WriteChequeFile(const FileName: string; List: TChequeList);
procedure ReadChequeFile(const FileName: string; List: TChequeList);

implementation

uses SysUtils, Classes, TextCheck;

type
  TChequeRec = packed record
    Number: Integer;
    Payee: array[0..MaxPayee] of AnsiChar;
    Branch: array[0..BranchSize - 1] of AnsiChar;
    Cents: Int64;
    Check: Word;
  end;

function CentsOf(Amount: Currency): Int64;
begin
  Result := Round(Amount * 100);
end;

function RecordCheck(Cheque: TCheque): Word;
begin
  Result := CheckOfText(Cheque.Payee + '|' + Cheque.Branch + '|' +
    IntToStr(CentsOf(Cheque.Amount)));
end;

procedure CopyText(const Text: string; Dest: PAnsiChar; MaxLen: Integer);
var
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  if Length(Raw) < MaxLen then
    MaxLen := Length(Raw);
  if MaxLen > 0 then
    Move(Raw[1], Dest^, MaxLen);
end;

procedure WriteChequeFile(const FileName: string; List: TChequeList);
var
  F: TFileStream;
  Rec: TChequeRec;
  I: Integer;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    for I := 0 to List.Count - 1 do
    begin
      FillChar(Rec, SizeOf(Rec), 0);
      Rec.Number := List[I].Number;
      CopyText(List[I].Payee, @Rec.Payee[0], MaxPayee);
      CopyText(List[I].Branch, @Rec.Branch[0], BranchSize);
      Rec.Cents := CentsOf(List[I].Amount);
      Rec.Check := RecordCheck(List[I]);
      F.WriteBuffer(Rec, SizeOf(Rec));
    end;
  finally
    F.Free;
  end;
end;

procedure ReadChequeFile(const FileName: string; List: TChequeList);
var
  F: TFileStream;
  Rec: TChequeRec;
  Branch, Payee: AnsiString;
  Cheque: TCheque;
  I: Integer;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if F.Size mod SizeOf(Rec) <> 0 then
      raise EChequeError.Create('Cheque file is damaged');
    for I := 1 to F.Size div SizeOf(Rec) do
    begin
      F.ReadBuffer(Rec, SizeOf(Rec));
      SetString(Branch, PAnsiChar(@Rec.Branch[0]), BranchSize);
      Payee := PAnsiChar(@Rec.Payee[0]);
      Cheque := TCheque.Create(Rec.Number, string(Payee), string(Branch), Rec.Cents / 100);
      if RecordCheck(Cheque) <> Rec.Check then
      begin
        Cheque.Free;
        raise EChequeError.CreateFmt('Cheque %d was changed', [Rec.Number]);
      end;
      List.Add(Cheque);
    end;
  finally
    F.Free;
  end;
end;

end.
