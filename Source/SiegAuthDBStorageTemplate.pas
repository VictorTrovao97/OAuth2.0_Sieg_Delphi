unit SiegAuthDBStorageTemplate;

interface

uses
  System.SysUtils, System.Classes, 
  SiegAuthToken, SiegAuthStorage,
  // Exemplo usando FireDAC (Pode ser adaptado para dbExpress, ADO, UniDAC, etc.)
  FireDAC.Comp.Client, FireDAC.Stan.Param;

type
  /// <summary>
  /// Template/Exemplo de como implementar o armazenamento do Token SIEG em um Banco de Dados.
  /// A tabela esperada neste exemplo teria a estrutura aproximada:
  /// CREATE TABLE SIEG_TOKENS (
  ///   AccountKey VARCHAR(100) PRIMARY KEY,
  ///   AccessToken VARCHAR(2000),
  ///   ExpiresAt DATETIME,
  ///   RefreshToken VARCHAR(2000)
  /// );
  /// </summary>
  TSiegFireDacTokenStore = class(TInterfacedObject, ISiegTokenStore)
  strict private
    FConnection: TFDConnection;
  public
    /// <summary>
    /// Recebe a conexão do banco de dados no construtor.
    /// Em projetos reais, você pode usar um DataModule global em vez de passar a conexão.
    /// </summary>
    constructor Create(AConnection: TFDConnection);

    function GetToken(const AAccountKey: string): TSiegToken;
    procedure SaveToken(const AAccountKey: string; AToken: TSiegToken);
    procedure DeleteToken(const AAccountKey: string);
  end;

implementation

{ TSiegFireDacTokenStore }

constructor TSiegFireDacTokenStore.Create(AConnection: TFDConnection);
begin
  inherited Create;
  FConnection := AConnection;
end;

function TSiegFireDacTokenStore.GetToken(const AAccountKey: string): TSiegToken;
var
  Query: TFDQuery;
  AccessToken, RefreshToken: string;
  ExpiresAt: TDateTime;
begin
  Result := nil;
  Query := TFDQuery.Create(nil);
  try
    Query.Connection := FConnection;
    // Consulta o token associado a esta chave de conta (CNPJ, ID Empresa, etc.)
    Query.SQL.Text := 'SELECT AccessToken, ExpiresAt, RefreshToken FROM SIEG_TOKENS WHERE AccountKey = :AccountKey';
    Query.ParamByName('AccountKey').AsString := AAccountKey;
    Query.Open;

    if not Query.IsEmpty then
    begin
      AccessToken := Query.FieldByName('AccessToken').AsString;
      ExpiresAt := Query.FieldByName('ExpiresAt').AsDateTime;
      RefreshToken := Query.FieldByName('RefreshToken').AsString;

      // Retorna a instância do token preenchida com os dados do banco
      Result := TSiegToken.Create(AccessToken, ExpiresAt, RefreshToken);
    end;
  finally
    Query.Free;
  end;
end;

procedure TSiegFireDacTokenStore.SaveToken(const AAccountKey: string; AToken: TSiegToken);
var
  Query: TFDQuery;
begin
  Query := TFDQuery.Create(nil);
  try
    Query.Connection := FConnection;
    
    // Deleta o anterior caso exista, para garantir que o insert será limpo
    // (Poderia usar UPSERT / MERGE dependendo do seu banco de dados)
    Query.SQL.Text := 'DELETE FROM SIEG_TOKENS WHERE AccountKey = :AccountKey';
    Query.ParamByName('AccountKey').AsString := AAccountKey;
    Query.ExecSQL;

    // Insere o novo token
    Query.SQL.Text := 
      'INSERT INTO SIEG_TOKENS (AccountKey, AccessToken, ExpiresAt, RefreshToken) ' +
      'VALUES (:AccountKey, :AccessToken, :ExpiresAt, :RefreshToken)';
      
    Query.ParamByName('AccountKey').AsString := AAccountKey;
    Query.ParamByName('AccessToken').AsString := AToken.AccessToken;
    Query.ParamByName('ExpiresAt').AsDateTime := AToken.ExpiresAt; // Data de Expiração (Calculada automaticamente pelo client)
    Query.ParamByName('RefreshToken').AsString := AToken.RefreshToken;
    
    Query.ExecSQL;
  finally
    Query.Free;
  end;
end;

procedure TSiegFireDacTokenStore.DeleteToken(const AAccountKey: string);
var
  Query: TFDQuery;
begin
  Query := TFDQuery.Create(nil);
  try
    Query.Connection := FConnection;
    Query.SQL.Text := 'DELETE FROM SIEG_TOKENS WHERE AccountKey = :AccountKey';
    Query.ParamByName('AccountKey').AsString := AAccountKey;
    Query.ExecSQL;
  finally
    Query.Free;
  end;
end;

end.
