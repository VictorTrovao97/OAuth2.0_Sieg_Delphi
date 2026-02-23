unit SiegAuthClient;

interface

uses
  System.SysUtils, System.Classes, System.JSON, System.Net.HttpClient,
  System.Net.URLClient, SiegAuthOptions, SiegAuthToken, SiegAuthStorage, SiegAuthErrors;

type
  /// <summary>Cliente de alto nível que encapsula todo o fluxo OAuth 2.0 com a SIEG, incluindo auto-refresh.</summary>
  TSiegIntegrationClient = class
  strict private
    FHttpClient: TNetHTTPClient;
    FOptions: TSiegOAuthOptions;
    FTokenStore: ISiegTokenStore;
    function PostJson(const AUrl: string; const APayload: TJSONObject): TJSONObject;
    procedure RefreshTokenInternal(const AAccessToken: string);
  public
    constructor Create(AOptions: TSiegOAuthOptions; const ATokenStore: ISiegTokenStore);
    destructor Destroy; override;
    /// <summary>Gera a URL de autorização da SIEG para redirecionar o usuário.</summary>
    function GetAuthorizationUrl(const AState: string; const AAccessLevel: string = ''): string;
    /// <summary>Conclui o fluxo de autorização com o token temporário recebido no callback.</summary>
    procedure CompleteAuthorization(const AAccountKey, ATemporaryAccessToken, AState: string);
    /// <summary>Obtém um access token válido para a conta. Se próximo de expirar, faz auto-refresh.</summary>
    function GetValidAccessToken(const AAccountKey: string): string;
    /// <summary>Revoga o token da conta na SIEG e remove do armazenamento local.</summary>
    procedure Revoke(const AAccountKey: string);
  end;

implementation

uses
  System.NetEncoding, System.DateUtils;

function UtcNow: TDateTime;
begin
  Result := TTimeZone.Local.ToUniversalTime(Now);
end;

function JsonGetBool(O: TJSONObject; const Name: string; Default: Boolean): Boolean;
var
  V: TJSONValue;
begin
  V := O.GetValue(Name);
  if (V = nil) or not (V is TJSONBool) then
    Exit(Default);
  Result := TJSONBool(V).AsBoolean;
end;

function JsonGetInt(O: TJSONObject; const Name: string; Default: Integer): Integer;
var
  V: TJSONValue;
begin
  V := O.GetValue(Name);
  if V = nil then
    Exit(Default);
  if V is TJSONNumber then
    Result := TJSONNumber(V).AsInt
  else
    Result := StrToIntDef(V.Value, Default);
end;

function JsonGetStr(O: TJSONObject; const Name: string; const Default: string): string;
var
  V: TJSONValue;
begin
  V := O.GetValue(Name);
  if V = nil then
    Exit(Default);
  Result := V.Value;
end;

{ TSiegIntegrationClient }

constructor TSiegIntegrationClient.Create(AOptions: TSiegOAuthOptions; const ATokenStore: ISiegTokenStore);
begin
  inherited Create;
  if AOptions = nil then
    raise EArgumentException.Create('Options não pode ser nil.');
  if Trim(AOptions.ClientId) = '' then
    raise EArgumentException.Create('ClientId deve ser configurado em TSiegOAuthOptions.');
  if Trim(AOptions.SecretKey) = '' then
    raise EArgumentException.Create('SecretKey deve ser configurada em TSiegOAuthOptions.');
  if Trim(AOptions.RedirectUri) = '' then
    raise EArgumentException.Create('RedirectUri deve ser configurada em TSiegOAuthOptions.');
  FOptions := AOptions;
  FTokenStore := ATokenStore;
  FHttpClient := TNetHTTPClient.Create(nil);
  FHttpClient.ConnectionTimeout := 10000;
  FHttpClient.ResponseTimeout := 10000;
end;

destructor TSiegIntegrationClient.Destroy;
begin
  FHttpClient.Free;
  inherited;
end;

function TSiegIntegrationClient.GetAuthorizationUrl(const AState: string; const AAccessLevel: string): string;
var
  Base, Level, Q: string;
