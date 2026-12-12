"""Run a single generation operation. stdin/stdout carry one JSON document."""
import contextlib
import importlib
import json
import sys
import traceback
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from workers.errors import WorkerError
from pydantic import ValidationError


def main():
    namespace, operation = sys.argv[1].split(".", 1)
    if namespace not in {"character", "entry", "media"}:
        raise ValueError("Unknown worker")
    try:
        with contextlib.redirect_stdout(sys.stderr):
            module = importlib.import_module(f"workers.{namespace}")
            result = module.handle(operation, json.load(sys.stdin))
        response = {"result": result}
    except ValidationError as exc:
        response = {"status": 422, "detail": exc.errors(include_url=False, include_input=False, include_context=False)}
    except WorkerError as exc:
        response = {"status": exc.status_code, "detail": exc.detail}
    except ValueError as exc:
        response = {"status": 400, "detail": str(exc)}
    except Exception:
        traceback.print_exc(file=sys.stderr)
        response = {"status": 500, "detail": "生成服务执行失败"}
    json.dump(response, sys.stdout, ensure_ascii=False, allow_nan=False)


if __name__ == "__main__":
    main()
