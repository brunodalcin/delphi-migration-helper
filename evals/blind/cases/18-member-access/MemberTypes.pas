unit MemberTypes;

interface

uses SysUtils, Classes;

type
  EMemberError = class(Exception);

  TMember = class
  private
    FNumber: Integer;
    FName: string;
    FSeal: string;
    FNote: string;
    FFailures: Integer;
  public
    constructor Create(ANumber: Integer; const AName: string);
    function Blocked: Boolean;
    property Number: Integer read FNumber;
    property Name: string read FName;
    property Seal: string read FSeal write FSeal;
    property Note: string read FNote write FNote;
    property Failures: Integer read FFailures write FFailures;
  end;

  TMemberList = class
  private
    FItems: TStringList;
    function GetCount: Integer;
    function GetItem(Index: Integer): TMember;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Add(Member: TMember);
    function Find(Number: Integer): TMember;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TMember read GetItem; default;
  end;

implementation

const
  MaxFailures = 3;

constructor TMember.Create(ANumber: Integer; const AName: string);
begin
  inherited Create;
  if (ANumber <= 0) or (Trim(AName) = '') then
    raise EMemberError.Create('Member without a number or a name');
  if Pos(';', AName) > 0 then
    raise EMemberError.Create('Invalid character in the name');
  FNumber := ANumber;
  FName := Trim(AName);
end;

function TMember.Blocked: Boolean;
begin
  Result := FFailures >= MaxFailures;
end;

constructor TMemberList.Create;
begin
  inherited Create;
  FItems := TStringList.Create;
  FItems.Sorted := True;
  FItems.Duplicates := dupError;
end;

destructor TMemberList.Destroy;
begin
  Clear;
  FItems.Free;
  inherited Destroy;
end;

function KeyOf(Number: Integer): string;
begin
  Result := Format('%.8d', [Number]);
end;

function TMemberList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TMemberList.GetItem(Index: Integer): TMember;
begin
  Result := TMember(FItems.Objects[Index]);
end;

procedure TMemberList.Clear;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    FItems.Objects[I].Free;
  FItems.Clear;
end;

procedure TMemberList.Add(Member: TMember);
begin
  if FItems.IndexOf(KeyOf(Member.Number)) >= 0 then
  begin
    Member.Free;
    raise EMemberError.Create('Member already exists');
  end;
  FItems.AddObject(KeyOf(Member.Number), Member);
end;

function TMemberList.Find(Number: Integer): TMember;
var
  Index: Integer;
begin
  Index := FItems.IndexOf(KeyOf(Number));
  if Index < 0 then
    raise EMemberError.CreateFmt('Member %d not found', [Number]);
  Result := Items[Index];
end;

end.
