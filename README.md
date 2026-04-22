# Teste — Web Forms (lista de produtos)

Aplicação **ASP.NET Web Forms (.NET Framework 4.8)** que exibe produtos em um `GridView` com dados em **SQL Server**. O repositório inclui script SQL e, opcionalmente, **Docker Compose** só para o banco.

> **Importante:** o site em si roda no **Windows** (Visual Studio / IIS Express). O Docker sobe apenas o **SQL Server**; não há imagem da aplicação .NET Framework neste compose.

---

## Pré-requisitos

| Ambiente | O que você precisa |
|----------|-------------------|
| **Rodar o site** | Windows, [Visual Studio](https://visualstudio.microsoft.com/) com carga de trabalho **ASP.NET e desenvolvimento web**, .NET Framework 4.8 |
| **Banco LocalDB (padrão do projeto)** | Instalado com o Visual Studio / SQL Server Express |
| **Banco via Docker** | [Docker Desktop](https://www.docker.com/products/docker-desktop/) (ou Docker Engine + Compose v2) |
| **Aplicar o script SQL** | `sqlcmd` (vem com SQL Server / SSMS) **ou** executar o `.sql` no [SSMS](https://aka.ms/ssmsfullsetup) |

---

## Opção A — SQL Server Local (recomendado com Visual Studio)

1. Abra a solução `Teste.sln` no Visual Studio.
2. Crie o banco e os dados executando o script (UTF-8):

   ```powershell
   sqlcmd -S "(localdb)\MSSQLLocalDB" -f 65001 -i "Teste\App_Data\InitDatabase.sql"
   ```

3. Confira em `Teste\Web.config` se a connection string `DefaultConnection` aponta para o LocalDB (já vem assim por padrão).
4. Defina `Teste` como projeto de inicialização e pressione **F5** (IIS Express).

A raiz do site (`/`) está configurada para abrir `Produtos.aspx`.

---

## Opção B — SQL Server em Docker

Útil se você não quiser usar LocalDB ou quiser um SQL isolado.

### 1. Subir o container

Na pasta do repositório (onde está `docker-compose.yml`):

```powershell
docker compose up -d
```

A senha do usuário `sa` está definida em `docker-compose.yml` (`MSSQL_SA_PASSWORD`, valor padrão de desenvolvimento). Se você alterar essa senha, use o mesmo valor na connection string do `Web.config` e nos comandos abaixo.

Aguarde ~15–30 s na primeira subida até o SQL aceitar conexões.

### 2. Criar tabelas e dados

**Com `sqlcmd` no Windows:**

```powershell
sqlcmd -S "localhost,1433" -U sa -P "DevPass@word123" -C -f 65001 -i "Teste\App_Data\InitDatabase.sql"
```

Ou use o helper:

```powershell
.\scripts\seed-docker-db.ps1
```

(`-C` = confiar no certificado do servidor; adequado só para **desenvolvimento**.)

### 3. Connection string no `Web.config` (Docker)

Em `Teste\Web.config`, substitua o elemento `add` de `DefaultConnection` dentro de `connectionStrings` por um que aponte para o SQL do container:

| Parte | Valor típico (este repositório) |
|--------|----------------------------------|
| **Data Source** | `localhost,1433` — host e porta publicados no `docker-compose.yml`. Se mudar o mapeamento de porta (ex. `14333:1433`), use `localhost,14333`. |
| **Initial Catalog** | `TesteProdutosDb` — mesmo nome criado por `InitDatabase.sql`. |
| **User ID** / **Password** | `sa` e a mesma senha que `MSSQL_SA_PASSWORD` em `docker-compose.yml` (padrão: `DevPass@word123`). |
| **TrustServerCertificate** | `True` — aceitável só em **desenvolvimento** com o container. |
| **Connect Timeout** | `30` (ou maior se a máquina for lenta na primeira subida). |

Exemplo completo:

```xml
<add name="DefaultConnection"
     connectionString="Data Source=localhost,1433;Initial Catalog=TesteProdutosDb;User ID=sa;Password=DevPass@word123;Connect Timeout=30;TrustServerCertificate=True"
     providerName="System.Data.SqlClient" />
```

O `providerName` permanece `System.Data.SqlClient`.

### 4. Rodar o site

Abra `Teste.sln` no Visual Studio e execute com **F5**.

### Parar o banco

```powershell
docker compose down
```

Para apagar os dados do volume:

```powershell
docker compose down -v
```

---

## Problemas comuns

| Sintoma | O que fazer |
|---------|-------------|
| **Login failed for user 'sa'** | Confira se a senha no `Web.config` é a mesma que `MSSQL_SA_PASSWORD` no `docker-compose.yml` e se o container está de pé (`docker compose ps`). |
| **Cannot open database** | Rode de novo `InitDatabase.sql` ou `seed-docker-db.ps1`. |
| **Acentuação errada (PreÃ§o)** | Mantenha `<globalization ... utf-8 ... />` no `Web.config` e use `sqlcmd -f 65001` ao rodar o script. |
| **Porta 1433 em uso** | Outro SQL Server na máquina pode estar na 1433. Altere o mapeamento em `docker-compose.yml` (ex.: `"14333:1433"`) e use `localhost,14333` na connection string. |

---

## Estrutura útil

| Caminho | Descrição |
|---------|-----------|
| `Teste/Produtos.aspx` | Página principal |
| `Teste/Data/ProdutoRepository.cs` | Acesso a dados |
| `Teste/App_Data/InitDatabase.sql` | Criação do banco `TesteProdutosDb` e dados de exemplo |
| `docker-compose.yml` | SQL Server 2022 para desenvolvimento |
| `ENTREGA_TestDevSenior_WebForms.md` | Documentação da entrega do teste (diagnóstico, solução, conceitos) |

---

## Documentação da entrega

O arquivo `ENTREGA_TestDevSenior_WebForms.md` descreve o diagnóstico, a solução refatorada, decisões técnicas e conceitos de ciclo de vida Web Forms.
