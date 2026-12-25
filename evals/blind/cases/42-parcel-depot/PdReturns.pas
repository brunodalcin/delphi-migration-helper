unit PdReturns;

interface

uses PdParcels;

{ Reads what the terminal brings back in the evening; returns the money that the driver owes }
function ReadReturns(const FileName: string; Table: TParcelTable): Currency;

implementation

uses SysUtils, Classes, PdTypes, PdSignature;

const
  MaxAttempts = 3;

type
  TReturnHead = packed record
    Code: string[13];
    Outcome: Byte;
    SignedBy: string[20];
    SignatureSize: Word;
  end;

procedure Apply(Parcel: TParcel; const Head: TReturnHead; const Signature: string;
  var Cash: Currency);
begin
  if Parcel.State <> psOnRoute then
    raise EDepotError.CreateFmt('Parcel %s was not on route', [Parcel.Code]);
  if Head.Outcome = 1 then
  begin
    if StrokeCount(Signature) = 0 then
      raise EDepotError.CreateFmt('Parcel %s has no signature', [Parcel.Code]);
    Parcel.State := psDelivered;
    Parcel.SignedBy := string(Head.SignedBy);
    Parcel.Signature := Signature;
    Cash := Cash + Parcel.CashOnDelivery;
    Exit;
  end;
  Inc(Parcel.Attempts);
  if Parcel.Attempts >= MaxAttempts then
    Parcel.State := psReturned
  else
    Parcel.State := psReceived;
end;

function ReadReturns(const FileName: string; Table: TParcelTable): Currency;
var
  F: TFileStream;
  Head: TReturnHead;
begin
  Result := 0;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    while F.Position < F.Size do
    begin
      F.ReadBuffer(Head, SizeOf(Head));
      Apply(Table.Get(string(Head.Code)), Head, ReadSignature(F, Head.SignatureSize), Result);
    end;
  finally
    F.Free;
  end;
end;

end.
