unit CsLexer;

interface

type
  TTokenKind = (tkEnd, tkNumber, tkName, tkText, tkSymbol);

  TLexer = class
  private
    FText: string;
    FPlace: Integer;
    procedure ReadNumber;
    procedure ReadName;
    procedure ReadText;
    procedure ReadSymbol;
  public
    Kind: TTokenKind;
    Token: string;
    Number: Double;
    constructor Create(const Text: string);
    procedure Next;
    function IsSymbol(const S: string): Boolean;
    function Accept(const S: string): Boolean;
    procedure Expect(const S: string);
  end;

implementation

uses SysUtils, CsTypes;

constructor TLexer.Create(const Text: string);
begin
  inherited Create;
  FText := Text + #0;
  FPlace := 1;
  Next;
end;

function IsLetter(C: Char): Boolean;
begin
  Result := (UpCase(C) in ['A'..'Z', '_', '$']) or (C >= #192);
end;

function IsDigit(C: Char): Boolean;
begin
  Result := C in ['0'..'9'];
end;

procedure TLexer.Next;
begin
  while FText[FPlace] = ' ' do
    Inc(FPlace);
  Token := '';
  if FText[FPlace] = #0 then
    Kind := tkEnd
  else if IsDigit(FText[FPlace]) or (FText[FPlace] = '.') then
    ReadNumber
  else if IsLetter(FText[FPlace]) then
    ReadName
  else if FText[FPlace] = '"' then
    ReadText
  else
    ReadSymbol;
end;

{ The point is the decimal sign of the formulas on any Windows }
procedure TLexer.ReadNumber;
var
  Start, Error: Integer;
begin
  Kind := tkNumber;
  Start := FPlace;
  while IsDigit(FText[FPlace]) or (FText[FPlace] = '.') do
    Inc(FPlace);
  if (UpCase(FText[FPlace]) = 'E') and
    (IsDigit(FText[FPlace + 1]) or (FText[FPlace + 1] in ['+', '-'])) then
  begin
    Inc(FPlace, 2);
    while IsDigit(FText[FPlace]) do
      Inc(FPlace);
  end;
  Token := Copy(FText, Start, FPlace - Start);
  Val(Token, Number, Error);
  if Error <> 0 then
    raise ECellError.Create(ceSyntax);
end;

procedure TLexer.ReadName;
var
  Start: Integer;
begin
  Kind := tkName;
  Start := FPlace;
  while IsLetter(FText[FPlace]) or IsDigit(FText[FPlace]) do
    Inc(FPlace);
  Token := AnsiUpperCase(Copy(FText, Start, FPlace - Start));
end;

procedure TLexer.ReadText;
begin
  Kind := tkText;
  Inc(FPlace);
  while FText[FPlace] <> '"' do
  begin
    if FText[FPlace] = #0 then
      raise ECellError.Create(ceSyntax);
    Token := Token + FText[FPlace];
    Inc(FPlace);
  end;
  Inc(FPlace);
end;

procedure TLexer.ReadSymbol;
begin
  Kind := tkSymbol;
  Token := FText[FPlace];
  Inc(FPlace);
  if ((Token = '<') and (FText[FPlace] in ['=', '>'])) or
    ((Token = '>') and (FText[FPlace] = '=')) then
  begin
    Token := Token + FText[FPlace];
    Inc(FPlace);
  end;
end;

function TLexer.IsSymbol(const S: string): Boolean;
begin
  Result := (Kind = tkSymbol) and (Token = S);
end;

function TLexer.Accept(const S: string): Boolean;
begin
  Result := IsSymbol(S);
  if Result then
    Next;
end;

procedure TLexer.Expect(const S: string);
begin
  if not Accept(S) then
    raise ECellError.Create(ceSyntax);
end;

end.
