unit SiegAuthStorage;

interface

uses
  System.SysUtils, System.Generics.Collections, SiegAuthToken;

type
  /// <summary>Abstração de armazenamento de tokens por conta/empresa.</summary>
  ISiegTokenStore = interface
    ['{B5D5E6A1-8C2F-4E9B-9A3D-1F7E8C4B2A0D}']
    function GetToken(const AAccountKey: string): TSiegToken;
    procedure SaveToken(const AAccountKey: string; AToken: TSiegToken);
    procedure DeleteToken(const AAccountKey: string);
  end;

  /// <summary>Implementação em memória de ISiegTokenStore. Adequada para testes e cenários simples.</summary>
  TInMemorySiegTokenStore = class(TInterfacedObject, ISiegTokenStore)
  strict private
    FTokens: TDictionary<string, TSiegToken>;
  public
    constructor Create;
    destructor Destroy; override;
    function GetToken(const AAccountKey: string): TSiegToken;
    procedure SaveToken(const AAccountKey: string; AToken: TSiegToken);
    procedure DeleteToken(const AAccountKey: string);
  end;

implementation

{ TInMemorySiegTokenStore }

constructor TInMemorySiegTokenStore.Create;
begin
  inherited Create;
  FTokens := TDictionary<string, TSiegToken>.Create;
end;

destructor TInMemorySiegTokenStore.Destroy;
var
  T: TSiegToken;
begin
  for T in FTokens.Values do
    T.Free;
  FTokens.Free;
  inherited;
end;

function TInMemorySiegTokenStore.GetToken(const AAccountKey: string): TSiegToken;
var
  Stored: TSiegToken;
begin
  Result := nil;
  if FTokens.TryGetValue(AAccountKey, Stored) then
    Result := TSiegToken.Create(Stored.AccessToken, Stored.ExpiresAt, Stored.RefreshToken);
end;

procedure TInMemorySiegTokenStore.SaveToken(const AAccountKey: string; AToken: TSiegToken);
var
  Old: TSiegToken;
begin
  if FTokens.TryGetValue(AAccountKey, Old) then
    Old.Free;
  FTokens.AddOrSetValue(AAccountKey, AToken);
end;

procedure TInMemorySiegTokenStore.DeleteToken(const AAccountKey: string);
var
  T: TSiegToken;
begin
  if FTokens.TryGetValue(AAccountKey, T) then
  begin
    FTokens.Remove(AAccountKey);
    T.Free;
  end;
end;

end.
