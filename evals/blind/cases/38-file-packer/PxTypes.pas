unit PxTypes;

interface

uses SysUtils;

type
  EPackError = class(Exception);

  TPackMethod = (pmStore, pmPairs, pmTree);

  TEntry = record
    Name: string;
    Method: TPackMethod;
    Sealed: Boolean;
    Size: Integer;
    PackedSize: Integer;
    Crc: LongWord;
    Offset: Integer;
    Stamp: Integer;
  end;

const
  MethodNames: array[TPackMethod] of string = ('store', 'pairs', 'tree');
  MaxBlock = 64 * 1024 * 1024;

implementation

end.
