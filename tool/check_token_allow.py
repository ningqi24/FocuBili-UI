#!/usr/bin/env python3
"""核对 token-allow 三方一致性：注释行数 = 审计豁免处数 = checklist 附录条目数，且行号与附录对应。"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tool"))
import check_design_tokens as cdt


def collect_allowed() -> set[tuple[str, int]]:
    """与 check_design_tokens.allowed_lines 同一口径的行内豁免位置集合。"""
    out: set[tuple[str, int]] = set()
    for path in sorted((ROOT / "lib").rglob("*.dart")):
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith(cdt.ALLOWED_PREFIXES):
            continue
        for n in cdt.allowed_lines(path.read_text(encoding="utf-8")):
            out.add((rel, n))
    return out


def check() -> list[str]:
    allowed = collect_allowed()
    _, _, skipped = cdt.scan()
    doc = (ROOT / "docs/theme-phase3b-migration-checklist.md").read_text(encoding="utf-8")
    marker = "### `token-allow` 附录"
    appendix = doc.split(marker, 1)[1] if marker in doc else ""
    rows = re.findall(
        r"^\| `(lib/[^:\n]+):(\d+)` \| (.*?) \| (.*?) \|$", appendix, re.M
    )
    row_locs = {(r, int(n)) for r, n, _, _ in rows}
    errors: list[str] = []
    if len(allowed) != skipped or skipped != len(rows):
        errors.append(f"token-allow 数量不一致：注释行={len(allowed)} 豁免={skipped} 附录={len(rows)}")
    for r, n in sorted(allowed - row_locs):
        errors.append(f"附录缺少 {r}:{n}")
    for r, n in sorted(row_locs - allowed):
        errors.append(f"附录多余 {r}:{n}（源码该行已无 token-allow）")
    for _, _, summary, reason in rows:
        if len(summary.strip("` ")) < 8 or not reason.strip():
            errors.append(f"附录摘要或理由为空：{summary} / {reason}")
    return errors


def main() -> int:
    errors = check()
    if errors:
        print("❌ token-allow 一致性检查未通过：")
        for e in errors:
            print("  " + e)
        return 1
    print(f"✅ token-allow 三方一致（{cdt.scan()[2]} 处），附录行号与摘要齐全")
    return 0


if __name__ == "__main__":
    sys.exit(main())
