unit LibTypes;

interface

uses SysUtils, Classes;

type
  ELibraryError = class(Exception);

  TBook = class
  public
    Id: Integer;
    Isbn: string;
    Author: string;
    Title: string;
    Subtitle: string;
    Publisher: string;
    Year: Integer;
    Subjects: TStringList;
    Copies: Integer;
    constructor Create(AId: Integer);
    destructor Destroy; override;
    function FullTitle: string;
  end;

  TReader = class
  public
    Id: Integer;
    Name: string;
    Teacher: Boolean;
    Remarks: string;           { only for the staff }
    Debt: Currency;
  end;

  TLoan = class
  public
    Book: TBook;
    Reader: TReader;
    Lent: TDateTime;
    Due: TDateTime;
    Renewals: Integer;
  end;

function DayText(Day: TDateTime): string;
function ParseDay(const Text: string): TDateTime;
function MoneyText(Value: Currency): string;

{ The next field of a line, that leaves the line }
function TakeField(var Line: string): string;

implementation

constructor TBook.Create(AId: Integer);
begin
  inherited Create;
  Id := AId;
  Subjects := TStringList.Create;
end;

destructor TBook.Destroy;
begin
  Subjects.Free;
  inherited Destroy;
end;

function TBook.FullTitle: string;
begin
  Result := Title;
  if Subtitle <> '' then
    Result := Result + ': ' + Subtitle;
end;

function DayText(Day: TDateTime): string;
begin
  Result := FormatDateTime('yyyy"-"mm"-"dd', Day);
end;

function ParseDay(const Text: string): TDateTime;
begin
  if not TryEncodeDate(StrToIntDef(Copy(Text, 1, 4), 0), StrToIntDef(Copy(Text, 6, 2), 0),
    StrToIntDef(Copy(Text, 9, 2), 0), Result) then
    raise ELibraryError.CreateFmt('Invalid day "%s"', [Text]);
end;

function MoneyText(Value: Currency): string;
var
  Cents: Int64;
begin
  Cents := Round(Value * 100);
  Result := Format('%d.%.2d', [Cents div 100, Cents mod 100]);
end;

function TakeField(var Line: string): string;
var
  P: Integer;
begin
  P := Pos('|', Line);
  if P = 0 then
    P := Length(Line) + 1;
  Result := Copy(Line, 1, P - 1);
  Delete(Line, 1, P);
end;

end.
