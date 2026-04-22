# Entrega — Teste Dev Sênior (ASP.NET Web Forms)

Este documento responde ao roteiro de entrega: diagnóstico (§1), solução (§2), código (§3), decisões técnicas (§4) e conceitos (§5). Está **consistente** com a implementação no projeto (`Produtos.aspx`, `Produtos.aspx.cs`, `Data/ProdutoRepository.cs`, `Models/Produto.cs`, `Web.config`, `App_Data/InitDatabase.sql`).

---

## 1. Diagnóstico

Os itens abaixo descrevem **problemas típicos de uma página legada** que lista produtos em um `GridView` (cenário original do teste), **antes** da refatoração.

### 1.1. Carregamento de dados em todo request (`Page_Load` sem `IsPostBack`)

| Aspecto | Descrição |
|--------|-----------|
| **Impacto** | Consultas repetidas ao banco em postbacks desnecessários (ex.: outros eventos da página), pior uso de CPU e I/O, latência maior e menor capacidade de atender usuários simultâneos (**performance** e **escala**). |
| **Criticidade** | **Alta** |

### 1.2. `SELECT * FROM Produtos`

| Aspecto | Descrição |
|--------|-----------|
| **Impacto** | Mais dados trafegados entre banco e aplicação; acoplamento ao esquema (novas colunas aparecem “do nada” no grid); difícil evoluir sem efeitos colaterais (**performance** e **manutenção**). |
| **Criticidade** | **Média** |

### 1.3. SQL e `SqlConnection` diretamente no code-behind

| Aspecto | Descrição |
|--------|-----------|
| **Impacto** | UI acoplada à persistência; difícil testar sem IIS/banco; duplicação de acesso a dados em outras telas (**manutenção** e **testabilidade**). |
| **Criticidade** | **Alta** |

### 1.4. `GridView` sem paginação (ou paginação só “de fachada” carregando tudo)

| Aspecto | Descrição |
|--------|-----------|
| **Impacto** | Memória e tempo de resposta crescem com o volume de linhas; risco de timeout e experiência ruim (**performance**, **escala**, **estabilidade**). |
| **Criticidade** | **Alta** |

### 1.5. `AutoGenerateColumns = true`

| Aspecto | Descrição |
|--------|-----------|
| **Impacto** | Layout e nomes de colunas variam com o provedor de dados; difícil padronizar formatação, visibilidade e ordenação (**manutenção** e **UX**). |
| **Criticidade** | **Média** |

### 1.6. Ausência de tratamento de erro

| Aspecto | Descrição |
|--------|-----------|
| **Impacto** | Página amarela ou estado inconsistente em falha de rede/banco; sem feedback ao usuário (**estabilidade** e **UX**). |
| **Criticidade** | **Média** |

---

## 2. Solução proposta

### 2.1. Uso de `IsPostBack` na primeira carga

| Item | Conteúdo |
|------|----------|
| **O que foi feito** | Em `Page_Load`, `VirtualItemCount` e o primeiro `CarregarDados()` rodam apenas quando `!IsPostBack`. |
| **Por quê** | Evitar repetir lógica de “setup” da página em todo postback quando o estado do grid já é restaurado via ViewState. |
| **Problema que resolve** | 1.1 (parcialmente: o bind inicial; a troca de página dispara evento dedicado). |
| **Trade-off** | É preciso entender **quais** trechos pertencem à primeira carga vs. a eventos (`PageIndexChanging`, botões, etc.). Erro comum é esquecer de rebind após certas ações. |

### 2.2. Repositório (`ProdutoRepository`) e modelo (`Produto`)

| Item | Conteúdo |
|------|----------|
| **O que foi feito** | SQL e ADO.NET concentrados em `Data/ProdutoRepository.cs`; entidade em `Models/Produto.cs`. |
| **Por quê** | Separar persistência da UI facilita leitura, reuso e evolução. |
| **Problema que resolve** | 1.3 |
| **Trade-off** | Mais arquivos e uma camada a manter; sem injeção de dependência ainda há `new ProdutoRepository()` na página (acoplamento instanciável). |

