<template>
  <view class="page-orders">
    <!-- 顶部 Header -->
    <view class="o-header">
      <view class="o-back" @click="goBack"><text>‹</text></view>
      <view class="o-title-wrap">
        <text class="o-title">我的心愿单</text>
        <text class="o-sub">每一份都有人记着 ♡</text>
      </view>
      <view class="o-back" style="opacity:0;"><text>·</text></view>
    </view>

    <!-- 统计卡片 -->
    <view class="o-stats" v-if="orders.length">
      <view class="o-stat-card pending">
        <text class="o-stat-num">{{ stats.pending }}</text>
        <text class="o-stat-label">待实现</text>
      </view>
      <view class="o-stat-card accepted">
        <text class="o-stat-num">{{ stats.accepted }}</text>
        <text class="o-stat-label">已接收</text>
      </view>
      <view class="o-stat-card done">
        <text class="o-stat-num">{{ stats.done }}</text>
        <text class="o-stat-label">已兑现</text>
      </view>
      <view class="o-stat-card cancelled">
        <text class="o-stat-num">{{ stats.cancelled }}</text>
        <text class="o-stat-label">已取消</text>
      </view>
    </view>

    <!-- Tab 切换 -->
    <view class="o-tabs" v-if="orders.length">
      <view
        v-for="t in tabs"
        :key="t.key"
        :class="['o-tab', { active: activeTab === t.key }]"
        @click="activeTab = t.key"
      >
        <text class="o-tab-emoji">{{ t.emoji }}</text>
        <text class="o-tab-text">{{ t.name }}</text>
        <view class="o-tab-badge" v-if="badgeCount(t.key) > 0">{{ badgeCount(t.key) }}</view>
      </view>
    </view>

    <!-- 订单列表 -->
    <scroll-view class="o-list" scroll-y v-if="filteredOrders.length">
      <view v-for="order in filteredOrders" :key="order.id" class="o-card" @click="openDetail(order)">
        <!-- 卡片头 -->
        <view class="o-card-head">
          <view :class="['o-status-tag', statusClass(order.status)]">
            <text class="o-status-emoji">{{ statusEmoji(order.status) }}</text>
            <text class="o-status-text">{{ order.status }}</text>
          </view>
          <view class="o-no-badge">No.{{ order.id }}</view>
        </view>

        <!-- 商品列表 -->
        <view class="o-card-items">
          <view v-for="(it, idx) in order.items.slice(0, 4)" :key="idx" class="o-card-item">
            <text class="o-card-item-emoji">{{ it.emoji || '🎁' }}</text>
            <view class="o-card-item-info">
              <text class="o-card-item-name">{{ it.name }}</text>
              <text class="o-card-item-label">{{ it.priceLabel }}</text>
            </view>
            <text class="o-card-item-qty">×{{ it.qty }}</text>
          </view>
          <view v-if="order.items.length > 4" class="o-card-more">
            <text>还有 {{ order.items.length - 4 }} 项...</text>
          </view>
        </view>

        <!-- 备注 -->
        <view class="o-card-note" v-if="order.note">
          <text class="o-note-label">💌 留言</text>
          <text class="o-note-text">{{ order.note }}</text>
        </view>

        <!-- 卡片尾 / 进度 -->
        <view class="o-card-foot">
          <view class="o-progress" v-if="order.status === '已接单'">
            <text class="o-progress-emoji">🎯</text>
            <text class="o-progress-text">男友正在路上，再等等 ♡</text>
          </view>
          <view class="o-progress-done" v-else-if="order.status === '已完成'">
            <text class="o-progress-emoji">✅</text>
            <text class="o-progress-text">已完成于 {{ formatTime(order.completedAt) }}</text>
          </view>
          <view class="o-progress-tip" v-else-if="order.status === '待实现'">
            <text class="o-progress-emoji">💭</text>
            <text class="o-progress-text">等他接单</text>
          </view>

          <!-- 操作区 -->
          <view class="o-actions" @click.stop>
            <view class="o-action-btn ghost" v-if="order.status === '待实现'" @click="cancelOrder(order)">
              <text>取消</text>
            </view>
            <view class="o-action-btn" v-if="order.status === '待实现' || order.status === '已接单'" @click="shareText(order)">
              <text>提醒他</text>
            </view>
          </view>
        </view>
      </view>
    </scroll-view>

    <!-- 空状态 -->
    <view class="o-empty" v-else>
      <text class="o-empty-emoji">{{ emptyEmoji }}</text>
      <text class="o-empty-title">{{ emptyTitle }}</text>
      <text class="o-empty-desc">{{ emptyDesc }}</text>
      <view class="o-empty-btn" @click="goShop">
        <text>♡ 去挑一份心愿</text>
      </view>
    </view>

    <!-- 详情弹层 -->
    <view v-if="detailOrder" class="o-overlay" @click="detailOrder = null">
      <view class="o-detail" @click.stop>
        <view class="o-detail-head">
          <view class="o-detail-id">心愿 No.{{ detailOrder.id }}</view>
          <text class="o-detail-close" @click="detailOrder = null">×</text>
        </view>
        <view :class="['o-status-tag big', statusClass(detailOrder.status)]">
          <text class="o-status-emoji">{{ statusEmoji(detailOrder.status) }}</text>
          <text class="o-status-text">{{ detailOrder.status }}</text>
        </view>
        <view class="o-detail-items">
          <view v-for="(it, idx) in detailOrder.items" :key="idx" class="o-detail-item">
            <text class="o-detail-item-emoji">{{ it.emoji || '🎁' }}</text>
            <view class="o-detail-item-info">
              <text class="o-detail-item-name">{{ it.name }} ×{{ it.qty }}</text>
              <text class="o-detail-item-label">{{ it.priceLabel }}</text>
            </view>
          </view>
        </view>
        <view class="o-detail-note" v-if="detailOrder.note">
          <text class="o-note-label">💌 我说的</text>
          <text class="o-note-text">{{ detailOrder.note }}</text>
        </view>
        <view class="o-detail-time">
          <text>下单：{{ formatTime(detailOrder.createdAt) }}</text>
          <text v-if="detailOrder.completedAt">完成：{{ formatTime(detailOrder.completedAt) }}</text>
        </view>
      </view>
    </view>

    <!-- Toast -->
    <view v-if="toastMsg" class="o-toast"><text>{{ toastMsg }}</text></view>
  </view>
