unit CgLog;

interface

uses Classes, CgTypes, CgManifest;

type
  { Writes down each change of status while it listens }
  TStatusLog = class
  private
    FLines: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure StatusChanged(Container: TContainer; Before: TContainerStatus);
    function Text: string;
  end;

  { Counts the containers that a lorry can take away }
  TYardCounter = class
  private
    FReady: Integer;
  public
    procedure StatusChanged(Container: TContainer; Before: TContainerStatus);
    property Ready: Integer read FReady;
  end;

implementation

uses CgNumbers;

constructor TStatusLog.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TStatusLog.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TStatusLog.StatusChanged(Container: TContainer; Before: TContainerStatus);
var
  Line: string;
begin
  Line := ShownNumber(Container.Number) + ' ' + StatusTexts[Before] + ' -> ' +
    StatusTexts[Container.Status];
  if Container.Note <> '' then
    Line := Line + ' (' + Container.Note + ')';
  FLines.Add(Line);
end;

function TStatusLog.Text: string;
begin
  Result := FLines.Text;
end;

procedure TYardCounter.StatusChanged(Container: TContainer; Before: TContainerStatus);
begin
  if Container.Status = csReleased then
    Inc(FReady)
  else if Before = csReleased then
    Dec(FReady);
end;

end.
