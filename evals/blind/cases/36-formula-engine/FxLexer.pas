unit FxLexer;

interface

type
  TTokenKind = (tkEnd, tkNumber, tkText, tkName, tkSymbol);

  TLexer = class
  private
    FText: string;
    FPos: Integer;
    FStart: Integer;
    FKind: TTokenKind;
    FToken: string;
    function Current: Char;
    procedure ReadNumber;
    procedure ReadText;
    procedure ReadName;
    procedure ReadSymbol;
  public
    constructor Create(const AText: string);
    procedure Next;
    function IsSymbol(const Symbol: string): Boolean;
    procedure Expect(const Symbol: string);
    procedure Fail(const Reason: string);
    property Kind: TTokenKind read FKind;
    { Names come in capitals, texts without their quotation marks. }
    property Token: string read FToken;
  end;

implementation

uses SysUtils, FxTypes;

function IsDigit(C: Char): Boolean;
begin
  Result := (C >= '0') and (C <= '9');
end;

function IsLetter(C: Char): Boolean;
begin
  Result := ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or (C = '_');
end;

constructor TLexer.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  FPos := 1;
  if Copy(FText, 1, 1) = '=' then
    FPos := 2;
  Next;
end;

function TLexer.Current: Char;
begin
  if FPos <= Length(FText) then
    Result := FText[FPos]
  else
    Result := #0;
end;

procedure TLexer.Fail(const Reason: string);
begin
  raise ESyntaxError.CreateFmt('%s at position %d', [Reason, FStart]);
end;

procedure TLexer.ReadNumber;
begin
  FKind := tkNumber;
  while IsDigit(Current) do
    Inc(FPos);
  if Current = '.' then
  begin
    Inc(FPos);
    while IsDigit(Current) do
      Inc(FPos);
  end;
  if UpCase(Current) = 'E' then
  begin
    Inc(FPos);
    if (Current = '+') or (Current = '-') then
      Inc(FPos);
    if not IsDigit(Current) then
      Fail('Digits expected');
    while IsDigit(Current) do
      Inc(FPos);
  end;
  FToken := Copy(FText, FStart, FPos - FStart);
end;

{ Two quotation marks stand for one inside a text. }
procedure TLexer.ReadText;
begin
  FKind := tkText;
  FToken := '';
  Inc(FPos);
  while True do
  begin
    if FPos > Length(FText) then
      Fail('Text without end');
    if Current = '"' then
    begin
      Inc(FPos);
      if Current <> '"' then
        Exit;
    end;
    FToken := FToken + Current;
    Inc(FPos);
  end;
end;

procedure TLexer.ReadName;
begin
  FKind := tkName;
  while IsLetter(Current) or IsDigit(Current) do
    Inc(FPos);
  FToken := UpperCase(Copy(FText, FStart, FPos - FStart));
end;

procedure TLexer.ReadSymbol;
var
  Pair: string;
begin
  FKind := tkSymbol;
  Pair := Copy(FText, FPos, 2);
  if (Pair = '<>') or (Pair = '<=') or (Pair = '>=') then
    FToken := Pair
  else
    FToken := Current;
  if Pos(FToken[1], '+-*/^&=<>(),') = 0 then
    Fail(Format('"%s" was not expected', [FToken]));
  Inc(FPos, Length(FToken));
end;

procedure TLexer.Next;
begin
  while Current = ' ' do
    Inc(FPos);
  FStart := FPos;
  if FPos > Length(FText) then
  begin
    FKind := tkEnd;
    FToken := '';
  end
  else if IsDigit(Current) then
    ReadNumber
  else if Current = '"' then
    ReadText
  else if IsLetter(Current) then
    ReadName
  else
    ReadSymbol;
end;

function TLexer.IsSymbol(const Symbol: string): Boolean;
begin
  Result := (FKind = tkSymbol) and (FToken = Symbol);
end;

procedure TLexer.Expect(const Symbol: string);
begin
  if not IsSymbol(Symbol) then
    Fail(Format('"%s" expected', [Symbol]));
  Next;
end;

end.
