# Sieg.Auth SDK Delphi (OAuth 2.0 SIEG)

Biblioteca Delphi para autenticação OAuth 2.0 da SIEG em sistemas emissores de nota fiscal, com renovação automática do token.

**Fluxo em resumo:** o usuário autoriza na SIEG e é redirecionado para a sua URL com um **token temporário**. Esse token é trocado pelo **token definitivo** (generate-token) e armazenado. O token definitivo é usado nas APIs e renovado automaticamente pelo SDK (ex.: no 25º dia, via refresh). Use sempre a mesma **chave de conta** (ex.: ID da empresa ou CNPJ) em todos os passos.

## Requisitos

- Delphi 10.1 Berlin ou superior (para `System.Net.HttpClient` e `System.JSON`)
- Windows (ou plataformas suportadas pelo RTL)

## Estrutura das units

| Unit | Conteúdo |
|------|----------|
| `SiegAuthErrors.pas` | `ESiegAuthException`, `ESiegHttpException` |
| `SiegAuthOptions.pas` | `TSiegOAuthOptions` (configuração) |
| `SiegAuthToken.pas` | `TSiegToken` (token e `IsExpired`) |
| `SiegAuthStorage.pas` | `ISiegTokenStore`, `TInMemorySiegTokenStore` |
| `SiegAuthClient.pas` | `TSiegIntegrationClient` (fluxo completo) |

Adicione a pasta `Source` ao **Search Path** do seu projeto (Project → Options → Delphi Compiler → Search path).

---

## Configuração

Crie as opções e o cliente com um armazenamento de tokens (em memória ou próprio):

```pascal
uses
  SiegAuthOptions, SiegAuthToken, SiegAuthStorage, SiegAuthClient;

var
  Options: TSiegOAuthOptions;
  TokenStore: ISiegTokenStore;
  Sieg: TSiegIntegrationClient;
begin
  Options := TSiegOAuthOptions.Create;
  try
    Options.ClientId := 'SEU_CLIENT_ID';
    Options.SecretKey := 'SUA_SECRET_KEY';
    Options.RedirectUri := 'https://seu-sistema.com/oauth/callback';
    Options.DefaultAccessLevel := 'write';  // opcional; padrão já é write

    TokenStore := TInMemorySiegTokenStore.Create;
    Sieg := TSiegIntegrationClient.Create(Options, TokenStore);
    try
      // usar Sieg...
    finally
      Sieg.Free;
    end;
  finally
    Options.Free;
  end;
end;
```

**Propriedades de `TSiegOAuthOptions`:**

| Propriedade | Obrigatório | Descrição |
|-------------|-------------|-----------|
| `ClientId` | Sim | Fornecido pela SIEG (portal/credenciais) |
| `SecretKey` | Sim | Fornecida pela SIEG (portal/credenciais) |
| `RedirectUri` | Sim | URL de callback; deve ser a **mesma** cadastrada na SIEG |
| `DefaultAccessLevel` | Não | `read`, `write` ou `fullAccess` (padrão: `write`) |
| `BaseAuthorizeUrl` | Não | URL da tela de autorização (padrão SIEG) |
| `BaseApiUrl` | Não | URL base dos endpoints OAuth (padrão SIEG) |
| `AutoRefreshThresholdSeconds` | Não | Antecedência para renovar em segundos (padrão: 5 dias) |

Em produção, implemente `ISiegTokenStore` com banco de dados ou arquivo.

---

## Instruções para emissores

Use sempre a mesma **chave de conta** (ex.: `EmpresaId`, CNPJ ou ID interno) no passo 1 (ao salvar o state), no passo 2 (CompleteAuthorization), no passo 3 (GetValidAccessToken) e no passo 4 (Revoke).

### 1. Iniciar a conexão com a SIEG

Gere um `state` único e associe à conta que está vinculando (ex.: empresa logada). Salve essa associação (State → chave da conta) em sessão ou banco — no callback você só receberá `state` e `accessToken`, e precisará saber para qual conta completar a integração.

Abra no navegador a URL retornada por `GetAuthorizationUrl`:

```pascal
var
  State, Url: string;
begin
  State := TGUID.NewGuid.ToString;  // Delphi 10.2+; em versões antigas use CreateGUID
  // Salve: State -> EmpresaId (sessão, banco, etc.) para usar no callback

  Url := Sieg.GetAuthorizationUrl(State, 'write');
  // Abra Url no navegador (ShellExecute, TWebBrowser, etc.)
end;
```

### 2. Callback (RedirectUri)

A SIEG redireciona para a sua `RedirectUri` com os parâmetros na query string: `?accessToken=...&state=...`. O `accessToken` recebido aqui é **temporário**; não use esse valor nas chamadas às APIs. O método `CompleteAuthorization` troca esse token temporário pelo **token definitivo** na SIEG e armazena no seu `TokenStore`.

No handler que atende a RedirectUri (leia os parâmetros da query string da requisição GET):

```pascal
var
  AccessToken, State, EmpresaId: string;
begin
  AccessToken := Params.Values['accessToken'];  // parâmetros da query string do redirect
  State := Params.Values['state'];
  EmpresaId := ObterEmpresaIdPorState(State);   // recupere do que salvou no passo 1

  Sieg.CompleteAuthorization(EmpresaId, AccessToken, State);
  // Integração concluída para EmpresaId; o token definitivo já está armazenado
end;
```

### 3. Obter token para chamadas às APIs SIEG

Antes de cada chamada às APIs fiscais da SIEG, obtenha o token **definitivo** e envie no header `Authorization: Bearer <token>`. O SDK renova o token automaticamente quando estiver perto de expirar (por padrão no 25º dia; veja `AutoRefreshThresholdSeconds` nas opções):

```pascal
var
  AccessToken: string;
begin
  AccessToken := Sieg.GetValidAccessToken(EmpresaId);
  // Use AccessToken nas requisições à API SIEG (header Authorization: Bearer ...)
end;
```

### 4. Revogar integração

Para desvincular a integração de uma conta (revoga na SIEG e remove do armazenamento local):

```pascal
Sieg.Revoke(EmpresaId);
```

---

## Tratamento de erros

As chamadas do SDK podem levantar `ESiegAuthException` (erro de negócio/resposta da API) ou `ESiegHttpException` (falha de rede/HTTP). Envolva em `try/except` quando fizer sentido exibir mensagem ao usuário ou registrar log:

```pascal
try
  Sieg.CompleteAuthorization(EmpresaId, AccessToken, State);
except
  on E: ESiegAuthException do
    // mensagem da API (ex.: token inválido, state incorreto)
  on E: ESiegHttpException do
    // falha de conexão ou timeout
end;
```

---

## Armazenamento em produção

`TInMemorySiegTokenStore` não persiste os tokens. Implemente `ISiegTokenStore` usando banco de dados (FireDAC, ADO, etc.) ou arquivo, com `GetToken`, `SaveToken` e `DeleteToken` por chave de conta (ex.: CNPJ ou ID da empresa).

---

## Licença

MIT.
