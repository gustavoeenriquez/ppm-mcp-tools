program mcp_conta_query;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  uMakerAi.MCPServer.Core,
  UMakerAi.MCPServer.Stdio,
  UMakerAi.MCPServer.Http,
  UMakerAi.MCPServer.SSE,
  MCPTool.ContaClient in '..\_shared\MCPTool.ContaClient.pas',
  MCPTool.Conta.Catalog in '..\mcp-conta\MCPTool.Conta.Catalog.pas',
  MCPTool.Conta.Params in '..\mcp-conta\MCPTool.Conta.Params.pas',
  MCPTool.Conta in '..\mcp-conta\MCPTool.Conta.pas';

var
  MCPServer: TAiMCPServer;
  Protocol: string;
  Tools: string;
  Port: Integer;
  i: Integer;

begin
  Protocol := 'stdio';
  Port     := 8781;

  i := 1;
  while i <= ParamCount do
  begin
    if SameText(ParamStr(i), '--protocol') and (i < ParamCount) then
    begin
      Inc(i);
      Protocol := LowerCase(ParamStr(i));
    end
    else if SameText(ParamStr(i), '--tools') and (i < ParamCount) then
    begin
      // full = 25 herramientas (una por modulo); compact = conta_modulos +
      // conta. Sin la opcion se mira CONTA_TOOLS; sin las dos, full.
      Inc(i);
      Tools := ParamStr(i);
    end
    else if SameText(ParamStr(i), '--port') and (i < ParamCount) then
    begin
      Inc(i);
      Port := StrToIntDef(ParamStr(i), Port);
    end;
    Inc(i);
  end;

  try
    if SameText(Protocol, 'sse') then
      MCPServer := TAiMCPSSEHttpServer.Create(nil)
    else if SameText(Protocol, 'http') then
      MCPServer := TAiMCPHttpServer.Create(nil)
    else
      MCPServer := TAiMCPStdioServer.Create(nil);

    MCPServer.ServerName         := 'mcp-conta-query';
    MCPServer.ServerVersion := '1.1.4';
    MCPServer.Port               := Port;
    MCPServer.CorsEnabled        := True;
    MCPServer.CorsAllowedOrigins := '*';

    MCPTool.Conta.RegisterTools(MCPServer, { AReadOnly } True,
      MCPTool.Conta.ModoCompacto(Tools), MCPTool.Conta.ModoVoz(Tools));

    // En red, la credencial la pone el llamante en el header y este proceso
    // solo la reenvia. En stdio se usan las CONTA_* del entorno.
    if not SameText(Protocol, 'stdio') then
      MCPTool.Conta.UsarCredencialDelHeader(MCPServer);

    MCPServer.Start;

    if MCPServer is TAiMCPSSEHttpServer then
      WriteLn(ErrOutput, Format('[mcp-conta-query] SSE  -> http://localhost:%d/sse', [Port]))
    else if MCPServer is TAiMCPHttpServer then
      WriteLn(ErrOutput, Format('[mcp-conta-query] HTTP -> http://localhost:%d/mcp', [Port]))
    else
      WriteLn(ErrOutput, '[mcp-conta-query] Stdio -- waiting for JSON-RPC on stdin.');

    while True do
      Sleep(1000);

  except
    on E: Exception do
    begin
      WriteLn(ErrOutput, '[mcp-conta-query] Fatal: ' + E.Message);
      Halt(1);
    end;
  end;

end.
