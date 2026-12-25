unit DbfTypes;

interface

uses SysUtils;

type
  EDbfError = class(Exception);

  TDbfKind = (dkChar, dkNumber, dkDate, dkLogical, dkMemo);

  TDbfField = record
    Name: string;
    Kind: TDbfKind;
    Size: Integer;
    Decimals: Integer;
    Offset: Integer;       { in the record, 0 is the mark of deleted records }
  end;

const
  KindLetters: array[TDbfKind] of Char = ('C', 'N', 'D', 'L', 'M');
  VersionPlain = $03;
  VersionMemo = $83;
  EndOfFields = $0D;
  EndOfFile = $1A;

procedure DbfFail(const Reason: string);
procedure DbfFailFmt(const Reason: string; const Args: array of const);

implementation

procedure DbfFail(const Reason: string);
begin
  raise EDbfError.Create(Reason);
end;

procedure DbfFailFmt(const Reason: string; const Args: array of const);
begin
  raise EDbfError.CreateFmt(Reason, Args);
end;

end.
