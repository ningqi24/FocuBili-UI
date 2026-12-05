import io, re
p = 'test/widget_test.dart'
s = io.open(p, encoding='utf-8').read()

# 1) 形如: final dynamic X = tester.state(
  find.byKey(const Key('more-settings-menu')),
);
pat_decl = re.compile(
    r"[ \t]*final dynamic \w+ = tester\.state\(\s*\n\s*find\.byKey\(const Key\('more-settings-menu'\)\),\s*\n\s*\);\s*\n",
)
s, n1 = pat_decl.subn("", s)

# 2) 任意 X.showButtonMenu(); -> 点击按钮
pat_call = re.compile(r"[ \t]*\w+\.showButtonMenu\(\);")
def repl(m):
    line = m.group(0)
    indent = line[:len(line) - len(line.lstrip())]
    return (indent + "await tester.tap(find.byKey(const Key('more-settings-menu')));")
s, n2 = pat_call.subn(repl, s)

print('decl removed', n1, '/ calls replaced', n2)
io.open(p, 'w', encoding='utf-8').write(s)
