using System;
using System.Web.UI;
using System.Web.UI.WebControls;
using Teste.Data;

namespace Teste
{
    public partial class Produtos : Page
    {
        private readonly ProdutoRepository _repository = new ProdutoRepository();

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

        private void CarregarDados()
        {
            litErro.Visible = false;

            try
            {
                int inicio = gvProdutos.PageIndex * gvProdutos.PageSize;
                gvProdutos.DataSource = _repository.ObterProdutosPaginados(inicio, gvProdutos.PageSize);
                gvProdutos.DataBind();
            }
            catch (Exception ex)
            {
                System.Diagnostics.Trace.WriteLine(ex.ToString());
                MostrarErro("Erro ao consultar produtos.");
                gvProdutos.DataSource = null;
                gvProdutos.DataBind();
            }
        }

        private void MostrarErro(string mensagem)
        {
            litErro.Text = "<div class=\"alert alert-danger\" role=\"alert\">" + Server.HtmlEncode(mensagem) + "</div>";
            litErro.Visible = true;
        }

        protected void gvProdutos_PageIndexChanging(object sender, GridViewPageEventArgs e)
        {
            gvProdutos.PageIndex = e.NewPageIndex;
            CarregarDados();
        }
    }
}
