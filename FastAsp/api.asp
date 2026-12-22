<%@Language="JScript" CodePage="65001"%>
<!-- FastAsp API 入口：绑定 api 应用，默认 JSON 响应 -->
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ app: "api", entry: "api" });
</script>
