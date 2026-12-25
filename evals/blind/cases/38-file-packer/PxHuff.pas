unit PxHuff;

interface

uses Classes;

{ Packing with a tree of codes. The layout is in docs/archive-format.md }
procedure PackTree(Source: TCustomMemoryStream; Target: TStream);
procedure UnpackTree(Source, Target: TStream; Size: Integer);

implementation

uses SysUtils, PxTypes, PxBits, PxTree;

procedure WriteWeights(Target: TStream; const Weights: TWeights);
var
  I, Count: Integer;
  Value: Byte;
begin
  Count := 0;
  for I := 0 to 255 do
    if Weights[I] > 0 then
      Inc(Count);
  Value := Count - 1;
  Target.WriteBuffer(Value, 1);
  for I := 0 to 255 do
    if Weights[I] > 0 then
    begin
      Value := I;
      Target.WriteBuffer(Value, 1);
      Target.WriteBuffer(Weights[I], 4);
    end;
end;

procedure ReadWeights(Source: TStream; var Weights: TWeights);
var
  I: Integer;
  Last, Symbol: Byte;
begin
  FillChar(Weights, SizeOf(Weights), 0);
  Source.ReadBuffer(Last, 1);
  for I := 0 to Last do
  begin
    Source.ReadBuffer(Symbol, 1);
    Source.ReadBuffer(Weights[Symbol], 4);
  end;
end;

procedure PackTree(Source: TCustomMemoryStream; Target: TStream);
var
  Weights: TWeights;
  Paths: array[Byte] of string;
  Tree: TCodeTree;
  Bits: TBitWriter;
  Data: ^Byte;
  I, J: Integer;
begin
  FillChar(Weights, SizeOf(Weights), 0);
  Data := Source.Memory;
  for I := 1 to Source.Size do
  begin
    Inc(Weights[Data^]);
    Inc(Data);
  end;
  Tree := TCodeTree.Create(Weights);
  try
    WriteWeights(Target, Weights);
    for I := 0 to 255 do
      if Weights[I] > 0 then
        Paths[I] := Tree.PathOf(I);
  finally
    Tree.Free;
  end;
  Bits := TBitWriter.Create(Target);
  try
    Data := Source.Memory;
    for I := 1 to Source.Size do
    begin
      for J := 1 to Length(Paths[Data^]) do
        Bits.Put(Paths[Data^][J] = '1');
      Inc(Data);
    end;
    Bits.Flush;
  finally
    Bits.Free;
  end;
end;

procedure UnpackTree(Source, Target: TStream; Size: Integer);
var
  Weights: TWeights;
  Tree: TCodeTree;
  Bits: TBitReader;
  Node: PNode;
  Symbol: Byte;
  I: Integer;
begin
  ReadWeights(Source, Weights);
  Bits := nil;
  Tree := TCodeTree.Create(Weights);
  try
    Bits := TBitReader.Create(Source);
    for I := 1 to Size do
    begin
      Node := Tree.Root;
      if Node^.Left = nil then
        Bits.Get;
      while Node^.Left <> nil do
        if Bits.Get then
          Node := Node^.Right
        else
          Node := Node^.Left;
      Symbol := Node^.Symbol;
      Target.WriteBuffer(Symbol, 1);
    end;
  finally
    Bits.Free;
    Tree.Free;
  end;
end;

end.
