using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using Teste.Models;

namespace Teste.Data
{
    public class ProdutoRepository
    {
        private readonly string _connStr =
            ConfigurationManager.ConnectionStrings["DefaultConnection"].ConnectionString;

        public int ContarProdutos()
        {
            const string query = "SELECT COUNT(*) FROM Produtos";

            using (var conn = new SqlConnection(_connStr))
            using (var cmd = new SqlCommand(query, conn))
            {
                conn.Open();
                return (int)cmd.ExecuteScalar();
            }
        }

        public IList<Produto> ObterProdutosPaginados(int indiceInicio, int tamanhoPagina)
        {
            if (indiceInicio < 0) indiceInicio = 0;
            if (tamanhoPagina < 1) tamanhoPagina = 10;

            var produtos = new List<Produto>();

            const string query = @"
SELECT Id, Nome, Preco
FROM Produtos
ORDER BY Id
OFFSET @Skip ROWS FETCH NEXT @Take ROWS ONLY";

            using (var conn = new SqlConnection(_connStr))
            using (var cmd = new SqlCommand(query, conn))
            {
                cmd.Parameters.Add("@Skip", SqlDbType.Int).Value = indiceInicio;
                cmd.Parameters.Add("@Take", SqlDbType.Int).Value = tamanhoPagina;

                conn.Open();
                using (var reader = cmd.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        produtos.Add(new Produto
                        {
                            Id = reader.GetInt32(reader.GetOrdinal("Id")),
                            Nome = reader.GetString(reader.GetOrdinal("Nome")),
                            Preco = reader.GetDecimal(reader.GetOrdinal("Preco"))
                        });
                    }
                }
            }

            return produtos;
        }
    }
}
