unit PdParcels;

interface

uses Classes, PdTypes;

type
  TParcelTable = class
  private
    FParcels: TStringList;
    function GetCount: Integer;
    function GetParcel(Index: Integer): TParcel;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(Parcel: TParcel);
    procedure LoadNotice(const FileName: string);
    function Find(const Code: string): TParcel;
    function Get(const Code: string): TParcel;
    function CountIn(State: TParcelState): Integer;
    { Every word has to be in the sender, the receiver or the street }
    procedure Search(const Words: string; Found: TStrings);
    property Count: Integer read GetCount;
    property Parcels[Index: Integer]: TParcel read GetParcel; default;
  end;

implementation

uses SysUtils, PdText, PdCodes;

constructor TParcelTable.Create;
begin
  inherited Create;
  FParcels := TStringList.Create;
  FParcels.Sorted := True;
end;

destructor TParcelTable.Destroy;
var
  I: Integer;
begin
  for I := 0 to FParcels.Count - 1 do
    FParcels.Objects[I].Free;
  FParcels.Free;
  inherited Destroy;
end;

function TParcelTable.GetCount: Integer;
begin
  Result := FParcels.Count;
end;

function TParcelTable.GetParcel(Index: Integer): TParcel;
begin
  Result := TParcel(FParcels.Objects[Index]);
end;

procedure TParcelTable.Add(Parcel: TParcel);
begin
  if Find(Parcel.Code) <> nil then
    raise EDepotError.CreateFmt('Parcel %s is there already', [Parcel.Code]);
  FParcels.AddObject(Parcel.Code, Parcel);
end;

{ code;sender;receiver;street;post code;grams;LxWxH;cash in cents }
procedure TParcelTable.LoadNotice(const FileName: string);
var
  F: TextFile;
  Line, Size: string;
  Parcel: TParcel;
begin
  AssignFile(F, FileName);
  Reset(F);
  try
    while not Eof(F) do
    begin
      Readln(F, Line);
      if Trim(Line) = '' then
        Continue;
      Parcel := TParcel.Create;
      try
        Parcel.Code := UpperCase(Cut(Line, ';'));
        if not CodeIsValid(Parcel.Code) then
          raise EDepotError.CreateFmt('Wrong code: %s', [Parcel.Code]);
        Parcel.Sender := Cut(Line, ';');
        Parcel.Receiver := Cut(Line, ';');
        Parcel.Street := Cut(Line, ';');
        Parcel.PostCode := Cut(Line, ';');
        Parcel.Grams := StrToInt(Cut(Line, ';'));
        Size := Cut(Line, ';');
        Parcel.Depth := StrToIntDef(Cut(Size, 'x'), 0);
        Parcel.Width := StrToIntDef(Cut(Size, 'x'), 0);
        Parcel.Height := StrToIntDef(Cut(Size, 'x'), 0);
        if Trim(Line) <> '' then
          Parcel.CashOnDelivery := ParseCents(Line);
        Add(Parcel);
      except
        Parcel.Free;
        raise;
      end;
    end;
  finally
    CloseFile(F);
  end;
end;

function TParcelTable.Find(const Code: string): TParcel;
var
  Index: Integer;
begin
  Result := nil;
  if FParcels.Find(Code, Index) then
    Result := Parcels[Index];
end;

function TParcelTable.Get(const Code: string): TParcel;
begin
  Result := Find(Code);
  if Result = nil then
    raise EDepotError.CreateFmt('There is no parcel %s', [Code]);
end;

function TParcelTable.CountIn(State: TParcelState): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Parcels[I].State = State then
      Inc(Result);
end;

function HasWord(const Where: TWordList; const Wanted: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(Where) do
    if AnsiSameText(Where[I], Wanted) then
      Result := True;
end;

procedure TParcelTable.Search(const Words: string; Found: TStrings);
var
  Wanted, Where: TWordList;
  I, J: Integer;
  Good: Boolean;
begin
  Wanted := WordsOf(Words);
  for I := 0 to Count - 1 do
  begin
    Where := WordsOf(Parcels[I].Sender + '/' + Parcels[I].Receiver + '/' + Parcels[I].Street);
    Good := Length(Wanted) > 0;
    for J := 0 to High(Wanted) do
      Good := Good and HasWord(Where, Wanted[J]);
    if Good then
      Found.Add(Parcels[I].Code);
  end;
end;

end.
