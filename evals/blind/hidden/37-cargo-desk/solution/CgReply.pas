unit CgReply;

interface

uses CgManifest, CgNotify;

{ Reads the answer of the customs office and returns the number of containers in it }
function ReadReply(const FileName: string; Manifest: TManifest; News: TStatusNews): Integer;

implementation

uses SysUtils, Classes, CgTypes, CgEbcdic;

const
  CardSize = 80;

function StatusOf(const Code: string): TContainerStatus;
begin
  if Code = 'RL' then
    Result := csReleased
  else if Code = 'HD' then
    Result := csHeld
  else if Code = 'RF' then
    Result := csRefused
  else
    raise ECargoError.CreateFmt('The customs office sent the status %s', [Code]);
end;

procedure TakeCard(const Card: string; Manifest: TManifest; News: TStatusNews);
var
  Container: TContainer;
begin
  Container := Manifest.Find(Copy(Card, 2, 11));
  Container.Reference := Trim(Copy(Card, 15, 18));
  Container.Note := Trim(Copy(Card, 33, 48));
  News.Change(Container, StatusOf(Copy(Card, 13, 2)));
end;

function ReadReply(const FileName: string; Manifest: TManifest; News: TStatusNews): Integer;
var
  Memory: TMemoryStream;
  P, Finish: PAnsiChar;
  Card: string;
  I: Integer;
begin
  Result := 0;
  Memory := TMemoryStream.Create;
  try
    Memory.LoadFromFile(FileName);
    if Memory.Size mod CardSize <> 0 then
      raise ECargoError.Create('The answer is incomplete');
    P := Memory.Memory;
    Finish := P + Memory.Size;
    while P < Finish do
    begin
      SetLength(Card, CardSize);
      for I := 1 to CardSize do
        Card[I] := Char(Ord(P[I - 1]));
      Card := FromEbcdic(Card);
      if Card[1] = 'R' then
      begin
        TakeCard(Card, Manifest, News);
        Inc(Result);
      end;
      Inc(P, CardSize);
    end;
  finally
    Memory.Free;
  end;
end;

end.
