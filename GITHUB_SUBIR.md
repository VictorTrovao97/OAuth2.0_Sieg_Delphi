# Como subir o projeto no GitHub

## 1. Criar o repositório no GitHub

1. Acesse **https://github.com/new**
2. **Repository name:** `sieg-auth-delphi` (ou outro nome)
3. **Description (opcional):** "SDK Delphi OAuth 2.0 SIEG para emissores de NF"
4. Deixe **Public**
5. **Não** marque "Add a README", "Add .gitignore" nem "Choose a license" (o projeto já tem)
6. Clique em **Create repository**

## 2. Conectar e enviar o código

No PowerShell, na pasta do projeto, execute (troque `SEU_USUARIO` pelo seu usuário do GitHub):

```powershell
cd "c:\Users\Victor\OneDrive\Ambiente de Trabalho\sieg-auth-delphi"

git remote add origin https://github.com/SEU_USUARIO/sieg-auth-delphi.git

# Se quiser usar o branch "main" (padrão do GitHub):
git branch -M main
git push -u origin main

# OU manter "master":
# git push -u origin master
```

Se o repositório for criado com outro nome, use a URL que o GitHub mostrar na página do repositório vazio.

## 3. Autenticação

Na primeira vez que rodar `git push`, o Git pode pedir login. No Windows:

- Se pedir usuário/senha: use um **Personal Access Token** (GitHub não aceita mais senha comum).
- Para criar um token: GitHub → Settings → Developer settings → Personal access tokens → Generate new token (marque pelo menos `repo`).

Depois do primeiro push, o projeto estará no GitHub.
