#!/usr/bin/env python3
"""设计令牌硬编码检查：扫描 lib/ 中主题目录之外的美学字面量。

Phase 0 为 report-only：默认与 --check 都只输出统计并返回 0，避免在迁移前
阻断开发；Phase 5 接入 CI 后使用 --strict 返回非零退出码。

扫描范围：lib/**/*.dart，排除 lib/theme/ 与迁移期兼容目录 lib/core/theme/。
只检查代码，跳过行注释与块注释（保留字符串，避免误伤 URL）。
行内豁免：命中所在行（或跨行表达式的起始/结束行）的注释里写 `token-allow`
时跳过该命中，并单独统计被豁免数量；仅用于确有必要的例外。
"""

import argparse
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ALLOWED_PREFIXES = ('lib/theme/', 'lib/core/theme/')

# (规则名, 说明, 正则)。正则在去除注释后的整段文本上匹配，因此可跨行。
RULES = (
    ('hardcoded_color', 'Color(0x...) / Color.from*', re.compile(
        r'\bColor\s*\(\s*0x[0-9A-Fa-f]+|\bColor\.from(?:ARGB|RGBO)\s*\('
    )),
    ('material_color', 'Colors.*', re.compile(r'\bColors\.[A-Za-z_][A-Za-z0-9_]*')),
    ('hardcoded_curve', 'Curves.*', re.compile(r'\bCurves\.[A-Za-z_][A-Za-z0-9_]*')),
    ('literal_border_radius', 'BorderRadius.circular(数字)', re.compile(
        r'\b(?:BorderRadius|Radius)\.circular\s*\(\s*\d+(?:\.\d+)?'
    )),
    ('literal_font_size', 'fontSize: 数字', re.compile(r'\bfontSize\s*:\s*\d+(?:\.\d+)?')),
    ('literal_alpha', 'withValues(alpha: 含数字)', re.compile(
        r'withValues\s*\(\s*alpha\s*:\s*[^)]*\d'
    )),
    ('literal_duration', 'Duration(...: 数字，含逻辑超时需人工区分)', re.compile(
        r'\bDuration\s*\(\s*(?:days|hours|minutes|seconds|milliseconds|microseconds)\s*:\s*\d+'
    )),
)


def strip_comments(source: str) -> str:
    """把注释替换为空格并保留换行，字符串字面量原样保留。"""
    out: list[str] = []
    i = 0
    n = len(source)
    while i < n:
        c = source[i]
        nxt = source[i + 1] if i + 1 < n else ''
        if c == '/' and nxt == '/':
            i += 2
            while i < n and source[i] != '\n':
                out.append(' ')
                i += 1
            continue
        if c == '/' and nxt == '*':
            depth = 1
            out.append(' ')
            out.append(' ')
            i += 2
            while i < n and depth > 0:
                if source[i] == '/' and i + 1 < n and source[i + 1] == '*':
                    depth += 1
                    out.append(' ')
                    out.append(' ')
                    i += 2
                elif source[i] == '*' and i + 1 < n and source[i + 1] == '/':
                    depth -= 1
                    out.append(' ')
                    out.append(' ')
                    i += 2
                else:
                    out.append('\n' if source[i] == '\n' else ' ')
                    i += 1
            continue
        if c in ('"', "'"):
            delim = c * 3 if source[i:i + 3] == c * 3 else c
            out.append(delim)
            i += len(delim)
            while i < n:
                if source[i] == '\\':
                    out.append(source[i])
                    if i + 1 < n:
                        out.append(source[i + 1])
                    i += 2
                    continue
                if source[i:i + len(delim)] == delim:
                    out.append(delim)
                    i += len(delim)
                    break
                out.append(source[i])
                i += 1
            continue
        out.append(c)
        i += 1
    return ''.join(out)


def line_of(text: str, index: int) -> int:
    return text.count('\n', 0, index) + 1


def allowed_lines(source: str) -> set[int]:
    """返回包含 `token-allow` 注释的行号集合（按原始源码计算）。"""
    return {
        number
        for number, line in enumerate(source.splitlines(), start=1)
        if 'token-allow' in line
    }


def scan() -> tuple[int, list[tuple[str, int, str, str]], int]:
    findings: list[tuple[str, int, str, str]] = []
    skipped = 0
    scanned = 0
    for path in sorted((ROOT / 'lib').rglob('*.dart')):
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith(ALLOWED_PREFIXES):
            continue
        scanned += 1
        source = path.read_text(encoding='utf-8')
        text = strip_comments(source)
        allow = allowed_lines(source)
        for rule, _, pattern in RULES:
            for match in pattern.finditer(text):
                start_line = line_of(text, match.start())
                end_line = line_of(text, max(match.start(), match.end() - 1))
                if any(line in allow for line in range(start_line, end_line + 1)):
                    skipped += 1
                    continue
                findings.append((rel, start_line, rule, match.group(0).strip()))
    return scanned, findings, skipped


def main() -> int:
    parser = argparse.ArgumentParser(description='检查 lib/ 中主题目录之外的美学字面量')
    parser.add_argument('--check', action='store_true',
                        help='Phase 0 report-only：输出报告但不阻断（与默认行为一致）')
    parser.add_argument('--strict', action='store_true',
                        help='严格模式：存在任何命中时返回非零退出码（Phase 5 接入 CI）')
    parser.add_argument('--max-details', type=int, default=20,
                        help='最多列出多少条明细，默认 20')
    args = parser.parse_args()

    scanned, findings, skipped = scan()
    counts = Counter(rule for _, _, rule, _ in findings)
    files_by_rule: dict[str, set[str]] = defaultdict(set)
    for rel, _, rule, _ in findings:
        files_by_rule[rule].add(rel)
    top_files = Counter(rel for rel, _, _, _ in findings).most_common(10)

    mode = 'strict' if args.strict else 'report-only'
    print(f'== 设计令牌硬编码报告（{mode}）==')
    print(f'扫描 {scanned} 个 Dart 文件，排除 {", ".join(ALLOWED_PREFIXES)}')
    print(f'{"规则":<24}{"数量":>6}{"文件数":>8}  说明')
    for rule, label, _ in RULES:
        print(f'{rule:<24}{counts.get(rule, 0):>6}{len(files_by_rule.get(rule, ())):>8}  {label}')
    print(f'合计: {len(findings)} 处，分布在 {len({f[0] for f in findings})} 个文件')
    if skipped:
        print(f'已按 token-allow 豁免 {skipped} 处')
    if top_files:
        print('热点文件:')
        for rel, count in top_files:
            print(f'  {count:>4}  {rel}')
    if findings and args.max_details > 0:
        print(f'明细（最多 {args.max_details} 条）:')
        for rel, line, rule, snippet in findings[:args.max_details]:
            print(f'  {rel}:{line}  [{rule}]  {snippet[:80]}')
    if not findings:
        print('✅ 未发现硬编码美学值')
        return 0
    if args.strict:
        print('❌ --strict：存在硬编码美学值')
        return 1
    print('ℹ️ Phase 0 report-only：--check 不阻断；Phase 5 接入 CI 后改用 --strict。')
    return 0


if __name__ == '__main__':
    sys.exit(main())
