/**
 * 琪琪许愿铺 - API 模块
 * 女朋友端：通过 HTTP 调用后端 API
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
      timeout: 30000,
      url: `${API_BASE}/api/orders`,
      method: 'GET',
      success: (res) => {
        if (res.statusCode < 200 || res.statusCode >= 300) return reject(new Error((res.data && res.data.error) || '获取失败'));
        if (!Array.isArray(res.data)) return reject(new Error('订单数据格式错误'));
        resolve(numberWishes(res.data));
      },
      fail: () => reject(new Error('网络连接失败，请检查网络'))
    });
  });
}

/**
 * 创建心愿订单
 */
export function createOrder(payload) {
  return new Promise((resolve, reject) => {
    uni.request({
      timeout: 30000,
      url: `${API_BASE}/api/orders`,
      method: 'POST',
      header: { 'Content-Type': 'application/json' },
      data: payload,
      success: (res) => {
        if (res.statusCode < 200 || res.statusCode >= 300) return reject(new Error((res.data && res.data.error) || '提交失败'));
        resolve(res.data);
      },
      fail: () => reject(new Error('网络连接失败，请检查网络'))
    });
  });
}

/**
 * 获取待接单数量（轮询用）
 */
export function getPendingCount() {
  return fetchOrders().then(list => list.filter(o => o.status === '待实现').length);
}

/**
 * 获取每个菜品的已许愿次数（按 item.id 聚合 qty）
 */
export function fetchItemStats() {
  return new Promise((resolve, reject) => {
    uni.request({
      timeout: 30000,
      url: `${API_BASE}/api/item-stats`,
      method: 'GET',
      success: (res) => {
        if (res.statusCode < 200 || res.statusCode >= 300) return reject(new Error((res.data && res.data.error) || '获取失败'));
        resolve(res.data || {});
      },
      fail: () => reject(new Error('网络连接失败，请检查网络'))
    });
  });
}

/**
 * 获取统计（项目开发天数 + 心愿许愿次数）
 */
export function fetchStats() {
  return new Promise((resolve, reject) => {
    uni.request({
      timeout: 30000,
      url: `${API_BASE}/api/stats`,
      method: 'GET',
      success: (res) => {
        if (res.statusCode < 200 || res.statusCode >= 300) return reject(new Error((res.data && res.data.error) || '获取失败'));
        resolve(res.data || {});
      },
      fail: () => reject(new Error('网络连接失败，请检查网络'))
    });
  });
}

export function moneyFormat(n) {
  return n ? `¥${n}` : '专属服务';
}

/**
 * 更新订单（接收 / 取消 / 备注）
 */
export function updateOrder(orderId, payload) {
  return new Promise((resolve, reject) => {
    uni.request({
      timeout: 30000,
      url: `${API_BASE}/api/orders/${orderId}`,
      method: 'PATCH',
      header: { 'Content-Type': 'application/json' },
      data: payload,
      success: (res) => {
        if (res.statusCode < 200 || res.statusCode >= 300) return reject(new Error((res.data && res.data.error) || '更新失败'));
        resolve(res.data);
      },
      fail: () => reject(new Error('网络连接失败，请检查网络'))
    });
  });
}

/**
 * 删除订单
 */
export function deleteOrder(orderId) {
  return new Promise((resolve, reject) => {
    uni.request({
      timeout: 30000,
      url: `${API_BASE}/api/orders/${orderId}`,
      method: 'DELETE',
      success: (res) => {
        if (res.statusCode < 200 || res.statusCode >= 300) return reject(new Error((res.data && res.data.error) || '删除失败'));
        resolve(true);
      },
      fail: () => reject(new Error('网络连接失败，请检查网络'))
    });
  });
}

/**
 * 女友端：取消自己下的心愿
 */
export function cancelOrder(orderId) {
  return updateOrder(orderId, { status: '已取消' });
}
