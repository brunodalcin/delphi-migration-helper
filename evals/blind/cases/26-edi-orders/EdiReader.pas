unit EdiReader;

interface

uses Classes, EdiTypes, EdiSegment, EdiOrder;

type
  { Takes the ORDERS messages out of an interchange }
  TOrderReader = class
  private
    FSegments: TEdiSegments;
    FMarks: TEdiMarks;
    FOrders: TList;
    FSender: string;
    FReference: string;
    function ReadMessage(Start: Integer): Integer;
    procedure ReadSegment(Order: TPurchaseOrder; var Line: TOrderLine; Segment: TEdiSegment);
    function Amount(const Text: string): Currency;
  public
    constructor Create(AOrders: TList);
    destructor Destroy; override;
    procedure Read(const Text: string);
    property Sender: string read FSender;
    property Reference: string read FReference;
  end;

implementation

uses SysUtils, EdiParser, EdiDates, EdiAttach;

constructor TOrderReader.Create(AOrders: TList);
begin
  inherited Create;
  FOrders := AOrders;
  FSegments := TEdiSegments.Create;
end;

destructor TOrderReader.Destroy;
begin
  FSegments.Free;
  inherited Destroy;
end;

function TOrderReader.Amount(const Text: string): Currency;
var
  I, Scale: Integer;
  Value: Int64;
begin
  Value := 0;
  Scale := -1;
  for I := 1 to Length(Text) do
    if (Text[I] = FMarks.Decimal) and (Scale < 0) then
      Scale := 0
    else if (Text[I] >= '0') and (Text[I] <= '9') then
    begin
      Value := Value * 10 + Ord(Text[I]) - Ord('0');
      if Scale >= 0 then
        Inc(Scale);
    end
    else
      EdiFail('Invalid number "%s"', [Text]);
  if Scale < 0 then
    Scale := 0;
  while Scale > 4 do
  begin
    Value := Value div 10;
    Dec(Scale);
  end;
  while Scale < 4 do
  begin
    Value := Value * 10;
    Inc(Scale);
  end;
  Result := Value;
  Result := Result / 10000;
end;

procedure TOrderReader.ReadSegment(Order: TPurchaseOrder; var Line: TOrderLine;
  Segment: TEdiSegment);
var
  Party: TParty;
  Day: TDateTime;
begin
  if Segment.Tag = 'BGM' then
    Order.Number := Segment.Need(2)
  else if Segment.Tag = 'DTM' then
  begin
    Day := DecodeEdiDate(Segment.Need(1, 2), Segment.Need(1, 3));
    if Segment.Value(1) = '137' then
      Order.Issued := Day
    else if Segment.Value(1) = '2' then
      Order.Delivery := Day;
  end
  else if Segment.Tag = 'RFF' then
    Order.Reference := Segment.Value(1, 2)
  else if Segment.Tag = 'CUX' then
    Order.Currency := Segment.Need(1, 2)
  else if Segment.Tag = 'NAD' then
  begin
    Party.Role := Segment.Need(1);
    Party.Code := Segment.Value(2);
    Party.Name := Segment.Value(4);
    Party.City := Segment.Value(6);
    Order.AddParty(Party);
  end
  else if Segment.Tag = 'LIN' then
  begin
    Line := Order.AddLine(StrToInt(Segment.Need(1)));
    Line.Product := Segment.Value(3);
  end
  else if Segment.Tag = 'FTX' then
  begin
    if Order.Notes <> '' then
      Order.Notes := Order.Notes + #13#10;
    Order.Notes := Order.Notes + Segment.Value(4);
  end
  else if Segment.Tag = 'EFI' then
    AddEncodedPart(Order, Segment.Need(1), Segment.Value(2))
  else if Line <> nil then
    if Segment.Tag = 'IMD' then
      Line.Description := Segment.Value(3, 4)
    else if (Segment.Tag = 'QTY') and (Segment.Value(1) = '21') then
      Line.Quantity := Amount(Segment.Need(1, 2))
    else if (Segment.Tag = 'QTY') and (Segment.Value(1) = '192') then
      Line.NoCharge := True
    else if (Segment.Tag = 'PRI') and (Segment.Value(1) = 'AAA') then
      Line.Price := Amount(Segment.Need(1, 2));
end;

{ Returns the index of the UNT segment }
function TOrderReader.ReadMessage(Start: Integer): Integer;
var
  Order: TPurchaseOrder;
  Line: TOrderLine;
  I: Integer;
begin
  Result := FSegments.FindNext('UNT', Start);
  if Result < 0 then
    EdiFail('Message %s has no end', [FSegments[Start].Value(1)]);
  if StrToInt(FSegments[Result].Need(1)) <> Result - Start + 1 then
    EdiFail('Message %s: wrong number of segments', [FSegments[Start].Value(1)]);
  if FSegments[Result].Value(2) <> FSegments[Start].Value(1) then
    EdiFail('Message %s: wrong reference at the end', [FSegments[Start].Value(1)]);
  if FSegments[Start].Value(2) <> 'ORDERS' then
    Exit;
  Order := TPurchaseOrder.Create;
  FOrders.Add(Order);
  Line := nil;
  for I := Start + 1 to Result - 1 do
    ReadSegment(Order, Line, FSegments[I]);
  if (Order.Number = '') or (Order.LineCount = 0) then
    EdiFail('Message %s is not complete', [FSegments[Start].Value(1)]);
end;

procedure TOrderReader.Read(const Text: string);
var
  I, Messages: Integer;
begin
  ParseInterchange(Text, FSegments, FMarks);
  if (FSegments.Count < 2) or (FSegments[0].Tag <> 'UNB') then
    EdiFail('The interchange has no UNB segment', []);
  FSender := FSegments[0].Need(2);
  FReference := FSegments[0].Need(5);
  Messages := 0;
  I := FSegments.FindNext('UNH', 1);
  while I >= 0 do
  begin
    Inc(Messages);
    I := ReadMessage(I);
    I := FSegments.FindNext('UNH', I);
  end;
  I := FSegments.FindNext('UNZ', 1);
  if (I < 0) or (StrToInt(FSegments[I].Need(1)) <> Messages) or
    (FSegments[I].Value(2) <> FReference) then
    EdiFail('Interchange %s does not close', [FReference]);
end;

end.
