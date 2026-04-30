unit SiegAuthOptions;

interface

uses
  System.SysUtils;

type
  /// <summary>Opções de configuração para autenticação OAuth 2.0 com a SIEG.</summary>
  TSiegOAuthOptions = class
  public
    /// <summary>ClientId fornecido pela SIEG.</summary>
    ClientId: string;
    /// <summary>Secret Key fornecida pela SIEG (header X-Secret-Key).</summary>
    SecretKey: string;
    /// <summary>URL de callback configurada na SIEG (RedirectUri).</summary>
    RedirectUri: string;
    /// <summary>URL base da tela de autorização OAuth 2.0.</summary>
    BaseAuthorizeUrl: string;
    /// <summary>URL base dos endpoints OAuth (generate-token, refresh, revoke).</summary>
    BaseApiUrl: string;
    /// <summary>Nível de acesso padrão (read, write, fullAccess).</summary>
    DefaultAccessLevel: string;
    /// <summary>Antecedência para auto-refresh em segundos. Padrão: 5 dias (refresh no 25º dia).</summary>
    AutoRefreshThresholdSeconds: Integer;
  public
    constructor Create;
    /// <summary>Configura várias opções de uma vez. Chaves: ClientId, SecretKey, RedirectUri, etc.</summary>
    procedure AssignFrom(const AOptions: TArray<string>); overload;
  end;

const
  SIEG_DEFAULT_AUTHORIZE_URL = 'https://app.sieg.com/AuthorizeAccess.aspx';
  SIEG_DEFAULT_API_URL = 'https://api.sieg.com/api/v1/oauth/';
  SIEG_DEFAULT_ACCESS_LEVEL = 'write';
  SIEG_AUTO_REFRESH_THRESHOLD_SECONDS = 432000; // 5 dias

implementation

{ TSiegOAuthOptions }

constructor TSiegOAuthOptions.Create;
begin
  inherited Create;
  ClientId := '';
  SecretKey := '';
  RedirectUri := '';
  BaseAuthorizeUrl := SIEG_DEFAULT_AUTHORIZE_URL;
  BaseApiUrl := SIEG_DEFAULT_API_URL;
  DefaultAccessLevel := SIEG_DEFAULT_ACCESS_LEVEL;
  AutoRefreshThresholdSeconds := SIEG_AUTO_REFRESH_THRESHOLD_SECONDS;
end;

procedure TSiegOAuthOptions.AssignFrom(const AOptions: TArray<string>);
var
  I: Integer;
  Key, Value: string;
begin
  // Par de nome/valor alternados: ['ClientId','xxx','SecretKey','yyy',...]
  I := 0;
  while I < Length(AOptions) - 1 do
  begin
    Key := Trim(AOptions[I]);
    Value := AOptions[I + 1];
    
    if SameText(Key, 'ClientId') then
      ClientId := Value
    else if SameText(Key, 'SecretKey') then
      SecretKey := Value
    else if SameText(Key, 'RedirectUri') then
      RedirectUri := Value
    else if SameText(Key, 'BaseAuthorizeUrl') then
      BaseAuthorizeUrl := Value
    else if SameText(Key, 'BaseApiUrl') then
      BaseApiUrl := Value
    else if SameText(Key, 'DefaultAccessLevel') then
      DefaultAccessLevel := Value
    else if SameText(Key, 'AutoRefreshThresholdSeconds') then
      AutoRefreshThresholdSeconds := StrToIntDef(Value, SIEG_AUTO_REFRESH_THRESHOLD_SECONDS);
      
    Inc(I, 2);
  end;
end;

end.