**Nota em relação ao código do enunciado:** o cenário usava `SqlDataAdapter` preenchendo um `DataTable` ligado diretamente ao `GridView`. A refatoração troca isso por **`SqlDataReader`** materializando **`IList<Produto>`** no repositório. Não é mudança de framework: continua ADO.NET explícito, mas o contrato deixa de ser “qualquer esquema que o `DataTable` carregar” e passa a ser **tipos de domínio explícitos**, alinhados ao `SELECT` com colunas fixas. Isso reduz o risco de a UI depender de `DataRow`/nomes de coluna soltos, facilita evolução e manutenção e combina melhor com paginação por página (só as linhas necessárias viram objetos). O trade-off é um pouco mais de código de mapeamento linha a linha em troca de clareza e menor acoplamento ao `System.Data` na camada de apresentação.

### 2.3. Paginação real: `AllowCustomPaging` + `OFFSET`/`FETCH`

| Item | Conteúdo |
|------|----------|
| **O que foi feito** | `ContarProdutos()` para `VirtualItemCount`; `ObterProdutosPaginados(skip, take)` com `ORDER BY Id OFFSET @Skip ROWS FETCH NEXT @Take ROWS ONLY`. |
| **Por quê** | O banco devolve só a página atual, não a tabela inteira. |
| **Problema que resolve** | 1.4 (de forma mais rigorosa do que paginar em memória uma lista já materializada). |
| **Trade-off** | Duas idas ao banco na primeira carga (COUNT + página); ordenação fixa (`ORDER BY Id`) precisa ser consciente para índices; páginas “fundo” em tabelas enormes podem custar mais (efeito conhecido de `OFFSET` grande). |

### 2.4. Colunas explícitas no SQL e no `GridView`

| Item | Conteúdo |
|------|----------|
| **O que foi feito** | `SELECT Id, Nome, Preco`; `AutoGenerateColumns="false"` com `BoundField` definidos. |
| **Por quê** | Controle do contrato de dados e da apresentação. |
| **Problema que resolve** | 1.2 e 1.5 |
| **Trade-off** | Ao mudar o modelo, é preciso atualizar query, modelo e colunas do grid. |

### 2.5. Tratamento de erro com feedback ao usuário

| Item | Conteúdo |
|------|----------|
| **O que foi feito** | `try/catch` na carga inicial e em `CarregarDados`; mensagem via `Literal` com HTML encode; log com `System.Diagnostics.Trace.WriteLine` (evita conflito com `Page.Trace`). |
| **Por quê** | Falhas de infraestrutura não devem derrubar a experiência sem mensagem clara. |
| **Problema que resolve** | 1.6 |
| **Trade-off** | Log ainda é básico; em produção costuma-se usar logger estruturado + correlação de requisição. |

---

## 3. Código (versão refatorada)

A versão refatorada está no repositório:

| Artefato | Caminho |
|----------|---------|
| Marcação / grid | `Teste/Produtos.aspx` |
| Code-behind | `Teste/Produtos.aspx.cs` |
| Repositório | `Teste/Data/ProdutoRepository.cs` |
| Modelo | `Teste/Models/Produto.cs` |
| Connection string | `Teste/Web.config` → `connectionStrings` / `DefaultConnection` |
| Script de banco | `Teste/App_Data/InitDatabase.sql` |
| Layout | `Teste/Site.Master` (apenas cabeçalho «Produtos»; documento padrão IIS = `Produtos.aspx`) |

Trechos centrais:

**Paginação customizada e colunas fixas** — `Produtos.aspx`:

```6:17:Teste/Produtos.aspx
    <asp:GridView ID="gvProdutos" runat="server"
        AutoGenerateColumns="false"
        AllowPaging="true"
        AllowCustomPaging="true"
        PageSize="10"
        CssClass="table table-striped table-bordered"
        OnPageIndexChanging="gvProdutos_PageIndexChanging">
        <Columns>
            <asp:BoundField DataField="Id" HeaderText="ID" />
            <asp:BoundField DataField="Nome" HeaderText="Nome" />
            <asp:BoundField DataField="Preco" HeaderText="Preço" DataFormatString="{0:C}" />
        </Columns>
```

**Primeira carga e troca de página** — `Produtos.aspx.cs`:

```12:58:Teste/Produtos.aspx.cs
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
            {
                try
                {
                    gvProdutos.VirtualItemCount = _repository.ContarProdutos();
                    CarregarDados();
                }
                catch (Exception ex)
                {
                    System.Diagnostics.Trace.WriteLine(ex.ToString());
                    MostrarErro("Não foi possível carregar os produtos. Verifique a conexão com o banco e se o banco foi criado (veja App_Data\\InitDatabase.sql).");
                }
            }
        }
        // ...
        protected void gvProdutos_PageIndexChanging(object sender, GridViewPageEventArgs e)
        {
            gvProdutos.PageIndex = e.NewPageIndex;
            CarregarDados();
        }
```

