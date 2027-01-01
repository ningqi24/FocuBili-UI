#!/usr/bin/env python3
"""提交前静态检查：在无法运行 flutter analyze 的机器上，抓出常见的 lint 问题。

本机是 aarch64，Flutter 官方 Linux SDK 只有 x64 包，无法本地跑 analyze。
历史 CI 失败几乎都是这几类可被文本规则发现的问题，因此在提交前先扫一遍。

规则刻意保守：宁可漏报也不误报，误报会让人忽略真正的错误。
"""

import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / 'lib'
TEST = ROOT / 'test'

problems = []


def add(path, line, rule, message):
    try:
        rel = str(Path(path).relative_to(ROOT))
    except ValueError:
        rel = str(path)
    problems.append((rel, line, rule, message))


def dart_files():
    return sorted(list(LIB.rglob('*.dart')) + list(TEST.rglob('*.dart')))


def check_string_concat():
    """字符串与值用 + 拼接：应改成插值。CI 报 prefer_interpolation_to_compose_strings。"""
    # 匹配「字符串字面量 + 表达式」：字面量紧跟 + 且右侧不是另一个纯字面量。
    # 字面量后紧跟 +，且右侧是标识符或调用（纯字面量拼接 lint 不报）。
    # 分别匹配单引号与双引号，避免反向引用在原始字符串里的转义问题。
    patterns = (
        re.compile(r"'[^']*'\s*\+\s*(?:[A-Za-z_$]|\w+\s*\()"),
        re.compile(r'"[^"]*"\s*\+\s*(?:[A-Za-z_$]|\w+\s*\()'),
    )
    for path in dart_files():
        for i, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            code = line.split('//')[0]
            if any(p.search(code) for p in patterns):
                add(path, i, 'prefer_interpolation', '字符串拼接建议改为插值')


def check_multi_underscore():
    """回调里用 __ 作为第二个未使用参数：lint 要求单个 _。"""
    pattern = re.compile(r'\b\w+\?\s+__\s*[),]')
    for path in dart_files():
        for i, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            if pattern.search(line):
                add(path, i, 'unnecessary_underscores', '多个下划线应合并为 _')


def check_dangling_library_doc():
    """只有 export 的 barrel 文件，顶部文档注释需要 library; 指令。"""
    for path in dart_files():
        lines = path.read_text(encoding='utf-8').split('\n')
        if not lines or not lines[0].startswith('///'):
            continue
        has_export = any(l.strip().startswith('export ') for l in lines)
        has_code = any(
            l.strip() and not l.strip().startswith(('///', '//', 'export ', 'library'))
            for l in lines
        )
        has_library = any(l.strip() == 'library;' for l in lines)
        if has_export and not has_code and not has_library:
            add(path, 1, 'dangling_library_doc', 'export 文件需在注释后加 library;')


def check_nullable_const():
    """声明可空但直接赋非空常量。"""
    pattern = re.compile(r'final\s+[\w<>]+\?\s+\w+\s*=\s*const\s')
    for path in dart_files():
        for i, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            if pattern.search(line):
                add(path, i, 'unnecessary_nullable', '类型可改为非空')


def check_empty_catch():
    """空 catch 块会触发 lint（本仓库用 catch (_) {} 是允许的，这里只抓 catch 后无参数）。"""
    return


def check_format():
    """dart format 必须无改动。"""
    result = subprocess.run(
        ['/root/dart-sdk/bin/dart', 'format', '--output=none',
         '--set-exit-if-changed', 'lib', 'test'],
        cwd=ROOT, capture_output=True, text=True,
    )
    if result.returncode != 0:
        problems.append(('(格式)', 0, 'dart_format',
                         '存在未格式化文件，请运行 dart format lib test'))


def check_syntax():
    """dart format 同时充当语法解析器。"""
    for path in dart_files():
        result = subprocess.run(
            ['/root/dart-sdk/bin/dart', 'format', str(path)],
            capture_output=True, text=True,
        )
        combined = result.stdout + result.stderr
        if 'Could not format' in combined:
            detail = next(
                (l for l in combined.split('\n') if 'line' in l),
                '无法解析',
            )
            add(path, 0, 'syntax', detail.strip())


def check_token_allow_consistency():
    """token-allow 注释行、审计豁免与 checklist 附录三方一致。"""
    import check_token_allow
    for err in check_token_allow.check():
        add('docs/theme-phase3b-migration-checklist.md', 0, 'token_allow', err)


def main():
    check_syntax()
    check_format()
    check_string_concat()
    check_multi_underscore()
    check_dangling_library_doc()
    check_nullable_const()
    check_token_allow_consistency()

    if not problems:
        print('✅ 静态检查通过')
        return 0

    print(f'❌ 发现 {len(problems)} 个问题：')
    for path, line, rule, message in problems:
        loc = f'{path}:{line}' if line else path
        print(f'  {loc}  [{rule}] {message}')
    return 1


if __name__ == '__main__':
    sys.exit(main())
