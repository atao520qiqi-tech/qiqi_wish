import sys, io, re
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
with open(r'C:\Users\19812\Desktop\WishBoutique\src\style.css', 'r', encoding='utf-8') as f:
    s = f.read()
print('char count:', len(s))
# 找关键 CSS
for kw in ['.filters', '.grid', 'section.menu']:
    for m in re.finditer(re.escape(kw) + r'[{,\s]', s):
        i = m.start()
        snippet = s[max(0, i-30):i+200]
        print(f'\n[{i}] {kw}:')
        print(snippet)