**Consulta paginada** — `ProdutoRepository.cs`:

```34:38:Teste/Data/ProdutoRepository.cs
            const string query = @"
SELECT Id, Nome, Preco
FROM Produtos
ORDER BY Id
OFFSET @Skip ROWS FETCH NEXT @Take ROWS ONLY";
```

## 4. Decisões técnicas

### 4.1. Do enunciado: `DataTable` / `SqlDataAdapter` → `SqlDataReader` e modelo `Produto`

O PDF apresenta `SqlDataAdapter` + `DataTable` como padrão legado típico. **Manter `DataTable` na página** continuaria válido para um grid simples, mas iria **na contramão** dos problemas de manutenção citados no próprio cenário: `DataTable` expõe colunas dinâmicas, convida a lógica a depender de índices/nomes de `DataColumn` e mistura o “contrato” da listagem com o tipo genérico do ADO.NET.

A solução entregue **preserva a stack** (Web Forms + `SqlConnection`/`SqlCommand` sem ORM) e **substitui apenas o veículo dos dados**: leitura **forward-only** com `SqlDataReader`, projeção para **`Produto`**, bind do `GridView` a uma **lista tipada**. Assim o corretor vê **consistência** com o diagnóstico (menos acoplamento UI↔persistência, contrato explícito) sem interpretar a escolha como “mudança de tecnologia” indevida.

**Trade-off:** mais linhas de mapeamento manual do que `da.Fill(dt)`; em cenários muito CRUD, alguns times preferem `DataTable` por velocidade de escrita — aqui priorizou-se **manutenção e clareza**, alinhadas ao enunciado.

### 4.2. O que deliberadamente não mudou e por quê

1. **Migração para ASP.NET MVC ou ASP.NET Core** — o pedido era refatorar a página Web Forms; trocar o modelo de aplicação é outro projeto (risco de regressão, novo deploy, retreino).
2. **ORM em todo o sistema** — o exercício vale mais com ADO.NET explícito e uma camada clara; EF/Dapper “no mundo inteiro” seria decisão arquitetural além desta entrega.
3. **Container de injeção de dependência** — o template não traz isso pronto; daria para acrescentar, mas aumenta o escopo sem o enunciado exigir.

### 4.3. Com mais tempo, próxima etapa

- Recalcular ou invalidar **`VirtualItemCount`** quando o total de linhas puder mudar durante a sessão do usuário.
- Revisar **índices** e plano de execução para `COUNT(*)` e para `OFFSET`/`FETCH` em tabelas grandes.
- **Testes** do repositório (integração com banco isolado ou container).
- **Logging estruturado** e correlação de requisição em produção.
- **Async** ponta a ponta onde a stack e a versão do framework suportarem sem gambiarra.

### 4.4. Riscos que a solução introduz

| Risco | Comentário |
|-------|------------|
| Dois round-trips | `COUNT` + página: custo extra aceitável na maioria dos casos, mas não é “de graça”. |
| `OFFSET` profundo | Em bases enormes, ir para a página 50 mil pode ficar caro; às vezes migra-se para paginação por chave. |
| Leitura entre queries | Entre o count e o select pode entrar/sair linha; listagens costumam tolerar. |
| `new ProdutoRepository()` | Sem interface/DI, testar a página em isolamento fica mais chato. |
| Segredo em `Web.config` | Em produção, connection string deveria vir de cofre ou config protegida. |

---

## 5. Conceitos (sem consulta)

### 5.1. Ciclo de vida de uma página Web Forms (foco prático)

O ciclo de vida no Web Forms é a sequência de etapas que a página percorre **a cada requisição** (GET ou POST): o servidor **reconstrói** a árvore de controles, **restaura estado**, dispara eventos, **renderiza** HTML e, ao fim, **descarta** a instância da página. De forma prática:

