unit EdiOrder;

interface

uses Classes, EdiTypes;

type
  TParty = record
    Role: string;          { BY buyer, SU supplier, DP delivery }
    Code: string;
    Name: string;
    City: string;
  end;

  TOrderLine = class
  public
    Number: Integer;
    Product: string;
    Description: string;
    Quantity: Currency;
    Price: Currency;
    NoCharge: Boolean;
    function Total: Currency;
  end;

  TAttachment = class
  public
    Name: string;
    Content: string;
    Control: Integer;
  end;

  TPurchaseOrder = class
  private
    FLines: TList;
    FAttachments: TList;
    FParties: array of TParty;
    function GetLine(Index: Integer): TOrderLine;
    function GetLineCount: Integer;
    function GetAttachment(Index: Integer): TAttachment;
    function GetAttachmentCount: Integer;
  public
    Number: string;
    Reference: string;
    Issued: TDateTime;
    Delivery: TDateTime;
    Currency: string;
    Notes: string;
    constructor Create;
    destructor Destroy; override;
    function AddLine(LineNumber: Integer): TOrderLine;
    function AddAttachment(const Name: string): TAttachment;
    procedure AddParty(const Party: TParty);
    function PartyOf(const Role: string): TParty;
    function Total: System.Currency;
    property LineCount: Integer read GetLineCount;
    property Lines[Index: Integer]: TOrderLine read GetLine;
    property AttachmentCount: Integer read GetAttachmentCount;
    property Attachments[Index: Integer]: TAttachment read GetAttachment;
  end;

implementation

function TOrderLine.Total: Currency;
begin
  if NoCharge then
    Result := 0
  else
    Result := Round(Quantity * Price * 100) / 100;
end;

constructor TPurchaseOrder.Create;
begin
  inherited Create;
  FLines := TList.Create;
  FAttachments := TList.Create;
  Currency := 'BRL';
end;

destructor TPurchaseOrder.Destroy;
var
  I: Integer;
begin
  for I := 0 to FLines.Count - 1 do
    TOrderLine(FLines[I]).Free;
  FLines.Free;
  for I := 0 to FAttachments.Count - 1 do
    TAttachment(FAttachments[I]).Free;
  FAttachments.Free;
  inherited Destroy;
end;

function TPurchaseOrder.GetLine(Index: Integer): TOrderLine;
begin
  Result := TOrderLine(FLines[Index]);
end;

function TPurchaseOrder.GetLineCount: Integer;
begin
  Result := FLines.Count;
end;

function TPurchaseOrder.GetAttachment(Index: Integer): TAttachment;
begin
  Result := TAttachment(FAttachments[Index]);
end;

function TPurchaseOrder.GetAttachmentCount: Integer;
begin
  Result := FAttachments.Count;
end;

function TPurchaseOrder.AddLine(LineNumber: Integer): TOrderLine;
var
  I: Integer;
begin
  for I := 0 to LineCount - 1 do
    if Lines[I].Number = LineNumber then
      EdiFail('Order %s: line %d used twice', [Number, LineNumber]);
  Result := TOrderLine.Create;
  Result.Number := LineNumber;
  FLines.Add(Result);
end;

function TPurchaseOrder.AddAttachment(const Name: string): TAttachment;
begin
  Result := TAttachment.Create;
  Result.Name := Name;
  FAttachments.Add(Result);
end;

procedure TPurchaseOrder.AddParty(const Party: TParty);
begin
  SetLength(FParties, Length(FParties) + 1);
  FParties[High(FParties)] := Party;
end;

function TPurchaseOrder.PartyOf(const Role: string): TParty;
var
  I: Integer;
begin
  for I := 0 to High(FParties) do
    if FParties[I].Role = Role then
    begin
      Result := FParties[I];
      Exit;
    end;
  Result.Role := Role;
  Result.Code := '';
  Result.Name := '';
  Result.City := '';
end;

function TPurchaseOrder.Total: System.Currency;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to LineCount - 1 do
    Result := Result + Lines[I].Total;
end;

end.
