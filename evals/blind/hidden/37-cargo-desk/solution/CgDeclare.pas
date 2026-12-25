unit CgDeclare;

interface

uses CgManifest, CgTariff, CgCountries, CgNotify;

{ Writes the declaration of everything that was not declared before, and returns the number of
  containers. The file is described in docs/customs-files.md }
function WriteDeclaration(const FileName: string; Manifest: TManifest; Tariff: TTariff;
  Countries: TCountries; News: TStatusNews): Integer;

implementation

uses SysUtils, Classes, CgTypes, CgText, CgDuty, CgEbcdic;

const
  CardSize = 80;

type
  TCardWriter = class
  private
    FStream: TStream;
    FCards: Integer;
    procedure Write(const Card: string);
  public
    constructor Create(AStream: TStream);
    procedure Header(Manifest: TManifest);
    procedure Container(Item: TContainer; const Duty: TDutyResult);
    procedure Goods(const Item: TGoods; Number: Integer);
    procedure Trailer(Containers: Integer);
  end;

constructor TCardWriter.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

procedure TCardWriter.Write(const Card: string);
var
  Line: string;
  Bytes: array[1..CardSize] of Byte;
  I: Integer;
begin
  Line := ToEbcdic(PadRight(Card, CardSize));
  for I := 1 to CardSize do
    Bytes[I] := Ord(Line[I]);
  FStream.WriteBuffer(Bytes, CardSize);
  Inc(FCards);
end;

procedure TCardWriter.Header(Manifest: TManifest);
begin
  Write('H' + PadRight(PlainText(Manifest.Ship), 30) + PadRight(PlainText(Manifest.Voyage), 10));
end;

procedure TCardWriter.Container(Item: TContainer; const Duty: TDutyResult);
begin
  Write('C' + Item.Number + PadRight(PlainText(Item.Consignee), 28) + Item.Origin +
    ZeroPad(Item.Weight, 6) + ZeroPad(Item.Packages, 5) + ZeroPad(Duty.Value, 11) +
    ZeroPad(Duty.Duty, 8) + ZeroPad(Duty.Tax, 8));
end;

procedure TCardWriter.Goods(const Item: TGoods; Number: Integer);
begin
  Write('G' + ZeroPad(Number, 3) + PadRight(Item.Code, 8) + PadRight(PlainText(Item.Text), 40) +
    ZeroPad(Item.Packages, 5) + ZeroPad(Item.Weight, 6) + ZeroPad(Item.Value, 11));
end;

procedure TCardWriter.Trailer(Containers: Integer);
begin
  Write('T' + ZeroPad(Containers, 5) + ZeroPad(FCards + 1, 6));
end;

function WriteDeclaration(const FileName: string; Manifest: TManifest; Tariff: TTariff;
  Countries: TCountries; News: TStatusNews): Integer;
var
  F: TFileStream;
  Cards: TCardWriter;
  I, J: Integer;
begin
  Result := 0;
  F := TFileStream.Create(FileName, fmCreate);
  try
    Cards := TCardWriter.Create(F);
    try
      Cards.Header(Manifest);
      for I := 0 to Manifest.Count - 1 do
      begin
        if Manifest[I].Status <> csLoaded then
          Continue;
        Cards.Container(Manifest[I], DutyOf(Manifest[I], Tariff, Countries));
        for J := 0 to High(Manifest[I].Goods) do
          Cards.Goods(Manifest[I].Goods[J], J + 1);
        News.Change(Manifest[I], csDeclared);
        Inc(Result);
      end;
      Cards.Trailer(Result);
    finally
      Cards.Free;
    end;
  finally
    F.Free;
  end;
end;

end.
