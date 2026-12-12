#!/usr/bin/env python3
"""扫描派生项目的「写法类」规则：配置 hint 与注释。

配合 tools/check-derived.sh 的写法轴使用；只输出命中项，不判定、不改文件。
第三方代码（项目根 `.scan-ignore` 里声明的目录，如上游快照）一律跳过。
分工：**hint 全量扫**（对外展示的当前状态，与改过没改过无关）；
**注释只扫最近提交新增的行**（`SCAN_RANGES` / `SCAN_RANGES_FILE`，格式 `文件:起-止,起-止;…`），
否则老代码里成片的 docstring 会把信号淹掉。`SCAN_ALL=1` 可让注释也全仓扫。
输出每行三段，用 | 分隔：
    HINT|<配置项 key>|<hint 字符数>|<命中原因>
    COMM|<文件>:<行号>|<命中原因>

判据来自模板正文，不在这里另立标准：
    templates/astrbot-plugin/agent-docs/config.md  「hint 只写用户必须知道的事」
    templates/*/agent-docs/code.md                  「注释规范」：不折行、有长度上限
阈值用环境变量覆盖（默认值即模板里的数字）：
    HINT_WARN=200         hint 超过多少字符提示「偏长」（只提示，不是判据）
    COMMENT_BLOCK_MAX=4   连续行内注释块上限
    DOCSTRING_MAX=12      docstring 整块上限（含参数清单）
    DOCSTRING_PROSE_MAX=3 docstring 正文上限（不含 Args/Returns，模板口径）
    COMMENT_LINE_MAX=200  单行注释软上限

注意：这些都是提示级 —— 「该不该写这么长」的判断只能人做，机器只能指出可疑位置。
"""

import json
import os
import re
import sys

HINT_WARN = int(os.environ.get("HINT_WARN", "200"))
COMMENT_BLOCK_MAX = int(os.environ.get("COMMENT_BLOCK_MAX", "4"))
DOCSTRING_MAX = int(os.environ.get("DOCSTRING_MAX", "12"))   # 整块上限（含参数清单，宽松些）
DOCSTRING_PROSE_MAX = int(os.environ.get("DOCSTRING_PROSE_MAX", "3"))  # 正文上限，模板口径
COMMENT_LINE_MAX = int(os.environ.get("COMMENT_LINE_MAX", "200"))

SKIP_DIRS = {
    ".git", "__pycache__", "venv", ".venv", "node_modules", "site-packages",
    "build", "dist", ".tox", ".mypy_cache", ".pytest_cache", "target",
}

# 「这条 hint 是否都必要」只能人判断，机器只报两个机械可判的信号：
#   偏长（阈值宽松，只提示不自判）、写成了多段（含换行）。
# 试过用「实现/上游/并发」这类关键词自动识别「写了原理」，误报太多——
# 「测速并发跑」「直连上游」在用户文案里本来就说人话，故弃用。

# 注释里「句中断行」的接续词：下一行以它们开头，多半是把一句话切成了两行
CONT_WORDS = (
    "的", "和", "与", "及", "以及", "但", "而", "却", "即", "则", "并", "或",
    "所以", "因此", "因为", "如果", "若", "否则", "从而", "于是", "且", "即不",
)
# 上一行以这些结尾，说明句子本来就是完整的，不算断行
SENT_END = tuple("。；！？：.、,，)）】」")

CODE_SUFFIX = {".py", ".ts", ".tsx", ".js", ".jsx"}


def load_ignore(root):
    """读 <项目>/.scan-ignore：一行一个路径前缀，第三方代码/快照目录写在这里。

    存在意义：vendored 的上游代码不适用本仓库规范（见项目 AGENTS.md 里
    「第三方代码」那节），扫描器不该替它挑错，更不该建议就地改。
    """
    path = os.path.join(root, ".scan-ignore")
    if not os.path.isfile(path):
        return ()
    out = []
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if line and not line.startswith("#"):
                out.append(line.rstrip("/"))
    return tuple(out)


IGNORE = ()


def ignored(rel):
    return any(rel == pat or rel.startswith(pat + "/") for pat in IGNORE)


