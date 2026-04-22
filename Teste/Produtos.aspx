<%@ Page Title="Produtos" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeBehind="Produtos.aspx.cs" Inherits="Teste.Produtos" ResponseEncoding="utf-8" UICulture="pt-BR" Culture="pt-BR" %>

<asp:Content ID="BodyContent" ContentPlaceHolderID="MainContent" runat="server">
    <h2>Produtos</h2>
    <asp:Literal ID="litErro" runat="server" Visible="false" />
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
    </asp:GridView>
</asp:Content>
