unit RepTemplate;

interface

uses Classes, RepTypes;

type
  TTemplateItem = class
  public
    Column: Integer;
    IsField: Boolean;
    Text: string;          { literal text or expression }
    Width: Integer;
    Decimals: Integer;
  end;

  TTemplateLine = class
  private
    FItems: TList;
    FStyle: TLineStyle;
    function GetCount: Integer;
    function GetItem(Index: Integer): TTemplateItem;
    function Add(Column: Integer; IsField: Boolean; const Text: string): TTemplateItem;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Parse(const Source: string);
    property Style: TLineStyle read FStyle;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TTemplateItem read GetItem; default;
  end;

  TTemplate = class
  private
    FText: PChar;
    FBands: array[TBandKind] of TList;
    FPageRows: Integer;
    FPageColumns: Integer;
    FGroupField: string;
    procedure SetText(const Text: string);
    procedure ReadPageSize(const Line: string);
    function StartBand(const Line: string): TBandKind;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Load(const Text: string);
    function LineCount(Band: TBandKind): Integer;
    function Line(Band: TBandKind; Index: Integer): TTemplateLine;
    property PageRows: Integer read FPageRows;
    property PageColumns: Integer read FPageColumns;
    property GroupField: string read FGroupField;
  end;

implementation

uses SysUtils;

constructor TTemplateLine.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TTemplateLine.Destroy;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TTemplateItem(FItems[I]).Free;
  FItems.Free;
  inherited Destroy;
end;

function TTemplateLine.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TTemplateLine.GetItem(Index: Integer): TTemplateItem;
begin
  Result := TTemplateItem(FItems[Index]);
end;

function TTemplateLine.Add(Column: Integer; IsField: Boolean; const Text: string): TTemplateItem;
begin
  Result := TTemplateItem.Create;
  FItems.Add(Result);
  Result.Column := Column;
  Result.IsField := IsField;
  Result.Text := Text;
end;

{ Literal text and fields {expression|width.decimals. A field starts in the column of its
  brace. An exclamation mark in the first column makes the line bold, a tilde condensed. }
procedure TTemplateLine.Parse(const Source: string);
var
  I, Start, Column, Bar, Point: Integer;
  Body, Mask: string;
  Item: TTemplateItem;
begin
  I := 1;
  FStyle := lsNormal;
  if Source <> '' then
  begin
    if Source[1] = '!' then
      FStyle := lsBold
    else if Source[1] = '~' then
      FStyle := lsCondensed;
    if FStyle <> lsNormal then
      Inc(I);
  end;
  Column := 1;
  while I <= Length(Source) do
  begin
    Start := I;
    while (I <= Length(Source)) and (Source[I] <> '{') do
      Inc(I);
    if I > Start then
    begin
      Add(Column, False, Copy(Source, Start, I - Start));
      Inc(Column, I - Start);
    end;
    if I > Length(Source) then
      Break;
    Start := I + 1;
    while (I <= Length(Source)) and (Source[I] <> '}') do
      Inc(I);
    if I > Length(Source) then
      raise EReportError.CreateFmt('Field without an end: %s', [Source]);
    Body := Copy(Source, Start, I - Start);
    Inc(I);
    Bar := Pos('|', Body);
    Item := Add(Column, True, Body);
    if Bar > 0 then
    begin
      Item.Text := Copy(Body, 1, Bar - 1);
      Mask := Copy(Body, Bar + 1, MaxInt);
      Point := Pos('.', Mask);
      if Point > 0 then
      begin
        Item.Decimals := StrToInt(Copy(Mask, Point + 1, MaxInt));
        SetLength(Mask, Point - 1);
      end;
      Item.Width := StrToInt(Mask);
      Inc(Column, Abs(Item.Width));
    end;
  end;
end;

constructor TTemplate.Create;
var
  Band: TBandKind;
begin
  inherited Create;
  for Band := Low(TBandKind) to High(TBandKind) do
    FBands[Band] := TList.Create;
end;

destructor TTemplate.Destroy;
var
  Band: TBandKind;
begin
  Clear;
  for Band := Low(TBandKind) to High(TBandKind) do
    FBands[Band].Free;
  inherited Destroy;
end;

procedure TTemplate.Clear;
var
  Band: TBandKind;
  I: Integer;
begin
  for Band := Low(TBandKind) to High(TBandKind) do
  begin
    for I := 0 to FBands[Band].Count - 1 do
      TTemplateLine(FBands[Band][I]).Free;
    FBands[Band].Clear;
  end;
  ReallocMem(FText, 0);
  FGroupField := '';
  FPageRows := 66;
  FPageColumns := 80;
end;

procedure TTemplate.SetText(const Text: string);
begin
  ReallocMem(FText, (Length(Text) + 1) * SizeOf(Char));
  Move(PChar(Text)^, FText^, (Length(Text) + 1) * SizeOf(Char));
end;

procedure TTemplate.ReadPageSize(const Line: string);
var
  P: Integer;
  Sizes: string;
begin
  Sizes := Trim(Copy(Line, 5, MaxInt));
  P := Pos(' ', Sizes);
  FPageRows := StrToIntDef(Copy(Sizes, 1, P - 1), 0);
  FPageColumns := StrToIntDef(Trim(Copy(Sizes, P + 1, MaxInt)), 0);
  if (FPageRows < 5) or (FPageColumns < 10) or (FPageColumns > 200) then
    raise EReportError.CreateFmt('Invalid page size: %s', [Line]);
end;

function TTemplate.StartBand(const Line: string): TBandKind;
var
  Name: string;
  P: Integer;
begin
  Name := Trim(Copy(Line, 2, Pos(']', Line) - 2));
  P := Pos(' ', Name);
  if P > 0 then
  begin
    FGroupField := UpperCase(Trim(Copy(Name, P + 1, MaxInt)));
    SetLength(Name, P - 1);
  end;
  for Result := Low(TBandKind) to High(TBandKind) do
    if BandNames[Result] = UpperCase(Name) then
      Exit;
  raise EReportError.CreateFmt('Band %s does not exist', [Name]);
end;

procedure TTemplate.Load(const Text: string);
var
  P, Start: PChar;
  Source: string;
  Band: TBandKind;
  Row: TTemplateLine;
begin
  Clear;
  SetText(Text);
  Band := bkTitle;
  P := FText;
  while P^ <> #0 do
  begin
    Start := P;
    while (P^ <> #0) and (P^ <> #13) and (P^ <> #10) do
      Inc(P);
    SetString(Source, Start, P - Start);
    if P^ = #13 then
      Inc(P);
    if P^ = #10 then
      Inc(P);
    if Copy(Source, 1, 5) = 'PAGE ' then
      ReadPageSize(Source)
    else if Copy(Source, 1, 1) = '[' then
      Band := StartBand(Source)
    else
    begin
      Row := TTemplateLine.Create;
      FBands[Band].Add(Row);
      Row.Parse(Source);
    end;
  end;
  if FBands[bkDetail].Count = 0 then
    raise EReportError.Create('The template has no detail band');
end;

function TTemplate.LineCount(Band: TBandKind): Integer;
begin
  Result := FBands[Band].Count;
end;

function TTemplate.Line(Band: TBandKind; Index: Integer): TTemplateLine;
begin
  Result := TTemplateLine(FBands[Band][Index]);
end;

end.
