unit RepLexer;

interface

type
  TTokenKind = (tkEnd, tkName, tkNumber, tkText, tkSymbol);

  TExprLexer = class
  private
    FText: string;
    FPos: Integer;
    FKind: TTokenKind;
    FToken: string;
  public
    constructor Create(const AText: string);
    procedure Next;
    procedure Expect(const Symbol: string);
    function IsSymbol(const Symbol: string): Boolean;
    procedure Fail(const Reason: string);
    property Kind: TTokenKind read FKind;
    property Token: string read FToken;
  end;

implementation

uses SysUtils, RepTypes;

constructor TExprLexer.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  FPos := 1;
  Next;
end;

procedure TExprLexer.Fail(const Reason: string);
begin
  raise EReportError.CreateFmt('%s in "%s", column %d', [Reason, FText, FPos]);
end;

procedure TExprLexer.Next;
var
  Start: Integer;
  Quote: Char;
begin
  while (FPos <= Length(FText)) and (FText[FPos] = ' ') do
    Inc(FPos);
  FToken := '';
  if FPos > Length(FText) then
  begin
    FKind := tkEnd;
    Exit;
  end;
  Start := FPos;
  if IsLetter(FText[FPos]) then
  begin
    while (FPos <= Length(FText)) and (IsLetter(FText[FPos]) or IsDigit(FText[FPos])) do
      Inc(FPos);
    FKind := tkName;
    FToken := UpperCase(Copy(FText, Start, FPos - Start));
  end
  else if IsDigit(FText[FPos]) then
  begin
    while (FPos <= Length(FText)) and (IsDigit(FText[FPos]) or (FText[FPos] = '.')) do
      Inc(FPos);
    FKind := tkNumber;
    FToken := Copy(FText, Start, FPos - Start);
  end
  else if FText[FPos] = '''' then
  begin
    Quote := FText[FPos];
    Inc(FPos);
    while (FPos <= Length(FText)) and (FText[FPos] <> Quote) do
      Inc(FPos);
    if FPos > Length(FText) then
      Fail('Text without an end');
    FKind := tkText;
    FToken := Copy(FText, Start + 1, FPos - Start - 1);
    Inc(FPos);
  end
  else
  begin
    FKind := tkSymbol;
    FToken := FText[FPos];
    Inc(FPos);
    if (FPos <= Length(FText)) and ((FToken = '<') or (FToken = '>')) and
      ((FText[FPos] = '=') or (FToken + FText[FPos] = '<>')) then
    begin
      FToken := FToken + FText[FPos];
      Inc(FPos);
    end;
  end;
end;

function TExprLexer.IsSymbol(const Symbol: string): Boolean;
begin
  Result := (FKind = tkSymbol) and (FToken = Symbol);
end;

procedure TExprLexer.Expect(const Symbol: string);
begin
  if not IsSymbol(Symbol) then
    Fail(Format('"%s" expected', [Symbol]));
  Next;
end;

end.
