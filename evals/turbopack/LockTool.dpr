program LockTool;
{ Drives the non-visual core of LockBox3 from the command line. lockbox.py judges the output.

  LockTool hash <algorithm> <file>...          one digest per line
  LockTool cipher <algorithm> <key> <block>    the block encrypted, and decrypted again
  LockTool codec <algorithm> <chain> <text>    Delphi only: a text encrypted and read back
  Keys, blocks and results are in hexadecimal. The text is UTF-16 in hexadecimal. }
{$APPTYPE CONSOLE}
uses
  SysUtils, Classes, uTPLb_HashDsc, uTPLb_BlockCipher, uTPLb_StreamCipher, uTPLb_MD5, uTPLb_SHA1,
  uTPLb_SHA2, uTPLb_AES, uTPLb_DES, uTPLb_3DES, uTPLb_BlowFish, uTPLb_TwoFish
  {$IFNDEF FPC}, uTPLb_Codec, uTPLb_CryptographicLibrary{$ENDIF};

function FromHex(const Hex: string): TMemoryStream;
var
  I: Integer;
  B: Byte;
begin
  Result := TMemoryStream.Create;
  for I := 0 to Length(Hex) div 2 - 1 do
  begin
    B := StrToInt('$' + Copy(Hex, I * 2 + 1, 2));
    Result.Write(B, 1);
  end;
  Result.Position := 0;
end;

function ToHex(Stream: TMemoryStream): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to Integer(Stream.Size) - 1 do
    Result := Result + LowerCase(IntToHex(PByte(PAnsiChar(Stream.Memory) + I)^, 2));
end;

procedure Hash(const Name, FileName: string);
var
  Descriptor: IHashDsc;
  Hasher: IHasher;
  Block, Digest: TMemoryStream;
  Source: TFileStream;
  Size, Count: Integer;
begin
  if Name = 'md5' then Descriptor := TMD5.Create
  else if Name = 'sha1' then Descriptor := TSHA1.Create
  else if Name = 'sha224' then Descriptor := TSHA2.Create(SHA_224)
  else if Name = 'sha256' then Descriptor := TSHA2.Create(SHA_256)
  else if Name = 'sha384' then Descriptor := TSHA2.Create(SHA_348)
  else if Name = 'sha512' then Descriptor := TSHA2.Create(SHA_512)
  else if Name = 'sha512_224' then Descriptor := TSHA2.Create(SHA_512_224)
  else if Name = 'sha512_256' then Descriptor := TSHA2.Create(SHA_512_256)
  else raise Exception.Create('unknown hash');
  Hasher := Descriptor.MakeHasher(nil);
  Size := Descriptor.UpdateSize div 8;
  Block := TMemoryStream.Create;
  Digest := TMemoryStream.Create;
  Digest.Size := Descriptor.DigestSize div 8;
  Source := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  repeat
    Block.Size := Size;
    Count := Source.Read(Block.Memory^, Size);
    Block.Position := 0;
    if Count = Size then
      Hasher.Update(Block);
  until Count < Size;
  Block.Position := Count;      { says how much of the last block is used }
  Hasher.End_Hash(Block, Digest);
  Writeln(ToHex(Digest));
end;

function Cipher(const Name: string): IBlockCipher;
begin
  if Copy(Name, 1, 3) = 'aes' then Result := TAES.Create(StrToInt(Copy(Name, 4, 3)))
  else if Name = 'des' then Result := TDES.Create
  else if Name = '3des2' then Result := T3DES.Create
  else if Name = '3des3' then Result := T3DES_KO1.Create
  else if Name = 'blowfish' then Result := TBlowFish.Create
  else if Name = 'twofish' then Result := TTwoFish.Create
  else raise Exception.Create('unknown cipher');
end;

procedure OneBlock(const Name, KeyHex, BlockHex: string);
var
  Algorithm: IBlockCipher;
  Codec: IBlockCodec;
  Plain, Encrypted, Again: TMemoryStream;
begin
  Algorithm := Cipher(Name);
  Codec := Algorithm.MakeBlockCodec(Algorithm.GenerateKey(FromHex(KeyHex)));
  Plain := FromHex(BlockHex);
  Encrypted := TMemoryStream.Create;
  Encrypted.Size := Plain.Size;
  Again := TMemoryStream.Create;
  Again.Size := Plain.Size;
  Codec.Encrypt_Block(Plain, Encrypted);
  Encrypted.Position := 0;
  Codec.Decrypt_Block(Again, Encrypted);
  Writeln(ToHex(Encrypted));
  Writeln(ToHex(Again));
end;

{$IFNDEF FPC}
procedure CodecText(const CipherId, ChainId, Hex: string);
var
  Codec: TCodec;
  Lib: TCryptographicLibrary;
  Plain, Encrypted, Again: string;
  I: Integer;
begin
  Plain := '';
  for I := 0 to Length(Hex) div 4 - 1 do
    Plain := Plain + Char(StrToInt('$' + Copy(Hex, I * 4 + 1, 4)));
  Lib := TCryptographicLibrary.Create(nil);
  Codec := TCodec.Create(nil);
  Codec.CryptoLibrary := Lib;
  Codec.StreamCipherId := 'native.StreamToBlock';
  Codec.BlockCipherId := CipherId;
  Codec.ChainModeId := ChainId;
  Codec.Encoding := TEncoding.UTF8;
  Codec.Password := 'S3cret';
  Codec.EncryptString(Plain, Encrypted, TEncoding.UTF8);
  Codec.Reset;
  Codec.DecryptString(Again, Encrypted, TEncoding.UTF8);
  if (Encrypted = '') or (Encrypted = Plain) then
    raise Exception.Create('nothing was encrypted');
  for I := 1 to Length(Again) do
    Write(LowerCase(IntToHex(Ord(Again[I]), 4)));
  Writeln;
end;
{$ENDIF}

var
  I: Integer;
begin
  try
    if ParamStr(1) = 'hash' then
      for I := 3 to ParamCount do
        Hash(ParamStr(2), ParamStr(I))
    else if ParamStr(1) = 'cipher' then
      OneBlock(ParamStr(2), ParamStr(3), ParamStr(4))
{$IFNDEF FPC}
    else if ParamStr(1) = 'codec' then
      CodecText(ParamStr(2), ParamStr(3), ParamStr(4))
{$ENDIF}
    else
      raise Exception.Create('unknown command');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
