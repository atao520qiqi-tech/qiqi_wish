import urllib.request, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
with urllib.request.urlopen('http://8.148.237.11:3001/src/app.js', timeout=10) as r:
    s = r.read().decode('utf-8', errors='replace')
# 统计 menu 数量
import re
n = len(re.findall(r"\[('|\")[a-z]", s.split(".map(([")[0]))
print(f"menu 项数（估算）: {n}")
# 找 filter 分类
m = re.search(r"filter.*?\.map", s)
if m: print(f"filter 段: ...{s[m.start():m.start()+200]}...")
# 找分类列表
cats = re.search(r"\['全部'\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*'([^']+)'", s)
if cats:
    print(f"分类列表: 全部, {', '.join(cats.groups())}")
print(f"app.js 总长度: {len(s)} 字符")
