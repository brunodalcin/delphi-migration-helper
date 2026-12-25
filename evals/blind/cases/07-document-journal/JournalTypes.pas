unit JournalTypes;

interface

uses SysUtils, Classes;

type
  EJournalError = class(Exception);

  TDocEntry = class
  public
    Number: Integer;
    Author: string;
    Subject: string;
    Cents: Integer;
    Closed: Boolean;
  end;

  TDocEntries = class
  private
    FItems: TList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TDocEntry;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Add: TDocEntry;
    function FindNumber(Number: Integer): TDocEntry;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TDocEntry read GetItem; default;
  end;

implementation

constructor TDocEntries.Create;
begin
  inherited Create;
  FItems := TList.Create;
end;

destructor TDocEntries.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

procedure TDocEntries.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    TDocEntry(FItems[I]).Free;
  FItems.Clear;
end;

function TDocEntries.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TDocEntries.GetItem(Index: Integer): TDocEntry;
begin
  Result := TDocEntry(FItems[Index]);
end;

function TDocEntries.Add: TDocEntry;
begin
  Result := TDocEntry.Create;
  FItems.Add(Result);
end;

function TDocEntries.FindNumber(Number: Integer): TDocEntry;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
    if Items[I].Number = Number then
    begin
      Result := Items[I];
      Exit;
    end;
end;

end.
