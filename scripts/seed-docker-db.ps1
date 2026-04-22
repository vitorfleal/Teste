# Aplica Teste/App_Data/InitDatabase.sql no SQL Server do docker-compose (localhost:1433).
# Pré-requisito: Docker já rodando (docker compose up -d) e sqlcmd no PATH.
# Mantenha a senha alinhada com MSSQL_SA_PASSWORD em docker-compose.yml.

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$pass = 'DevPass@word123'

$sql = Join-Path $repoRoot 'Teste\App_Data\InitDatabase.sql'
if (-not (Test-Path $sql)) { throw "Arquivo nao encontrado: $sql" }

Write-Host 'Aguardando SQL Server aceitar conexoes (15s)...' -ForegroundColor Cyan
Start-Sleep -Seconds 15

sqlcmd -S 'localhost,1433' -U sa -P $pass -C -f 65001 -i $sql
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host 'Banco TesteProdutosDb pronto.' -ForegroundColor Green
