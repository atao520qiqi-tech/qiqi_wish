import urllib.request, json
r = urllib.request.urlopen('http://8.148.237.11:3001/api/orders', timeout=8)
data = json.loads(r.read().decode('utf-8'))
print(json.dumps(data, ensure_ascii=False, indent=2))
print('\n=== 订单汇总 ===')
print(f'共 {len(data)} 条订单')
for o in data:
    items = o['items']
    items_type = type(items).__name__
    print(f'  id={o["id"]}, total={o["total"]}, status={o["status"]}, items类型={items_type}({len(items)}个), mailSent={o["mailSent"]}, createdAt={o["createdAt"]}')
