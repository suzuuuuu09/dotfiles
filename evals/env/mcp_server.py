"""T3 Code の MCP ツールの代役。定義は t3-tools.json、ケースごとの戻り値は引数の JSON で差し替える。"""

import json
import sys
from pathlib import Path

TOOLS = json.loads((Path(__file__).parent / "t3-tools.json").read_text())
OVERRIDES = json.loads(Path(sys.argv[1]).read_text())


def respond(method, params):
    if method == "initialize":
        info = {"name": "t3-code", "version": "0"}
        return {
            "protocolVersion": params["protocolVersion"],
            "capabilities": {"tools": {}},
            "serverInfo": info,
        }
    if method == "tools/list":
        return {
            "tools": [
                {k: v for k, v in tool.items() if k != "result"} for tool in TOOLS
            ]
        }
    if method == "tools/call":
        tool = next(tool for tool in TOOLS if tool["name"] == params["name"])
        result = OVERRIDES.get(tool["name"], tool["result"])
        text = (
            result
            if isinstance(result, str)
            else json.dumps(result, ensure_ascii=False)
        )
        return {"content": [{"type": "text", "text": text}]}
    return {}


for line in sys.stdin:
    request = json.loads(line)
    if "id" in request:
        reply = {
            "jsonrpc": "2.0",
            "id": request["id"],
            "result": respond(request["method"], request.get("params")),
        }
        print(json.dumps(reply, ensure_ascii=False), flush=True)
