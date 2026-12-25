unit DbfFilter;

interface

uses Classes, DbfTypes, DbfFields, DbfBuffer;

type
  TOperatorKind = (okEqual, okDifferent, okLess, okGreater, okLessEqual, okGreaterEqual, okBegins);

  TCondition = class
  public
    Field: Integer;
    Compare: TOperatorKind;
    Value: string;
    Number: Double;
  end;

  { FIELD operator value, joined by AND. Texts go between single quotes. }
  TDbfFilter = class
  private
    FFields: TDbfFields;
    FConditions: TList;
    procedure AddCondition(const Field, Symbol, Value: string);
    function Holds(Condition: TCondition; Buffer: TRecordBuffer): Boolean;
  public
    constructor Create(AFields: TDbfFields);
    destructor Destroy; override;
    procedure Clear;
    procedure Parse(const Text: string);
    function Accepts(Buffer: TRecordBuffer): Boolean;
  end;

implementation

uses SysUtils;

const
  Symbols: array[TOperatorKind] of string = ('=', '<>', '<', '>', '<=', '>=', '$');

constructor TDbfFilter.Create(AFields: TDbfFields);
begin
  inherited Create;
  FFields := AFields;
  FConditions := TList.Create;
end;

destructor TDbfFilter.Destroy;
begin
  Clear;
  FConditions.Free;
  inherited Destroy;
end;

procedure TDbfFilter.Clear;
var
  I: Integer;
begin
  for I := 0 to FConditions.Count - 1 do
    TCondition(FConditions[I]).Free;
  FConditions.Clear;
end;

function NextWord(const Text: string; var P: Integer): string;
var
  Start: Integer;
begin
  while (P <= Length(Text)) and (Text[P] = ' ') do
    Inc(P);
  Start := P;
  if P > Length(Text) then
    Result := ''
  else if Text[P] = '''' then
  begin
    repeat
      Inc(P);
    until (P > Length(Text)) or (Text[P] = '''');
    if P > Length(Text) then
      DbfFailFmt('Filter with a text without an end: %s', [Text]);
    Inc(P);
    Result := Copy(Text, Start, P - Start);
  end
  else if Pos(Text[P], '<>=$') > 0 then
  begin
    while (P <= Length(Text)) and (Pos(Text[P], '<>=$') > 0) do
      Inc(P);
    Result := Copy(Text, Start, P - Start);
  end
  else
  begin
    while (P <= Length(Text)) and (Pos(Text[P], ' <>=$''') = 0) do
      Inc(P);
    Result := Copy(Text, Start, P - Start);
  end;
end;

procedure TDbfFilter.Parse(const Text: string);
var
  P: Integer;
  Field, Symbol, Value, Joint: string;
begin
  Clear;
  P := 1;
  if Trim(Text) = '' then
    Exit;
  repeat
    Field := NextWord(Text, P);
    Symbol := NextWord(Text, P);
    Value := NextWord(Text, P);
    AddCondition(Field, Symbol, Value);
    Joint := UpperCase(NextWord(Text, P));
  until Joint <> 'AND';
  if Joint <> '' then
    DbfFailFmt('Filter not understood near %s', [Joint]);
end;

procedure TDbfFilter.AddCondition(const Field, Symbol, Value: string);
var
  Condition: TCondition;
  Kind: TOperatorKind;
  Code: Integer;
  Known: Boolean;
begin
  Condition := TCondition.Create;
  FConditions.Add(Condition);
  Condition.Field := FFields.IndexOf(Field);
  if Condition.Field < 0 then
    DbfFailFmt('Filter with unknown field "%s"', [Field]);
  Known := False;
  for Kind := Low(TOperatorKind) to High(TOperatorKind) do
    if Symbols[Kind] = Symbol then
    begin
      Condition.Compare := Kind;
      Known := True;
    end;
  if not Known then
    DbfFailFmt('Filter with unknown operator "%s"', [Symbol]);
  Condition.Value := Value;
  if Copy(Value, 1, 1) = '''' then
    Condition.Value := Copy(Value, 2, Length(Value) - 2)
  else if FFields[Condition.Field].Kind = dkNumber then
  begin
    Val(Value, Condition.Number, Code);
    if Code <> 0 then
      DbfFailFmt('Filter with an invalid number "%s"', [Value]);
  end;
end;

function TDbfFilter.Holds(Condition: TCondition; Buffer: TRecordBuffer): Boolean;
var
  Order: Integer;
  Text: string;
  Difference: Double;
begin
  if FFields[Condition.Field].Kind = dkNumber then
  begin
    Difference := Buffer.AsNumber(Condition.Field) - Condition.Number;
    Order := 0;
    if Difference < 0 then
      Order := -1
    else if Difference > 0 then
      Order := 1;
  end
  else
  begin
    Text := Buffer.AsText(Condition.Field);
    if Condition.Compare = okBegins then
    begin
      Result := AnsiCompareText(Copy(Text, 1, Length(Condition.Value)), Condition.Value) = 0;
      Exit;
    end;
    Order := CompareStr(Text, Condition.Value);
  end;
  case Condition.Compare of
    okEqual: Result := Order = 0;
    okDifferent: Result := Order <> 0;
    okLess: Result := Order < 0;
    okGreater: Result := Order > 0;
    okLessEqual: Result := Order <= 0;
    okGreaterEqual: Result := Order >= 0;
  else
    Result := False;
  end;
end;

function TDbfFilter.Accepts(Buffer: TRecordBuffer): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to FConditions.Count - 1 do
    if not Holds(TCondition(FConditions[I]), Buffer) then
      Exit;
  Result := True;
end;

end.
