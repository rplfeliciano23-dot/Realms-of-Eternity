#!/usr/bin/env python3
"""Read-only smoke-test client for Godot MCP Android Bridge 0.1.0."""
import argparse
import json
import os
import socket
import sys

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("method", choices=("ping", "project_info", "list_files", "read_file"))
    parser.add_argument("--path", default="res://")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=18765)
    args = parser.parse_args()
    token = os.environ.get("GODOT_MCP_TOKEN", "")
    if not token:
        print("Defina GODOT_MCP_TOKEN com o token exibido no painel MCP Android.", file=sys.stderr)
        return 2
    request = {"token": token, "method": args.method}
    if args.method in ("list_files", "read_file"):
        request["path"] = args.path
    try:
        with socket.create_connection((args.host, args.port), timeout=4) as sock:
            sock.settimeout(4)
            sock.sendall((json.dumps(request, ensure_ascii=False) + "\\n").encode("utf-8"))
            chunks = []
            while True:
                chunk = sock.recv(65536)
                if not chunk:
                    break
                chunks.append(chunk)
                if b"\\n" in chunk:
                    break
        raw = b"".join(chunks).split(b"\\n", 1)[0]
        if not raw:
            raise RuntimeError("O Godot encerrou a conexão sem resposta.")
        response = json.loads(raw.decode("utf-8"))
        print(json.dumps(response, ensure_ascii=False, indent=2))
        return 0 if response.get("ok") else 1
    except Exception as exc:
        print(f"Falha na conexão: {exc}", file=sys.stderr)
        return 1

if __name__ == "__main__":
    raise SystemExit(main())