</template>

<script>
import { fetchOrders, cancelOrder, updateOrder, deleteOrder } from '@/common/api.js';

export default {
  data() {
    return {
      orders: [],
      activeTab: 'all',
      detailOrder: null,
      toastMsg: '',
      timer: null,
      lastIds: new Set()
    };
  },
  computed: {
    tabs() {
      return [
        { key: 'all', name: '全部', emoji: '✨' },
        { key: '待实现', name: '待实现', emoji: '💭' },
        { key: '已接单', name: '已接收', emoji: '🎯' },
        { key: '已完成', name: '已兑现', emoji: '✅' },
        { key: '已取消', name: '已取消', emoji: '💔' }
      ];
    },
    filteredOrders() {
      if (this.activeTab === 'all') return this.orders;
      return this.orders.filter(o => o.status === this.activeTab);
    },
    stats() {
      return {
        pending:   this.orders.filter(o => o.status === '待实现').length,
        accepted:  this.orders.filter(o => o.status === '已接单').length,
        done:      this.orders.filter(o => o.status === '已完成').length,
        cancelled: this.orders.filter(o => o.status === '已取消').length,
      };
    },
    emptyEmoji() {
      if (!this.orders.length) return '💝';
      return '🔍';
    },
    emptyTitle() {
      if (!this.orders.length) return '还没有下过心愿';
      return '当前分类下没有心愿';
    },
    emptyDesc() {
      if (!this.orders.length) return '去挑一份喜欢的吧 ♡';
      return '换个分类看看吧';
    }
  },
  onLoad() {
    this.refresh();
    this.timer = setInterval(() => this.refresh(true), 8000);
  },
  onUnload() {
    if (this.timer) clearInterval(this.timer);
  },
  onShow() {
    this.refresh();
  },
  methods: {
    async refresh(quiet = false) {
      try {
        const list = await fetchOrders();
        // 状态变化提醒
        list.forEach(o => {
          if (this.lastIds.has(o.id) && this.knownStatuses.get(o.id) && this.knownStatuses.get(o.id) !== o.status) {
            if (o.status === '已接单') this.showToast(`🎯 心愿 #${o.id} 被接收啦`);
            else if (o.status === '已完成') this.showToast(`✅ 心愿 #${o.id} 已完成 ♡`);
          }
        });
        this.orders = list;
        if (!this.knownStatuses) this.knownStatuses = new Map();
        list.forEach(o => this.knownStatuses.set(o.id, o.status));
        list.forEach(o => this.lastIds.add(o.id));
      } catch (e) {
        if (!quiet) this.showToast('加载失败');
      }
    },
    badgeCount(key) {
      if (key === 'all') return this.orders.length;
      return this.orders.filter(o => o.status === key).length;
    },
    openDetail(order) {
      this.detailOrder = order;
    },
    async cancelOrder(order) {
      try {
        await cancelOrder(order.id);
        await this.refresh();
        this.showToast('已取消 ♡');
      } catch (e) {
        this.showToast('取消失败');
      }
    },
    shareText(order) {
      const itemNames = order.items.map(it => it.name).join('、');
      uni.setClipboardData({
        data: `我刚刚许了个心愿：${itemNames} 💕 记得帮我实现哦～`,
        success: () => this.showToast('已复制，去提醒他吧 ♡')
      });
    },
    statusClass(s) {
      return {
        'pending':   s === '待实现',
        'accepted':  s === '已接单',
        'done':      s === '已完成',
        'cancelled': s === '已取消'
      };
    },
    statusEmoji(s) {
      return {
        '待实现': '💭', '已接单': '🎯', '已完成': '✅', '已取消': '💔'
      }[s] || '✨';
    },
    formatTime(ts) {
      if (!ts) return '';
      const d = new Date(ts);
      if (isNaN(d.getTime())) return '';
      const pad = n => String(n).padStart(2, '0');
      // 统一显示完整年月日时分：2026-09-05 01:08
      return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
    },
    goBack() {
      // 页面栈有上一页（从首页点进来）→ 正常返回；
      // 栈里只有自己（直接打开链接/刷新页面）→ reLaunch 回首页，否则 navigateBack 会静默失败
      const pages = getCurrentPages();
      if (pages.length > 1) {
        uni.navigateBack();
      } else {
        uni.reLaunch({ url: '/pages/index/index' });
      }
    },
    goShop() {
      // 首页不是 tabBar 页面（pages.json 未配 tabBar），不能用 switchTab，用 reLaunch
      uni.reLaunch({ url: '/pages/index/index' });
    },
    showToast(msg) {
      this.toastMsg = msg;
      setTimeout(() => { this.toastMsg = ''; }, 1800);
    }
  }
};
</script>

