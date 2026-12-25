unit EdiSegment;

interface

uses Classes, EdiTypes, EdiPool;

type
  { NAD+BY+7891234:9:14 has the tag NAD and the elements 1 and 2. The second element has
    three components. Elements and components count from 1. }
  TEdiSegment = class
  private
    FTag: string;
    FElements: TList;          { of TList of PString }
    function GetElementCount: Integer;
  public
    constructor Create(const ATag: string);
    destructor Destroy; override;
    procedure AddElement;
    procedure AddComponent(Text: PString);
    function ComponentCount(Element: Integer): Integer;
    function Value(Element: Integer; Component: Integer = 1): string;
    function Need(Element: Integer; Component: Integer = 1): string;
    property Tag: string read FTag;
    property ElementCount: Integer read GetElementCount;
  end;

  TEdiSegments = class
  private
    FItems: TList;
    FPool: TTextPool;
    function GetCount: Integer;
    function GetItem(Index: Integer): TEdiSegment;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Add(const Tag: string): TEdiSegment;
    function FindNext(const Tag: string; From: Integer): Integer;
    property Pool: TTextPool read FPool;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TEdiSegment read GetItem; default;
  end;

implementation

constructor TEdiSegment.Create(const ATag: string);
begin
  inherited Create;
  FTag := ATag;
  FElements := TList.Create;
end;

destructor TEdiSegment.Destroy;
var
  I: Integer;
begin
  for I := 0 to FElements.Count - 1 do
    TList(FElements[I]).Free;
  FElements.Free;
  inherited Destroy;
end;

procedure TEdiSegment.AddElement;
begin
  FElements.Add(TList.Create);
end;

procedure TEdiSegment.AddComponent(Text: PString);
begin
  TList(FElements[FElements.Count - 1]).Add(Text);
end;

function TEdiSegment.GetElementCount: Integer;
begin
  Result := FElements.Count;
end;

function TEdiSegment.ComponentCount(Element: Integer): Integer;
begin
  if (Element < 1) or (Element > FElements.Count) then
    Result := 0
  else
    Result := TList(FElements[Element - 1]).Count;
end;

function TEdiSegment.Value(Element, Component: Integer): string;
begin
  if (Component < 1) or (Component > ComponentCount(Element)) then
    Result := ''
  else
    Result := PString(TList(FElements[Element - 1])[Component - 1])^;
end;

function TEdiSegment.Need(Element, Component: Integer): string;
begin
  Result := Value(Element, Component);
  if Result = '' then
    EdiFail('Segment %s needs the element %d.%d', [FTag, Element, Component]);
end;

constructor TEdiSegments.Create;
begin
  inherited Create;
  FItems := TList.Create;
  FPool := TTextPool.Create;
end;

destructor TEdiSegments.Destroy;
begin
  Clear;
  FItems.Free;
  FPool.Free;
  inherited Destroy;
end;

procedure TEdiSegments.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TEdiSegment(FItems[I]).Free;
  FItems.Clear;
  FPool.Clear;
end;

function TEdiSegments.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TEdiSegments.GetItem(Index: Integer): TEdiSegment;
begin
  Result := TEdiSegment(FItems[Index]);
end;

function TEdiSegments.Add(const Tag: string): TEdiSegment;
begin
  Result := TEdiSegment.Create(Tag);
  FItems.Add(Result);
end;

function TEdiSegments.FindNext(const Tag: string; From: Integer): Integer;
begin
  for Result := From to Count - 1 do
    if Items[Result].Tag = Tag then
      Exit;
  Result := -1;
end;

end.
