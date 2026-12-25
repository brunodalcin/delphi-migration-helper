unit ProductNames;

interface

uses Classes;

type
  TProductNames = class
  private
    FNames: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function NameOf(const Code: string): string;
  end;

implementation

uses SysUtils;

constructor TProductNames.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
end;

destructor TProductNames.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

procedure TProductNames.LoadFromFile(const FileName: string);
begin
  FNames.LoadFromFile(FileName);
end;

function TProductNames.NameOf(const Code: string): string;
begin
  Result := Trim(FNames.Values[Code]);
  if Result = '' then
    Result := '(unknown)';
end;

end.