begin
  if Trim(AState) = '' then
    raise EArgumentException.Create('state não pode ser vazio.');
  Level := AAccessLevel;
  if Level = '' then
    Level := FOptions.DefaultAccessLevel;
  if Level = '' then
    Level := SIEG_DEFAULT_ACCESS_LEVEL;
  Base := Trim(FOptions.BaseAuthorizeUrl);
  if (Base <> '') and (Base[Length(Base)] = '/') then
    SetLength(Base, Length(Base) - 1);
  Q := 'clientId=' + TNetEncoding.URL.Encode(FOptions.ClientId) +
       '&state=' + TNetEncoding.URL.Encode(AState) +
       '&accessLevel=' + TNetEncoding.URL.Encode(Level);
  if (Base <> '') and (Pos('?', Base) > 0) then
    Result := Base + '&' + Q
  else
    Result := Base + '?' + Q;
end;

procedure TSiegIntegrationClient.CompleteAuthorization(const AAccountKey, ATemporaryAccessToken, AState: string);
var
  Url: string;
  Payload, Response, Data: TJSONObject;
  JVal: TJSONValue;
  AccessToken: string;
  ExpiresAt: TDateTime;
  Token: TSiegToken;
begin
  if Trim(AAccountKey) = '' then
    raise EArgumentException.Create('accountKey não pode ser vazio.');
  if Trim(ATemporaryAccessToken) = '' then
    raise EArgumentException.Create('temporaryAccessToken não pode ser vazio.');
  if Trim(AState) = '' then
    raise EArgumentException.Create('state não pode ser vazio.');
  Url := Trim(FOptions.BaseApiUrl);
  if (Url <> '') and (Url[Length(Url)] = '/') then
    SetLength(Url, Length(Url) - 1);
  Url := Url + '/generate-token';
  Payload := TJSONObject.Create;
  try
    Payload.AddPair('AccessToken', ATemporaryAccessToken);
    Payload.AddPair('State', AState);
    Payload.AddPair('RedirectUri', FOptions.RedirectUri);
    Response := PostJson(Url, Payload);
    try
      if not JsonGetBool(Response, 'IsSuccess', False) then
        raise ESiegAuthException.Create('Falha ao gerar token definitivo na SIEG. ' +
          'StatusCode=' + IntToStr(JsonGetInt(Response, 'StatusCode', 0)) + ', Error=''' +
          JsonGetStr(Response, 'ErrorMessage', '') + '''.');
      JVal := Response.GetValue('Data');
      if (JVal = nil) or not (JVal is TJSONObject) then
        raise ESiegAuthException.Create('Falha ao gerar token definitivo na SIEG. Resposta sem Data.');
      Data := TJSONObject(JVal);
      AccessToken := JsonGetStr(Data, 'AccessToken', '');
      if Trim(AccessToken) = '' then
        raise ESiegAuthException.Create('Falha ao gerar token definitivo na SIEG. AccessToken vazio.');
      ExpiresAt := IncDay(UtcNow, 30);
      Token := TSiegToken.Create(AccessToken, ExpiresAt, '');
      try
        FTokenStore.SaveToken(AAccountKey, Token);
      except
        Token.Free;
        raise;
      end;
    finally
      Response.Free;
    end;
  finally
    Payload.Free;
  end;
end;

function TSiegIntegrationClient.GetValidAccessToken(const AAccountKey: string): string;
var
  Token: TSiegToken;
  ToleranceSeconds: Integer;
  Renewed: TSiegToken;
  OwnsToken: Boolean;
begin
  if Trim(AAccountKey) = '' then
    raise EArgumentException.Create('accountKey não pode ser vazio.');
  Token := FTokenStore.GetToken(AAccountKey);
  if Token = nil then
    raise ESiegAuthException.Create(Format('Nenhum token SIEG encontrado para a conta ''%s''. ' +
      'Certifique-se de ter concluído o fluxo de autorização.', [AAccountKey]));
  OwnsToken := True;
  try
    ToleranceSeconds := FOptions.AutoRefreshThresholdSeconds;
    if Token.IsExpired(0, ToleranceSeconds) then
    begin
      RefreshTokenInternal(Token.AccessToken);
      Renewed := TSiegToken.Create(Token.AccessToken, IncDay(UtcNow, 30), Token.RefreshToken);
      try
        FTokenStore.SaveToken(AAccountKey, Renewed);
        Token.Free;
        Token := Renewed;
        OwnsToken := False;
        Renewed := nil;
      except
        Renewed.Free;
        raise;
      end;
    end;
    Result := Token.AccessToken;
  finally
    if OwnsToken then
      Token.Free;
  end;
end;

procedure TSiegIntegrationClient.Revoke(const AAccountKey: string);
var
  Token: TSiegToken;
  Url: string;
  Payload, Response: TJSONObject;
begin
  if Trim(AAccountKey) = '' then
    raise EArgumentException.Create('accountKey não pode ser vazio.');
  Token := FTokenStore.GetToken(AAccountKey);
  if Token = nil then
    Exit;
  try
    Url := Trim(FOptions.BaseApiUrl);
    if (Url <> '') and (Url[Length(Url)] = '/') then
      SetLength(Url, Length(Url) - 1);
    Url := Url + '/revoke';
    Payload := TJSONObject.Create;
    try
      Payload.AddPair('Token', Token.AccessToken);
      Response := PostJson(Url, Payload);
      try
        if not JsonGetBool(Response, 'IsSuccess', False) then
          raise ESiegAuthException.Create(Format('Falha ao revogar token na SIEG para conta ''%s''. ' +
            'StatusCode=%d, Error=''%s''.',
            [AAccountKey, JsonGetInt(Response, 'StatusCode', 0), JsonGetStr(Response, 'ErrorMessage', '')]));
      finally
        Response.Free;
      end;
    finally
      Payload.Free;
    end;
    FTokenStore.DeleteToken(AAccountKey);
  finally
    Token.Free;
  end;
end;

procedure TSiegIntegrationClient.RefreshTokenInternal(const AAccessToken: string);
var
  Url: string;
  Payload, Response: TJSONObject;
begin
  Url := Trim(FOptions.BaseApiUrl);
  if (Url <> '') and (Url[Length(Url)] = '/') then
    SetLength(Url, Length(Url) - 1);
  Url := Url + '/refresh';
  Payload := TJSONObject.Create;
  try
    Payload.AddPair('Token', AAccessToken);
    Response := PostJson(Url, Payload);
    try
      if not JsonGetBool(Response, 'IsSuccess', False) then
        raise ESiegAuthException.Create('Falha ao atualizar token na SIEG. ' +
          'StatusCode=' + IntToStr(JsonGetInt(Response, 'StatusCode', 0)) + ', Error=''' +
          JsonGetStr(Response, 'ErrorMessage', '') + '''.');
    finally
      Response.Free;
    end;
  finally
    Payload.Free;
  end;
end;

function TSiegIntegrationClient.PostJson(const AUrl: string; const APayload: TJSONObject): TJSONObject;
var
  Stream: TStringStream;
  Headers: TNetHeaders;
  Resp: IHTTPResponse;
  BodyStr: string;
  JVal: TJSONValue;
  Msg: string;
begin
  Stream := TStringStream.Create(APayload.ToJSON, TEncoding.UTF8);
  try
    SetLength(Headers, 3);
    Headers[0] := TNetHeader.Create('Content-Type', 'application/json');
    Headers[1] := TNetHeader.Create('X-Client-Id', FOptions.ClientId);
    Headers[2] := TNetHeader.Create('X-Secret-Key', FOptions.SecretKey);
    try
      Resp := FHttpClient.Post(AUrl, Stream, nil, Headers);
    except
      on E: Exception do
        raise ESiegHttpException.Create(0, '', 'Chamada HTTP para ''' + AUrl + ''' falhou: ' + E.Message);
    end;
    BodyStr := Resp.ContentAsString;
    JVal := TJSONObject.ParseJSONValue(BodyStr);
    if (JVal = nil) or not (JVal is TJSONObject) then
      raise ESiegAuthException.Create('Não foi possível desserializar a resposta JSON de ''' + AUrl + '''.');
    Result := TJSONObject(JVal);
  finally
    Stream.Free;
  end;
end;

end.
