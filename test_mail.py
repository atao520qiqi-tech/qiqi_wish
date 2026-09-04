#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""直接 POST 触发后端邮件，看能否送达"""
import urllib.request, json, sys

url = "http://8.148.237.11:3001/api/orders"
data = {
    "items": [{"id": "test", "name": "测试心愿", "price": 1, "qty": 1}],
    "note": "邮件测试 - 来自后端直连验证",
    "total": 1
}
req = urllib.request.Request(
    url, data=json.dumps(data).encode('utf-8'),
    headers={'Content-Type': 'application/json'}
)
try:
    with urllib.request.urlopen(req, timeout=10) as r:
        body = r.read().decode('utf-8')
        print(f"[OK] HTTP {r.status}")
        print(json.dumps(json.loads(body), ensure_ascii=False, indent=2))
except Exception as e:
    print(f"[X] 失败: {e}")
