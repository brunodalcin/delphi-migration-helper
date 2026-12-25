unit EdiResponse;

interface

uses Classes, EdiTypes, EdiOrder;

type
  { Writes ORDRSP messages, the answers to the orders }
  TResponseWriter = class
  private
    FText: string;
    FMarks: TEdiMarks;
    FSegments: Integer;
    FMessages: Integer;
    FReference: string;
    procedure Segment(const Parts: array of string);
    function E(const Text: string): string;
    function Composite(const Parts: array of string): string;
    function AmountText(Value: Currency): string;
  public
    constructor Create(const Sender, Receiver, Reference: string; Day: TDateTime);
    procedure Answer(Order: TPurchaseOrder; const Message: string);
    procedure Attach(const Name, Content: string);
    function Finish: string;
  end;

implementation

uses SysUtils, EdiParser, EdiDates, EdiBase64;

const
  AttachSize = 45;     { characters of the document in each segment }

constructor TResponseWriter.Create(const Sender, Receiver, Reference: string; Day: TDateTime);
begin
  inherited Create;
  FMarks := DefaultMarks;
  FReference := Reference;
  FText := 'UNA:+.? ''' + #13#10;
  Segment(['UNB', Composite(['UNOC', '3']), E(Sender), E(Receiver),
    Composite([Copy(EncodeEdiDate(Day), 3, 6), FormatDateTime('hhnn', Day)]), E(Reference)]);
end;

function TResponseWriter.E(const Text: string): string;
begin
  Result := Escaped(Text, FMarks);
end;

function TResponseWriter.Composite(const Parts: array of string): string;
var
  I: Integer;
begin
  Result := '';
  for I := Low(Parts) to High(Parts) do
  begin
    if I > Low(Parts) then
      Result := Result + FMarks.Component;
    Result := Result + E(Parts[I]);
  end;
end;

procedure TResponseWriter.Segment(const Parts: array of string);
var
  I: Integer;
begin
  for I := Low(Parts) to High(Parts) do
  begin
    if I > Low(Parts) then
      FText := FText + FMarks.Element;
    FText := FText + Parts[I];
  end;
  FText := FText + FMarks.Segment + #13#10;
  Inc(FSegments);
end;

function TResponseWriter.AmountText(Value: Currency): string;
var
  Units: Int64;
begin
  Units := Round(Value * 10000);
  Result := IntToStr(Units div 10000) + '.' + Format('%.4d', [Units mod 10000]);
  while Result[Length(Result)] = '0' do
    SetLength(Result, Length(Result) - 1);
  if Result[Length(Result)] = '.' then
    SetLength(Result, Length(Result) - 1);
end;

procedure TResponseWriter.Answer(Order: TPurchaseOrder; const Message: string);
var
  I: Integer;
  Buyer: TParty;
begin
  if FMessages > 0 then
    Segment(['UNT', IntToStr(FSegments + 1), IntToStr(FMessages)]);
  Inc(FMessages);
  FSegments := 0;
  Buyer := Order.PartyOf('BY');
  Segment(['UNH', IntToStr(FMessages), Composite(['ORDRSP', 'D', '96A', 'UN'])]);
  Segment(['BGM', '231', E(Order.Number), '29']);
  Segment(['DTM', Composite(['2', EncodeEdiDate(Order.Delivery), '102'])]);
  if Message <> '' then
    Segment(['FTX', 'AAI', '', '', E(Message)]);
  Segment(['NAD', 'BY', Composite([Buyer.Code, '', '9']), '', E(Buyer.Name)]);
  for I := 0 to Order.LineCount - 1 do
  begin
    Segment(['LIN', IntToStr(Order.Lines[I].Number), '5',
      Composite([Order.Lines[I].Product, 'EN'])]);
    Segment(['QTY', Composite(['21', AmountText(Order.Lines[I].Quantity)])]);
  end;
  Segment(['MOA', Composite(['86', AmountText(Order.Total)])]);
end;

procedure TResponseWriter.Attach(const Name, Content: string);
var
  P: Integer;
begin
  P := 1;
  while P <= Length(Content) do
  begin
    Segment(['EFI', E(Name), E(EncodeText(Copy(Content, P, AttachSize)))]);
    Inc(P, AttachSize);
  end;
end;

function TResponseWriter.Finish: string;
begin
  Segment(['UNT', IntToStr(FSegments + 1), IntToStr(FMessages)]);
  Segment(['UNZ', IntToStr(FMessages), E(FReference)]);
  Result := FText;
end;

end.
