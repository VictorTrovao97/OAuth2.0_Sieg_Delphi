unit SiegAuthErrors;

interface

uses
  System.SysUtils;

type
  /// <summary>Exceção base para erros de autenticação com a SIEG.</summary>
  ESiegAuthException = class(Exception)
  end;

  /// <summary>Representa um erro HTTP retornado pelos endpoints OAuth 2.0 da SIEG.</summary>
  ESiegHttpException = class(ESiegAuthException)
  strict private
    FStatusCode: Integer;
    FResponseBody: string;
  public
    constructor Create(const AStatusCode: Integer; const AResponseBody: string;
      const AMessage: string; AInner: Exception = nil);
    property StatusCode: Integer read FStatusCode;
    property ResponseBody: string read FResponseBody;
  end;

implementation

{ ESiegHttpException }

constructor ESiegHttpException.Create(const AStatusCode: Integer;
  const AResponseBody, AMessage: string; AInner: Exception);
begin
  inherited Create(AMessage);
  FStatusCode := AStatusCode;
  FResponseBody := AResponseBody;
end;

end.