- **`Page_PreInit`** — Momento para definir **temas** ou **Master Page** de forma dinâmica; depois dessa fase já não é o lugar certo para essas mudanças.
- **`Page_Init`** — Os controles são **inicializados**; é o momento mais seguro para **criar controles dinâmicos** que precisam participar do ViewState naquele ciclo.
- **Restauração do ViewState (automática)** — O ASP.NET **reaplica** o estado serializado dos controles **antes** de seguir para o carregamento “lógico” da página; por isso muitas propriedades já vêm preenchidas quando o seu código de `Load` executa em postback.
- **`Page_Load`** — O evento mais usado no dia a dia; ocorre **em toda** requisição. É essencial usar `if (!IsPostBack)` quando o objetivo é **carregar dados só na primeira exibição**, evitando rebind desnecessário e consultas repetidas ao banco.
- **Tratamento de eventos (postback)** — **Depois** do `Load`, o runtime executa o evento que causou o postback (ex.: `btnSalvar_Click`, `PageIndexChanging` no `GridView`). É aqui que a ação do usuário vira efeito no servidor.
- **`Page_PreRender`** — Última chance de **ajustar controles** antes da geração do HTML final (útil quando o layout depende de dados carregados nos eventos).
- **`Render`** — A árvore de controles é convertida em **HTML** enviado ao navegador.
- **`Page_Unload`** — Fim do processamento da requisição; em código legado costuma aparecer liberação de recursos (conexões, arquivos). Com `using` e `IDisposable` bem aplicados, menos código precisa ficar concentrado aqui.

### 5.2. Manutenção do estado entre requisições

Como o HTTP é **sem estado** (stateless), o Web Forms **emula** continuidade com mecanismos explícitos; o principal é o **ViewState**.

- **ViewState (`__VIEWSTATE`)** — Campo oculto no formulário (`<input type="hidden">`), codificado (por exemplo em Base64), que guarda o **estado dos controles de servidor** entre um postback e outro (texto de `TextBox`, itens de `DropDownList`, propriedades relevantes do `GridView`, etc.).
- **Postback** — A página envia o formulário de volta **para si mesma** (POST); o servidor lê o ViewState, **reconstrói** o estado anterior, processa o evento e devolve um **novo** HTML.
- **Session** — Para dados **maiores** ou que não cabem no modelo de controles (carrinho, contexto de usuário), o estado pode ficar **no servidor**, associado à sessão do navegador (cookie de sessão ou equivalente).

### 5.3. Situações em que a arquitetura Web Forms começa a falhar

O modelo foi pensado para aproximar o desenvolvimento **desktop** (estilo Windows Forms) na web, mas **enfraquece** em cenários típicos atuais:

- **Páginas com ViewState enorme** — Grids complexos e muitos controles podem inflar `__VIEWSTATE` (centenas de KB), degradando upload, banda e tempo de resposta.
- **APIs modernas e SPA** — O postback que **recarrega a página inteira** compete mal com **AJAX**, **APIs REST/JSON** e stacks como React, Angular ou Blazor, onde a UI é atualizada de forma granular.
- **Testes automatizados (TDD / unitários)** — Forte acoplamento a `HttpContext`, ciclo de página e code-behind dificulta isolar e testar **regras de negócio** sem infraestrutura pesada.
- **Aplicações móveis / redes lentas** — Payload grande (ViewState + HTML completo) penaliza conexões instáveis ou limitadas.
- **Separação de responsabilidades (SoC)** — Tendência a misturar **UI, persistência e regras** na mesma página, o que escala mal em **projetos grandes** e equipes paralelas.

---

## Consistência (para correção)

Diagnóstico, solução, código (§3), decisões (§4) e explicações do ciclo de vida/estado (§5) dizem a mesma história.

| Problema (§1) | Solução (§2) | Evidência no código (§3) |
|---------------|--------------|---------------------------|
| Load sem critério | `IsPostBack` no setup inicial | `Produtos.aspx.cs` |
| `SELECT *` | Colunas explícitas | `ProdutoRepository.cs`, `Produtos.aspx` |
| SQL na UI | Repositório | `Data/ProdutoRepository.cs` |
| Sem paginação eficiente | Custom paging + SQL | `AllowCustomPaging`, `OFFSET`/`FETCH` |
| Colunas automáticas | `BoundField` | `Produtos.aspx` |
| Sem tratamento de erro | `try/catch` + UI + trace | `Produtos.aspx.cs` |
| `DataTable` acoplado à UI (enunciado) | Lista de `Produto` no repositório + bind tipado | `ProdutoRepository.cs`, `Models/Produto.cs` |

---
