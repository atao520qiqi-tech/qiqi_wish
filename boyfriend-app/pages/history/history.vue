<template>
  <view class="page-history">
    <!-- 统计卡片 -->
    <view class="stats-row">
      <view class="stat-card">
        <text class="stat-num">{{ totalDone }}</text>
        <text class="stat-label">已完成</text>
      </view>
      <view class="stat-card">
        <text class="stat-num">{{ totalItems }}</text>
        <text class="stat-label">兑现心愿</text>
      </view>
      <view class="stat-card">
        <text class="stat-num">{{ thisMonth }}</text>
        <text class="stat-label">本月</text>
      </view>
    </view>

    <!-- 历史记录列表 -->
    <view class="history-list" v-if="doneOrders.length">
      <view v-for="order in doneOrders" :key="order.id" class="history-card">
        <view class="history-header">
          <text class="history-date">✅ {{ formatDate(order.completedAt) }}</text>
          <text class="history-id">No.{{ order.wishNumber }}</text>
        </view>
        <view class="history-items">
          <view v-for="item in order.items" :key="item.id" class="history-item">
            <text class="history-item-name">{{ item.name }}</text>
            <text class="history-item-label">{{ item.priceLabel }}</text>
          </view>
        </view>
        <view class="history-note" v-if="order.note">
          <text class="note-emoji">💬</text>
          <text class="note-text">{{ order.note }}</text>
        </view>
      </view>
    </view>

    <!-- 空状态 -->
    <view class="empty" v-else>
      <text class="empty-icon">📭</text>
      <text class="empty-title">还没有完成记录</text>
      <text class="empty-desc">快去接下她的第一个心愿吧</text>
    </view>
  </view>
</template>

<script>
import { fetchOrders } from '@/common/api.js';

export default {
  data() {
    return {
      orders: []
    };
  },
  computed: {
    doneOrders() {
      return this.orders
        .filter(o => o.status === '已完成' || o.status === 'done')
        .sort((a, b) => new Date(b.completedAt) - new Date(a.completedAt));
    },
    totalDone() {
      return this.doneOrders.length;
    },
    totalItems() {
      return this.doneOrders.reduce((s, o) => s + o.items.reduce((a, i) => a + i.qty, 0), 0);
    },
    thisMonth() {
      const now = new Date();
      return this.doneOrders.filter(o => {
        const d = new Date(o.completedAt);
        return d.getMonth() === now.getMonth() && d.getFullYear() === now.getFullYear();
      }).length;
    }
  },
  onLoad() {
    this.refreshOrders();
  },
  onShow() {
    this.refreshOrders();
  },
  methods: {
    async refreshOrders() {
      try {
        const list = await fetchOrders();
        this.orders = list.map(o => ({
          ...o,
          items: (o.items || []).map(i => ({
            ...i,
            priceLabel: i.price ? `¥${i.price}` : '专属服务'
          }))
        }));
      } catch (e) { /* 静默 */ }
    },
    formatDate(ts) {
      if (!ts) return '';
      const d = new Date(ts);
      if (isNaN(d.getTime())) return '';
      const pad = n => String(n).padStart(2, '0');
      // 统一显示完整年月日时分：2026-09-05 01:46
      return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
    }
  }
};
</script>

<style>
@import '@/common/style.css';
</style>
