<template>
  <view class="page-index">
    <!-- 顶部状态 -->
    <view class="top-bar">
      <view class="greeting">
        <text class="greeting-text">💪 我来守护</text>
        <view style="display:flex;align-items:center;gap:12rpx;">
          <view class="day-pill">
            <text>第</text>
            <text style="margin:0 4rpx;font-weight:800;font-size:26rpx;">{{ stats.devDay || 1 }}</text>
            <text>天</text>
          </view>
          <view class="day-pill wish">
            <text>已许</text>
            <text style="margin:0 4rpx;font-weight:800;font-size:26rpx;">{{ stats.totalWishes || 0 }}</text>
            <text>愿</text>
          </view>
        </view>
      </view>
      <text class="date">{{ today }} · {{ stats.totalWishes > 0 ? '共守护 ' + stats.totalWishes + ' 颗心' : '等待第一颗心' }}</text>
    </view>

    <!-- 待接心愿 -->
    <view class="section" v-if="pendingOrders.length">
      <view class="section-head">
        <view class="section-tag pending">待接单</view>
        <text class="section-count">{{ pendingOrders.length }} 个心愿等着你</text>
      </view>

      <view v-for="order in pendingOrders" :key="order.id" class="order-card">
        <view class="order-header">
          <view class="order-time">🕐 {{ formatTime(order.createdAt) }}</view>
          <text class="order-id">No.{{ order.wishNumber }}</text>
        </view>

        <view class="order-items">
            <view v-for="item in order.items" :key="item.id" class="order-item">
              <text class="order-item-emoji">{{ item.emoji || '🎁' }}</text>
              <view class="order-item-info">
                <text class="order-item-name">{{ item.name }}</text>
                <text class="order-item-label">{{ item.priceLabel }}</text>
              </view>
              <text class="order-item-qty">×{{ item.qty }}</text>
            </view>
        </view>

        <view class="order-note" v-if="order.note">
          <text class="order-note-label">她说：</text>
          <text class="order-note-text">{{ order.note }}</text>
        </view>

        <view class="order-actions">
          <view class="btn-accept" @click="acceptOrderItem(order)">
            <text>🎯 接收心愿</text>
          </view>
        </view>
      </view>
    </view>

    <!-- 已接单 / 进行中 -->
    <view class="section" v-if="acceptedOrders.length">
      <view class="section-head">
        <view class="section-tag accepted">进行中</view>
        <text class="section-count">{{ acceptedOrders.length }} 个正在路上</text>
      </view>

      <view v-for="order in acceptedOrders" :key="order.id" class="order-card accepted-card">
        <view class="order-header">
          <view class="order-time">🎯 已接收 {{ formatTime(order.createdAt) }}</view>
          <text class="order-id">No.{{ order.wishNumber }}</text>
        </view>

        <view class="order-items">
            <view v-for="item in order.items" :key="item.id" class="order-item compact">
              <text class="compact-name">{{ item.name }}</text>
              <text class="compact-label">{{ item.priceLabel }}</text>
            </view>
        </view>

        <view class="order-actions">
          <view class="btn-release" @click="releaseOrderItem(order)">
            <text>↺ 暂不兑现</text>
          </view>
          <view class="btn-done" @click="completeOrderItem(order)">
            <text>✅ 完成兑现</text>
          </view>
        </view>
      </view>
    </view>

    <!-- 无待接心愿 -->
    <view class="empty-state" v-if="!pendingOrders.length && !acceptedOrders.length">
      <text class="empty-icon">🌙</text>
      <text class="empty-title">暂时没有新的心愿</text>
      <text class="empty-desc">她一定在攒着小心思…</text>
    </view>

    <!-- 最近已完成 -->
    <view class="section" v-if="recentDone.length">
      <view class="section-head">
        <view class="section-tag done">最近完成</view>
      </view>
      <view v-for="order in recentDone" :key="order.id" class="order-card done">
        <view class="order-header">
          <view class="order-time">✅ {{ formatTime(order.completedAt) }}</view>
          <text class="order-status done-badge">已完成</text>
        </view>
        <view class="order-items">
          <view v-for="item in order.items" :key="item.id" class="order-item compact">
            <text class="compact-name">{{ item.name }}</text>
            <text class="compact-label">{{ item.priceLabel }}</text>
          </view>
        </view>
      </view>
    </view>
  </view>
</template>

<script>
import { fetchOrders, acceptOrder, completeOrder, releaseOrder, fetchStats } from '@/common/api.js';

export default {
  data() {
    return {
      orders: [],
      timer: null,
      today: '',
      stats: { devDay: 1, totalWishes: 0 }
    };
  },
  computed: {
    pendingOrders() {
      return this.orders.filter(o => o.status === '待实现' || o.status === 'pending');
    },
    acceptedOrders() {
      return this.orders.filter(o => o.status === '已接单' || o.status === 'accepted');
    },
    recentDone() {
      return this.orders.filter(o => o.status === '已完成' || o.status === 'done').slice(0, 3);
    }
  },
  onLoad() {
    this.today = new Date().toLocaleDateString('zh-CN', { month: 'long', day: 'numeric', weekday: 'long' });
    this.refreshOrders(false);
    this.refreshStats();
    this.timer = setInterval(() => { this.refreshOrders(true); this.refreshStats(true); }, 8000);
  },
  onUnload() {
    if (this.timer) clearInterval(this.timer);
  },
  methods: {
    async refreshOrders(quiet = true) {
      try {
        const list = await fetchOrders();
        // 给 items 补 priceLabel（方便模板显示）
        this.orders = list.map(o => ({
          ...o,
          items: (o.items || []).map(i => ({
            ...i,
            priceLabel: i.price ? `¥${i.price}` : '专属服务'
          }))
        }));
      } catch (e) { /* 静默 */ }
    },
    async refreshStats(quiet = true) {
      try {
        const s = await fetchStats();
        this.stats = s;
      } catch (e) { /* 静默 */ }
    },
    async acceptOrderItem(order) {
      try {
        uni.showLoading({ title: '正在接收…' });
        await acceptOrder(order.id);
        await this.refreshOrders();
        uni.hideLoading();
        uni.showToast({ title: '🎯 已通知琪琪', icon: 'success' });
      } catch (e) {
        uni.hideLoading();
        uni.showToast({ title: '操作失败', icon: 'none' });
      }
    },
    async completeOrderItem(order) {
      try {
        uni.showLoading({ title: '已完成～' });
        await completeOrder(order.id);
        await this.refreshOrders();
        uni.hideLoading();
        uni.showToast({ title: '💕 已通知琪琪完成', icon: 'success' });
      } catch (e) {
        uni.hideLoading();
        uni.showToast({ title: '操作失败', icon: 'none' });
      }
    },
    async releaseOrderItem(order) {
      try {
        await releaseOrder(order.id);
        await this.refreshOrders();
        uni.showToast({ title: '已退回，待实现', icon: 'none' });
      } catch (e) {
        uni.showToast({ title: '操作失败', icon: 'none' });
      }
    },
    formatTime(ts) {
      if (!ts) return '';
      const d = new Date(ts);
      if (isNaN(d.getTime())) return '';
      const pad = n => String(n).padStart(2, '0');
      // 统一显示完整年月日时分：2026-09-05 01:08
      return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
    }
  }
};
</script>

<style>
@import '@/common/style.css';
</style>
