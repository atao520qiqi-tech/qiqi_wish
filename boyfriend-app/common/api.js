/**
 * 心愿守护 - API 模块
 * 男朋友端：通过 HTTP 调用后端 API
 */

const API_BASE = 'https://wish.zhongtao.me';

// 按创建时间给完整心愿单编号，最早的一份为 1。时间相同时保留接口顺序。
// 各状态页共用这个编号，更新心愿时仍使用原始 id。
function numberWishes(orders) {
  const time = order => Date.parse(order.createdAt) || 0;
  return orders.slice()
    .sort((a, b) => time(b) - time(a))
    .map((order, index) => ({ ...order, wishNumber: orders.length - index }));
}

/**
 * 获取订单列表
 */
export function fetchOrders() {
  return new Promise((resolve, reject) => {
    uni.request({
      url: `${API_BASE}/api/orders`,
      method: 'GET',
      success: (res) => {
        if (res.statusCode >= 400) return reject(new Error(res.data.error || '获取失败'));
        resolve(numberWishes(res.data || []));
      },
      fail: (e) => reject(e)
    });
  });
}

/**
 * 接单：标记心愿为已接单（中间态，琪琪会看到"正在路上"）
 */
export function acceptOrder(orderId) {
  return new Promise((resolve, reject) => {
    uni.request({
      url: `${API_BASE}/api/orders/${orderId}`,
      method: 'PATCH',
      header: { 'Content-Type': 'application/json' },
      data: { status: '已接单' },
      success: (res) => {
        if (res.statusCode >= 400) return reject(new Error(res.data.error || '接单失败'));
        resolve(res.data);
      },
      fail: (e) => reject(e)
    });
  });
}

/**
 * 完成心愿：标记已完成
 */
export function completeOrder(orderId) {
  return new Promise((resolve, reject) => {
    uni.request({
      url: `${API_BASE}/api/orders/${orderId}`,
      method: 'PATCH',
      header: { 'Content-Type': 'application/json' },
      data: {
        status: '已完成',
        completedAt: new Date().toISOString()
      },
      success: (res) => {
        if (res.statusCode >= 400) return reject(new Error(res.data.error || '完成失败'));
        resolve(res.data);
      },
      fail: (e) => reject(e)
    });
  });
}

/**
 * 取消已接单（退回待实现）
 */
export function releaseOrder(orderId) {
  return new Promise((resolve, reject) => {
    uni.request({
      url: `${API_BASE}/api/orders/${orderId}`,
      method: 'PATCH',
      header: { 'Content-Type': 'application/json' },
      data: { status: '待实现' },
      success: (res) => {
        if (res.statusCode >= 400) return reject(new Error(res.data.error || '操作失败'));
        resolve(res.data);
      },
      fail: (e) => reject(e)
    });
  });
}

/**
 * 获取统计（项目天数 + 心愿次数）
 */
export function fetchStats() {
  return new Promise((resolve, reject) => {
    uni.request({
      url: `${API_BASE}/api/stats`,
      method: 'GET',
      success: (res) => {
        if (res.statusCode >= 400) return reject(new Error(res.data.error || '获取失败'));
        resolve(res.data || {});
      },
      fail: (e) => reject(e)
    });
  });
}

/**
 * 获取待接单数量
 */
export function getPendingCount() {
  return fetchOrders().then(list => list.filter(o => o.status === '待实现').length);
}
