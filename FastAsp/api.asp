<%@Language="JScript" CodePage="65001"%>
<% // FastAsp API 入口：绑定 api 应用，默认 JSON 响应（用服务端注释，避免污染响应体） %>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ app: "api", entry: "api" });
</script>
