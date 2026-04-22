-- Execute no SQL Server / LocalDB (sqlcmd ou SSMS) antes de abrir a página Produtos.
-- UTF-8: sqlcmd -S "(localdb)\MSSQLLocalDB" -f 65001 -i InitDatabase.sql

IF DB_ID(N'TesteProdutosDb') IS NULL
BEGIN
    CREATE DATABASE TesteProdutosDb;
END
GO

USE TesteProdutosDb;
GO

IF OBJECT_ID(N'dbo.Produtos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Produtos (
        Id    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        Nome  NVARCHAR(200)    NOT NULL,
        Preco DECIMAL(18, 2)   NOT NULL
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Produtos)
BEGIN
    INSERT INTO dbo.Produtos (Nome, Preco) VALUES
        (N'Notebook', 3499.90),
        (N'Mouse', 89.90),
        (N'Teclado', 199.00),
        (N'Monitor 24"', 899.00),
        (N'Webcam', 249.50),
        (N'Headset', 179.00),
        (N'HD Externo 1TB', 429.00),
        (N'Memória USB 64GB', 59.90),
        (N'Cadeira ergonômica', 1299.00),
        (N'Base notebook', 129.00),
        (N'Hub USB-C', 149.00),
        (N'Fonte 65W', 199.00);
END
GO

-- Garante acentuação correta se dados foram inseridos com code page errada (ex.: sqlcmd sem -f 65001)
UPDATE dbo.Produtos SET Nome = N'Memória USB 64GB' WHERE Id = 8;
UPDATE dbo.Produtos SET Nome = N'Cadeira ergonômica' WHERE Id = 9;
GO