def load_ranges():
    """SCAN_RANGES / SCAN_RANGES_FILE → {相对路径: [(起, 止), ...]}；空 = 不限行。"""
    raw = os.environ.get("SCAN_RANGES", "")
    path = os.environ.get("SCAN_RANGES_FILE", "")
    if path and os.path.isfile(path):
        with open(path, encoding="utf-8") as fh:
            raw = fh.read()
    raw = raw.strip()
    out = {}
    for chunk in raw.split(";"):
        chunk = chunk.strip()
        if not chunk or ":" not in chunk:
            continue
        rel, spans = chunk.rsplit(":", 1)
        if not spans or spans == "all":
            out[rel] = None
            continue
        items = []
        for span in spans.split(","):
            if "-" not in span:
                continue
            a, b = span.split("-", 1)
            try:
                items.append((int(a), int(b)))
            except ValueError:
                continue
        out[rel] = items
    return out


RANGES = load_ranges()
# 是否按「新增行」限定范围。hint 始终全量扫：它是对外展示的当前状态，
# 半年前写的长 hint 今天还在用户眼前，与「最近有没有改过」无关。
SCOPED = bool(os.environ.get("SCAN_RANGES_FILE") or os.environ.get("SCAN_RANGES"))
SCAN_ALL = os.environ.get("SCAN_ALL", "") == "1"   # 注释也全仓扫（存量一起算）


def in_scope(rel, line):
    """这一行属不属于本次要看的注释范围。"""
    if SCAN_ALL or not SCOPED:
        return True
    spans = RANGES.get(rel)
    if not spans:
        return False
    return any(a <= line <= b for a, b in spans)


def walk_files(root, only=None):
    """only 非空时只扫这些相对路径；`.scan-ignore` 声明的目录永远跳过。"""
    if only:
        for rel in only:
            if ignored(rel):
                continue
            path = os.path.join(root, rel)
            if os.path.isfile(path) and os.path.splitext(path)[1] in CODE_SUFFIX:
                yield path
        return
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for name in filenames:
            if os.path.splitext(name)[1] not in CODE_SUFFIX:
                continue
            path = os.path.join(dirpath, name)
            if ignored(os.path.relpath(path, root)):
                continue
            yield path


def walk_hints(node, prefix=""):
    """扁平 schema（object 嵌套在 items 里）逐项产出 (key, hint)。"""
    if not isinstance(node, dict):
        return
    hint = node.get("hint")
    if isinstance(hint, str) and hint.strip():
        yield prefix or "(root)", hint
    items = node.get("items")
    if isinstance(items, dict):
        for k, v in items.items():
            yield from walk_hints(v, f"{prefix}.{k}" if prefix else k)
    for k, v in node.items():
        # 除字段定义与「值」类键外一律下钻：template_list 的方案表放在自造的
        # templates / default 之下（不是标准 items），漏掉会把深层的 hint 全漏掉。
        if k in ("items", "slider", "options", "labels", "subtitles", "default"):
            continue
        if isinstance(v, dict):
            yield from walk_hints(v, f"{prefix}.{k}" if prefix else k)
        elif isinstance(v, list):
            for idx, item in enumerate(v):
                if isinstance(item, dict):
                    yield from walk_hints(item, f"{prefix}.{k}[{idx}]" if prefix else f"{k}[{idx}]")


def scan_hints(root, only=None):
    path = os.path.join(root, "_conf_schema.json")
    if not os.path.isfile(path):
        return
    try:
        with open(path, encoding="utf-8") as fh:
            data = json.load(fh)
    except Exception:
        return
    for key, hint in walk_hints(data):
        why = []
        if len(hint) > HINT_WARN:
            why.append(f"偏长 {len(hint)} 字，自查是否都必要")
        if "\n" in hint:
            why.append("写成了多段")
        if why:
            yield f"HINT|{key}|{len(hint)}|{'、'.join(why)}"


def strip_prefix(s, marker, n):
    """去掉注释标记与缩进，返回正文。"""
    body = s.split(marker, 1)[1].strip()
    return body


