unit AuBoard;

interface

type
  { What the big screen in the room shows. The program of the screen reads the same memory. }
  TBoard = class
  private
    FMapping: THandle;
    FView: Pointer;
  public
    constructor Create(const Name: string);
    destructor Destroy; override;
    procedure Show(Lot, Amount, Asking, Paddle: Integer; const Title: string);
    procedure Clear(const Message: string);
  end;

implementation

uses Windows, SysUtils, AuTypes;

const
  TitleSize = 48;
  BoardMark = $4F425541;

type
  PBoardData = ^TBoardData;
  TBoardData = packed record
    Mark: Integer;
    Changes: Integer;
    Lot: Integer;
    Amount: Integer;
    Asking: Integer;
    Paddle: Integer;
    Title: array[0..TitleSize - 1] of AnsiChar;
  end;

constructor TBoard.Create(const Name: string);
begin
  inherited Create;
  FMapping := CreateFileMapping(INVALID_HANDLE_VALUE, nil, PAGE_READWRITE, 0,
    SizeOf(TBoardData), PChar(Name));
  if FMapping = 0 then
    raise EAuctionError.Create('The screen cannot be reached');
  FView := MapViewOfFile(FMapping, FILE_MAP_WRITE, 0, 0, 0);
  if FView = nil then
    raise EAuctionError.Create('The screen cannot be reached');
  PBoardData(FView)^.Changes := 0;
  PBoardData(FView)^.Mark := BoardMark;
end;

destructor TBoard.Destroy;
begin
  if FView <> nil then
    UnmapViewOfFile(FView);
  if FMapping <> 0 then
    CloseHandle(FMapping);
  inherited Destroy;
end;

procedure TBoard.Show(Lot, Amount, Asking, Paddle: Integer; const Title: string);
var
  Data: PBoardData;
begin
  Data := FView;
  Data^.Lot := Lot;
  Data^.Amount := Amount;
  Data^.Asking := Asking;
  Data^.Paddle := Paddle;
  StrPLCopy(Data^.Title, AnsiString(Title), TitleSize - 1);
  Inc(Data^.Changes);
end;

procedure TBoard.Clear(const Message: string);
begin
  Show(0, 0, 0, 0, Message);
end;

end.