<style>
page {
  font-family: -apple-system, BlinkMacSystemFont, 'PingFang SC', sans-serif;
  background:
    radial-gradient(circle at 20% 0%, #FFE4EC 0%, transparent 40%),
    linear-gradient(180deg, #FFF8FA, #f5f5f5 30%);
  color: #333;
  height: 100vh;
  overflow: hidden;
  width: 100%;
}
::-webkit-scrollbar { display: none !important; width: 0 !important; height: 0 !important; }
scroll-view { scrollbar-width: none; -webkit-overflow-scrolling: touch; }
scroll-view::-webkit-scrollbar { display: none; width: 0; height: 0; }
view, text, scroll-view { box-sizing: border-box; }

.page-orders { min-height: 100vh; padding-bottom: 60rpx; }

/* 顶部（custom 导航：顶部 padding 叠加状态栏高度，H5 端为 0 不影响） */
.o-header {
  background: linear-gradient(135deg, #ff5b8d 0%, #ff8ab3 100%);
  padding: calc(30rpx + var(--status-bar-height, 0px)) 24rpx 30rpx;
  display: flex;
  align-items: center;
  justify-content: space-between;
  box-shadow: 0 6rpx 20rpx rgba(255,91,141,0.2);
}
.o-back {
  width: 64rpx; height: 64rpx; border-radius: 50%;
  background: rgba(255,255,255,0.25);
  display: flex; align-items: center; justify-content: center;
}
.o-back text { font-size: 40rpx; color: #fff; line-height: 1; }
.o-title-wrap { display: flex; flex-direction: column; align-items: center; }
.o-title { color: #fff; font-size: 32rpx; font-weight: 800; }
.o-sub { color: rgba(255,255,255,0.85); font-size: 22rpx; margin-top: 4rpx; }

/* 统计 */
.o-stats {
  display: flex; gap: 16rpx; padding: 24rpx 24rpx 0;
}
.o-stat-card {
  flex: 1; padding: 22rpx 8rpx; border-radius: 20rpx;
  display: flex; flex-direction: column; align-items: center;
  box-shadow: 0 4rpx 14rpx rgba(0,0,0,0.06);
}
.o-stat-card.pending   { background: linear-gradient(135deg, #FFE0B2, #FFB74D); color: #5C2C00; }
.o-stat-card.accepted  { background: linear-gradient(135deg, #B3E5FC, #4FC3F7); color: #014361; }
.o-stat-card.done      { background: linear-gradient(135deg, #C8E6C9, #66BB6A); color: #1B5E20; }
.o-stat-card.cancelled { background: linear-gradient(135deg, #F5F5F5, #E0E0E0); color: #666; }
.o-stat-num { font-size: 40rpx; font-weight: 800; line-height: 1.2; }
.o-stat-label { font-size: 22rpx; opacity: 0.85; }

/* Tab */
.o-tabs {
  display: flex; gap: 16rpx; padding: 28rpx 24rpx 8rpx;
  overflow-x: auto;
}
.o-tab {
  flex-shrink: 0; padding: 14rpx 24rpx;
  border-radius: 32rpx; background: #fff; color: #666;
  font-size: 24rpx; box-shadow: 0 2rpx 8rpx rgba(0,0,0,0.04);
  display: flex; align-items: center; gap: 6rpx; position: relative;
}
.o-tab.active {
  background: linear-gradient(135deg, #ff5b8d, #ff8ab3);
  color: #fff; font-weight: 700;
  box-shadow: 0 4rpx 12rpx rgba(255,91,141,0.35);
}
.o-tab-emoji { font-size: 24rpx; }
.o-tab-badge {
  background: rgba(0,0,0,0.15); color: inherit;
  font-size: 18rpx; padding: 1rpx 10rpx; border-radius: 12rpx;
  margin-left: 4rpx;
}
.o-tab.active .o-tab-badge { background: rgba(255,255,255,0.3); color: #fff; }

/* 列表 */
.o-list {
  padding: 16rpx 24rpx 0; max-height: calc(100vh - 400rpx);
}

.o-card {
  background: #fff;
  border-radius: 24rpx;
  padding: 24rpx;
  margin-bottom: 20rpx;
  box-shadow: 0 4rpx 16rpx rgba(0,0,0,0.05);
}

.o-card-head {
  display: flex; justify-content: space-between; align-items: center;
  margin-bottom: 18rpx;
}
/* 编号小徽章：替代原来的 #13 灰字 */
.o-no-badge {
  flex-shrink: 0;
  padding: 4rpx 16rpx;
  border-radius: 100rpx;
  background: linear-gradient(135deg, #fff0f6, #ffe3ee);
  color: #ff6b9d;
  font-size: 22rpx;
  font-weight: 700;
  letter-spacing: 1rpx;
  line-height: 1.4;
}

.o-status-tag {
  display: flex; align-items: center; gap: 6rpx;
  padding: 6rpx 14rpx; border-radius: 20rpx;
  font-weight: 700;
}
.o-status-tag.big { padding: 10rpx 22rpx; font-size: 28rpx; margin-bottom: 20rpx; }
.o-status-tag.pending   { background: #FFE8D1; color: #B35800; }
.o-status-tag.accepted  { background: #D1E8F5; color: #014361; }
.o-status-tag.done      { background: #D7F0DA; color: #1B5E20; }
.o-status-tag.cancelled { background: #F0F0F0; color: #999; }
.o-status-emoji { font-size: 22rpx; }
.o-status-text { font-size: 22rpx; }

/* 商品列表 */
.o-card-items { margin-bottom: 16rpx; }
.o-card-item {
  display: flex; align-items: center; gap: 16rpx;
  padding: 12rpx 0; border-bottom: 1rpx dashed #f0f0f0;
}
.o-card-item:last-of-type { border-bottom: none; }
.o-card-item-emoji { font-size: 40rpx; flex-shrink: 0; }
.o-card-item-info { flex: 1; min-width: 0; }
.o-card-item-name {
  font-size: 26rpx; color: #333; font-weight: 600; display: block;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
}
.o-card-item-label {
  font-size: 20rpx; color: #ff8ab3; display: block;
  background: #FFF0F5; padding: 2rpx 10rpx; border-radius: 10rpx;
  margin-top: 4rpx; align-self: flex-start;
  display: inline-block;
}
.o-card-item-qty { font-size: 26rpx; color: #888; flex-shrink: 0; }
.o-card-more {
  text-align: center; color: #bbb; font-size: 22rpx;
  padding: 8rpx 0 4rpx;
}

/* 备注 */
.o-card-note {
  background: #FFFBF0; border-left: 4rpx solid #FFD23F;
  padding: 14rpx 18rpx; border-radius: 12rpx;
  margin-bottom: 16rpx;
}
.o-note-label {
  font-size: 22rpx; color: #B35900; font-weight: 700; display: block;
}
.o-note-text {
  font-size: 24rpx; color: #555; display: block;
  margin-top: 6rpx; line-height: 1.5;
}

/* 卡片尾 */
.o-card-foot {
  display: flex; justify-content: space-between; align-items: center;
  padding-top: 14rpx; border-top: 1rpx solid #f5f5f5;
}
.o-progress, .o-progress-done, .o-progress-tip {
  display: flex; align-items: center; gap: 6rpx;
}
.o-progress-emoji { font-size: 24rpx; }
.o-progress-text { font-size: 22rpx; color: #ff5b8d; font-weight: 600; }
.o-progress-done .o-progress-text { color: #4CAF50; }
.o-progress-tip .o-progress-text { color: #999; font-weight: 400; }

.o-actions { display: flex; gap: 12rpx; }
.o-action-btn {
  font-size: 22rpx; padding: 10rpx 22rpx; border-radius: 24rpx;
  background: linear-gradient(135deg, #ff5b8d, #ff8ab3);
  color: #fff; font-weight: 600;
  box-shadow: 0 2rpx 8rpx rgba(255,91,141,0.3);
}
.o-action-btn.ghost {
  background: #f5f5f5; color: #888;
  box-shadow: none;
}

/* 空状态 */
.o-empty {
  display: flex; flex-direction: column; align-items: center;
  padding: 120rpx 40rpx;
}
.o-empty-emoji { font-size: 120rpx; animation: float 2.4s ease-in-out infinite; }
.o-empty-title { font-size: 32rpx; color: #333; font-weight: 700; margin-top: 24rpx; }
.o-empty-desc { font-size: 24rpx; color: #999; margin-top: 8rpx; }
.o-empty-btn {
  margin-top: 40rpx;
  background: linear-gradient(135deg, #ff5b8d, #ff8ab3);
  color: #fff; padding: 18rpx 48rpx; border-radius: 36rpx;
  font-size: 28rpx; font-weight: 700;
  box-shadow: 0 4rpx 14rpx rgba(255,91,141,0.4);
}

@keyframes float {
  0%, 100% { transform: translateY(0); }
  50% { transform: translateY(-12rpx); }
}

/* 详情弹层 */
.o-overlay {
  position: fixed; inset: 0;
  background: rgba(0,0,0,0.55);
  z-index: 999;
  display: flex; align-items: center; justify-content: center;
}
.o-detail {
  width: 660rpx; max-height: 80vh;
  background: #fff; border-radius: 28rpx;
  padding: 28rpx; overflow-y: auto;
  animation: pop 0.3s cubic-bezier(0.34, 1.56, 0.64, 1);
}
@keyframes pop {
  from { transform: scale(0.6); opacity: 0; }
  to { transform: scale(1); opacity: 1; }
}
.o-detail-head {
  display: flex; justify-content: space-between; align-items: center;
  margin-bottom: 16rpx;
}
.o-detail-id { font-size: 28rpx; font-weight: 800; color: #333; }
.o-detail-close {
  width: 56rpx; height: 56rpx; border-radius: 50%;
  background: #f5f5f5; color: #888; font-size: 36rpx;
  display: flex; align-items: center; justify-content: center;
}
.o-detail-items { margin: 18rpx 0; }
.o-detail-item {
  display: flex; align-items: center; gap: 14rpx;
  padding: 14rpx 0; border-bottom: 1rpx dashed #f0f0f0;
}
.o-detail-item:last-child { border-bottom: none; }
.o-detail-item-emoji { font-size: 36rpx; }
.o-detail-item-info { flex: 1; }
.o-detail-item-name { font-size: 26rpx; color: #333; font-weight: 600; display: block; }
.o-detail-item-label { font-size: 22rpx; color: #D63384; display: block; margin-top: 4rpx; }
.o-detail-note {
  background: #FFFBF0; border-radius: 12rpx;
  padding: 14rpx 18rpx; margin: 16rpx 0;
}
.o-detail-time {
  display: flex; flex-direction: column; gap: 6rpx;
  margin-top: 18rpx; font-size: 22rpx; color: #999;
}

/* Toast */
.o-toast {
  position: fixed; bottom: 200rpx; left: 50%;
  transform: translateX(-50%);
  background: rgba(0,0,0,0.78); color: #fff;
  padding: 18rpx 36rpx; border-radius: 36rpx;
  font-size: 26rpx; z-index: 1001; white-space: nowrap;
}
</style>
