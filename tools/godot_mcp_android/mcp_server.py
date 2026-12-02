#!/usr/bin/env python3
"""Read-only MCP adapter for the Godot Android Bridge.

The MCP server binds to loopback only. Do not expose port 3001 through a public
tunnel until an HTTP authentication layer has been configured.
"""
from __future__ import annotations

import json
import os
import socket
from typing import Any

from mcp.server import MCPServer

GODOT_HOST = "127.0.0.1"
GODOT_PORT = 18765
MCP_HOST = "127.0.0.1"
MCP_PORT = 3001
MAX_RESPONSE_BYTES = 400_000
ALLOWED_EXTENSIONS = {"gd", "tscn", "tres", "cfg", "json", "md", "godot"}

mcp = MCPServer("Godot Android Bridge")


def _godot_call(method: str, **params: Any) -> dict[str, Any]:
    token = os.environ.get("GODOT_MCP_TOKEN", "").strip()
    if not token:
        raise RuntimeError("GODOT_MCP_TOKEN não foi configurado no Termux.")

    request = {"token": token, "method": method, **params}
    payload = (json.dumps(request, ensure_ascii=False) + "\n").encode("utf-8")

    with socket.create_connection((GODOT_HOST, GODOT_PORT), timeout=5) as sock:
        sock.settimeout(10)
        sock.sendall(payload)
        chunks: list[bytes] = []
        total = 0
        while total < MAX_RESPONSE_BYTES:
            try:
                chunk = sock.recv(min(16384, MAX_RESPONSE_BYTES - total))
            except socket.timeout:
                break
            if not chunk:
                break
            chunks.append(chunk)
            total += len(chunk)
            if b"\n" in chunk:
                break

    raw = b"".join(chunks).decode("utf-8", errors="replace").strip()
    if not raw:
        raise RuntimeError("Godot não retornou resposta.")
    try:
        response = json.loads(raw.splitlines()[0])
    except json.JSONDecodeError as exc:
        raise RuntimeError(f"Resposta inválida do Godot: {raw[:500]}") from exc

    if not response.get("ok"):
        raise RuntimeError(str(response.get("error", "Erro desconhecido no Godot")))
    return response.get("result", {})


@mcp.tool()
def godot_ping() -> dict[str, Any]:
    """Testa a conexão autenticada com o editor Godot aberto no Android."""
    return _godot_call("ping")


@mcp.tool()
def godot_project_info() -> dict[str, Any]:
    """Retorna o nome, caminho e versão Godot do projeto atualmente aberto."""
    return _godot_call("project_info")


@mcp.tool()
def godot_list_files(path: str = "res://") -> list[str]:
    """Lista arquivos permitidos do projeto. O caminho deve começar com res://."""
    if not path.startswith("res://") or ".." in path or "\\" in path:
        raise ValueError("Caminho inválido. Use somente caminhos dentro de res://.")
    result = _godot_call("list_files", path=path)
    return result.get("files", [])


@mcp.tool()
def godot_read_file(path: str) -> str:
    """Lê um arquivo de texto permitido do projeto, sem modificá-lo."""
    if not path.startswith("res://") or ".." in path or "\\" in path:
        raise ValueError("Caminho inválido. Use somente caminhos dentro de res://.")
    extension = path.rsplit(".", 1)[-1].lower() if "." in path else ""
    if extension not in ALLOWED_EXTENSIONS:
        raise ValueError(f"Extensão não permitida: {extension}")
    result = _godot_call("read_file", path=path)
    return str(result.get("content", ""))


if __name__ == "__main__":
    mcp.run(
        transport="streamable-http",
        host=MCP_HOST,
        port=MCP_PORT,
        stateless_http=True,
        json_response=True,
    )
