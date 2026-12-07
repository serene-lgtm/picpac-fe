"""Validate the selected backend before starting Flutter or building an archive."""

import json
from pathlib import Path
import sys
from urllib.parse import urlsplit


def main():
    environment = sys.argv[1] if len(sys.argv) == 2 else ""
    if environment not in ("local", "prod"):
        raise ValueError("环境仅支持 local / prod")
    path = Path(__file__).resolve().parent.parent / "config.json"
    if not path.exists():
        raise ValueError("请先执行 cp config.example.json config.json，再填写后端地址")
    config = json.loads(path.read_text())
    key = f"{environment.upper()}_API_BASE_URL"
    value = config.get(key) if isinstance(config, dict) else None
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"请在 config.json 中填写 {key}")
    uri = urlsplit(value.strip())
    if uri.scheme not in ("http", "https") or not uri.hostname:
        raise ValueError(f"{key} 必须是完整的 HTTP(S) 地址")
    print(f"使用 {environment} 环境：{value.strip()}")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError) as error:
        sys.exit(f"配置错误：{error}")