def scan_comments(root, only=None):
    for path in walk_files(root, only):
        rel = os.path.relpath(path, root)
        try:
            with open(path, encoding="utf-8", errors="replace") as fh:
                lines = fh.read().splitlines()
        except Exception:
            continue
        py = path.endswith(".py")
        marker = "#" if py else "//"
        k = 0
        while k < len(lines):
            line = lines[k]
            stripped = line.strip()

            # ---- docstring / 块注释 ----
            if py and stripped.startswith(('"""', "'''")):
                quote = stripped[:3]
                # 单行 docstring（同一行就闭合）不算块，直接跳过这一行
                if stripped.count(quote) >= 2 and len(stripped) > 3:
                    k += 1
                    continue
                close = None
                j = k + 1
                while j < len(lines):
                    if quote in lines[j]:
                        close = j
                        break
                    j += 1
                if close is None:      # 没有闭合（语法错误/被注释掉），跳过这行即可
                    k += 1
                    continue
                size = close - k + 1
                # 模板管的是「方法级 docstring」：模块头说明与类说明不算
                prev = ""
                for back in range(k - 1, -1, -1):
                    if lines[back].strip():
                        prev = lines[back].strip()
                        break
                if prev == "" or prev.startswith(("class ", "@")):
                    k = close + 1
                    continue
                prose = 0
                for body_line in lines[k + 1:close]:
                    t = body_line.strip()
                    if not t or t == quote:
                        continue
                    if re.match(
                        r"^((Args|Arguments|Returns|Yields|Raises|Attributes)\s*:"
                        r"|(参数|查询参数|入参|返回值?|返回结果|返回|异常|抛出)\s*[:：])", t
                    ):
                        break
                    prose += 1
                if in_scope(rel, k + 1):
                    if prose > DOCSTRING_PROSE_MAX:
                        yield (f"COMM|{rel}:{k + 1}|"
                               f"docstring 正文 {prose} 行（不含 Args/Returns，上限 {DOCSTRING_PROSE_MAX}）")
                    elif size > DOCSTRING_MAX:
                        yield f"COMM|{rel}:{k + 1}|docstring 整块 {size} 行（上限 {DOCSTRING_MAX}）"
                k = close + 1
                continue

            # ---- 连续行内注释块 ----
            if stripped.startswith(marker) and not stripped.startswith(marker * 2):
                start = k
                block = []
                while k < len(lines) and lines[k].strip().startswith(marker):
                    block.append(strip_prefix(lines[k], marker, 1))
                    k += 1
                size = len(block)
                if size > COMMENT_BLOCK_MAX and in_scope(rel, start + 1):
                    yield (f"COMM|{rel}:{start + 1}|"
                           f"连续注释 {size} 行（上限 {COMMENT_BLOCK_MAX}）")
                for idx, text in enumerate(block):
                    if len(text) > COMMENT_LINE_MAX and in_scope(rel, start + idx + 1):
                        yield (f"COMM|{rel}:{start + idx + 1}|"
                               f"单行注释 {len(text)} 字（软上限 {COMMENT_LINE_MAX}）")
                for idx in range(1, len(block)):
                    prev, cur = block[idx - 1].rstrip(), block[idx].lstrip()
                    if not prev or not cur:
                        continue
                    if prev.endswith(SENT_END):
                        continue
                    if cur.startswith(CONT_WORDS) and in_scope(rel, start + idx + 1):
                        yield (f"COMM|{rel}:{start + idx + 1}|"
                               f"疑似句中断行（接续词「{cur[:6]}」接着上一行那句）")
                continue
            k += 1


def main():
    if len(sys.argv) < 2:
        print("用法: scan-style.py <项目目录>", file=sys.stderr)
        return 2
    root = sys.argv[1]
    if not os.path.isdir(root):
        print(f"不是目录：{root}", file=sys.stderr)
        return 2
    global IGNORE
    IGNORE = load_ignore(root)
    # 第二个参数起是「只看这些文件」（相对路径）；不传则整仓扫
    if SCAN_ALL or not SCOPED:
        only = sys.argv[2:] or None
    else:
        only = sys.argv[2:] or list(RANGES)   # 只有这些文件里的新增行在射程内
    out = list(scan_hints(root, only)) + list(scan_comments(root, only))
    if out:
        sys.stdout.write("\n".join(out) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
