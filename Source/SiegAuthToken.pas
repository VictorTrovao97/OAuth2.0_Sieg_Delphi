unit SiegAuthToken;

interface

uses
  System.SysUtils, System.DateUtils;

type
  /// <summary>Representa o token definitivo obtido via generate-token, utilizado para consumir as APIs da SIEG.</summary>
  TSiegToken = class
  strict private
    FAccessToken: string;
    FExpiresAt: TDateTime;
    FRefreshToken: string;
  public
    constructor Create(const AAccessToken: string; const AExpiresAt: TDateTime;
      const ARefreshToken: string = '');
    /// <summary>Indica se o token está expirado considerando uma folga (tolerância em segundos).</summary>
    /// <param name="ANow">Instante de comparação (UTC). Se 0, usa Now em UTC.</param>
    /// <param name="AToleranceSeconds">Folga em segundos para antecipar a expiração (padrão 60).</param>
    function IsExpired(const ANow: TDateTime = 0; AToleranceSeconds: Integer = 60): Boolean;
    property AccessToken: string read FAccessToken;
    property ExpiresAt: TDateTime read FExpiresAt;
    property RefreshToken: string read FRefreshToken;
  end;

implementation

function UtcNow: TDateTime;
begin
  Result := TTimeZone.Local.ToUniversalTime(Now);
end;

{ TSiegToken }

constructor TSiegToken.Create(const AAccessToken: string; const AExpiresAt: TDateTime;
  const ARefreshToken: string);
begin
  inherited Create;
  if Trim(AAccessToken) = '' then
    raise EArgumentException.Create('AccessToken não pode ser vazio.');
  FAccessToken := AAccessToken;
  FExpiresAt := AExpiresAt;
  FRefreshToken := ARefreshToken;
end;

function TSiegToken.IsExpired(const ANow: TDateTime; AToleranceSeconds: Integer): Boolean;
var
  Current, Threshold: TDateTime;
begin
  if ANow = 0 then
    Current := UtcNow
  else
    Current := ANow;
  Threshold := IncSecond(FExpiresAt, -AToleranceSeconds);
  Result := Current >= Threshold;
end;

end.
