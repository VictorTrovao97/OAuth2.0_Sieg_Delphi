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
begin
  // Par de nome/valor alternados: ['ClientId','xxx','SecretKey','yyy',...]
  // Opcional: em projetos reais pode-se usar um TStrings ou record.
  // Por simplicidade, o emissor define as propriedades diretamente após Create.
end;

end.
