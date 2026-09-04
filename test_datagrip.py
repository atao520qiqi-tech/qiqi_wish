"""模拟 DataGrip 从本地直连服务器的 MariaDB"""
import pymysql, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

try:
    conn = pymysql.connect(
        host='8.148.237.11',
        port=3306,
        user='qiqi_app',
        password='<DB_PASSWORD_REMOVED>',
        database='qiqi_wish',
        charset='utf8mb4',
        connect_timeout=8,
    )
    with conn.cursor() as c:
        c.execute("SELECT VERSION(), COUNT(*) AS total FROM orders")
        ver, n = c.fetchone()
        print(f"[OK] 连接成功！MariaDB 版本: {ver}")
        print(f"[OK] orders 表共 {n} 条")
        c.execute("SELECT id, total, status, created_at, LEFT(items, 60) AS items_preview FROM orders ORDER BY id")
        for r in c.fetchall():
            print(f"    id={r[0]}, total=¥{r[1]}, status={r[2]}, created={r[3]}")
            print(f"        items: {r[4]}")
    conn.close()
except pymysql.err.OperationalError as e:
    print(f"[X] 连接失败：{e}")
    sys.exit(1)
except Exception as e:
    print(f"[X] 其他错误：{type(e).__name__}: {e}")
    sys.exit(1)
