<template>
  <view :class="['wish-page','page-orders',{quiet}]">
    <view class="o-header">
      <petal-sky />
      <view class="o-back round" @click="goBack" role="button" aria-label="返回许愿铺"><wish-icon name="back"/></view>
      <view class="ink-title">我的心愿单</view>
      <view class="summary">
        <text>{{ stats.pending + stats.accepted }} 份在路上</text><text> · </text><text>{{ stats.done }} 份已兑现</text>
      </view>
    </view>

    <view class="o-tabs" v-if="orders.length">
      <view v-for="t in tabs" :key="t.key" class="o-tab" :class="{active:activeTab===t.key}"
        @click="activeTab=t.key" role="button" :aria-pressed="activeTab===t.key">{{ t.name }}</view>
    </view>
    <view v-if="loadError" class="network-hint" @click="refresh()">网络有点慢，轻触重新加载</view>
    <scroll-view class="o-list" scroll-y :key="activeTab" v-if="filteredOrders.length">
      <view class="book-list">
        <view class="o-card" v-for="(order,i) in filteredOrders" :key="order.id" @click="openDetail(order)"
          :style="{animationDelay:Math.min(i,4)*42+'ms'}">
          <view class="line card-head">
            <view :key="order.status" class="o-status-tag" :class="statusClass(order.status)">
              <wish-icon :name="statusIcon(order.status)" />{{ order.status }}
            </view>
            <text>{{ formatTime(order.createdAt) }}</text>
          </view>
          <view class="letter-items">
            <view v-for="(it, idx) in order.items.slice(0,3)" :key="idx" class="record-item">
              <catalog-art v-if="products[it.id]" :item="products[it.id]" small/>
              <view class="unknown" v-else><wish-icon name="heart"/></view>
              <view class="record-name"><text>{{ it.name }}</text><text v-if="it.priceLabel">{{ it.priceLabel }}</text></view>
              <text>× {{ it.qty }}</text>
            </view>
            <view v-if="order.items.length>3" class="more-items">还有 {{ order.items.length-3 }} 项，查看全部</view>
          </view>
          <view v-if="order.note" class="note-strip">{{ order.note }}</view>
          <view class="line o-footer">
            <text>心愿 No.{{ order.wishNumber }}</text>
            <view class="o-actions" @click.stop v-if="order.status==='待实现'||order.status==='已接单'">
              <view class="o-action-btn ghost" v-if="order.status==='待实现'" @click="cancelTarget=order">取消</view>
              <view class="o-action-btn" @click="shareText(order)"><wish-icon name="copy"/>复制提醒</view>
            </view>
            <text v-else-if="order.completedAt">兑现于 {{ formatTime(order.completedAt) }}</text>
          </view>
        </view>
      </view>
    </scroll-view>
    <view class="blank" v-else-if="!loadError && ready">
      <wish-icon name="mail" /><text class="blank-title">{{ emptyTitle }}</text>
      <text>{{ emptyDesc }}</text><view class="soft-button" @click="goBack">去挑一份心愿</view>
    </view>
    <view class="blank" v-else-if="!loadError">正在打开信箱…</view>

    <view v-if="detailOrder" class="veil" @click="detailOrder=null">
      <view class="o-detail" @click.stop>
        <view class="line"><text class="panel-title">心愿 No.{{ detailOrder.wishNumber }}</text>
          <view class="round" role="button" aria-label="关闭详情" @click="detailOrder=null"><wish-icon name="close" /></view>
        </view>
        <view class="timeline" v-if="detailOrder.status!=='已取消'">
          <view v-for="(s,i) in steps" :key="s" class="stage" :class="{arrived:i<=steps.indexOf(detailOrder.status)}">
            <view class="pin"><wish-icon :name="statusIcon(s)"/></view>
            <text>{{ s }}</text>
          </view>
        </view>
        <view v-else class="o-status-tag cancelled">这份心愿已取消</view>
        <view v-for="(it,i) in detailOrder.items" :key="i" class="record-item">
          <catalog-art v-if="products[it.id]" :item="products[it.id]" small/>
          <view class="record-name"><text>{{ it.name }}</text><text>{{ it.priceLabel }}</text></view>
          <text>× {{ it.qty }}</text>
        </view>
        <view v-if="detailOrder.note" class="note-strip">{{ detailOrder.note }}</view>
        <view class="timestamp">寄出于 {{ formatTime(detailOrder.createdAt) }}</view>
        <view class="timestamp" v-if="detailOrder.completedAt">兑现于 {{ formatTime(detailOrder.completedAt) }}</view>
      </view>
    </view>

    <view v-if="cancelTarget" class="veil" @click="cancelTarget=null">
      <view class="cancel-sheet" @click.stop>
        <text class="panel-title">取消这份心愿吗？</text>
        <text>取消后会保留在心愿单里。</text>
        <view class="line">
          <view class="soft-button" @click="cancelTarget=null">再想想</view>
          <view class="primary confirm-cancel" @click="cancelOrder(cancelTarget)">{{ cancelling?'取消中…':'确认取消' }}</view>
        </view>
      </view>
    </view>
    <view v-if="toastMsg" class="wish-toast">{{ toastMsg }}</view>
  </view>
</template>

<script>
import { fetchOrders, cancelOrder } from '@/common/api.js';

import items from '@/common/items.js'
import CatalogArt from '@/components/CatalogArt.vue'
import PetalSky from '@/components/PetalSky.vue'
import WishIcon from '@/components/WishIcon.vue'

const products = Object.freeze(Object.fromEntries(items.map(it=>[it.id,it])))
export default {
  components:{ CatalogArt, WishIcon,PetalSky },
  data() {
    return {
      products, quiet:uni.getStorageSync('wish-motion')==='off',
      steps:['待实现','已接单','已完成'],
      orders: [], ready:false, loadError:false, cancelTarget:null,
      activeTab: 'all',
      detailOrder: null,
      toastMsg: '',
      timer: null,
      lastIds: new Set(),
      knownStatuses: new Map(),
      cancelling: false
    };
  },
  computed: {
    tabs() {
      return [
        { key: 'all', name: '全部' },
        { key: '待实现', name: '待实现' },
        { key: '已接单', name: '已接单' },
        { key: '已完成', name: '已完成' },
        { key: '已取消', name: '已取消' }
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
    emptyTitle() {
      if (!this.orders.length) return '还没有下过心愿';
      return '当前分类下没有心愿';
    },
    emptyDesc() {
      if (!this.orders.length) return '去挑一份喜欢的吧 ♡';
      return '换个分类看看吧';
    }
  },
  onUnload() {
    clearInterval(this.timer); clearTimeout(this._toastTimer);
  },
  onPullDownRefresh() {
    this.refresh().finally(() => uni.stopPullDownRefresh());
  },
  onHide() { clearInterval(this.timer) },
  onShow() {
    clearInterval(this.timer);
    this.timer = setInterval(() => this.refresh(true), 8000);
    this.refresh();
  },
  methods: {
    async refresh(quiet = false) {
      const token=this._current={}
      try {
        const list=await fetchOrders()
        if (token!==this._current) return
        this.ready=true
        this.loadError=false
        if (this.cancelTarget && !list.some(o=>o.id===this.cancelTarget.id && o.status==='待实现')) this.cancelTarget=null
        // 状态变化提醒
        list.forEach(o => {
          if (this.lastIds.has(o.id) && this.knownStatuses.get(o.id) && this.knownStatuses.get(o.id) !== o.status) {
            if (o.status === '已接单') this.showToast(`心愿 #${o.wishNumber} 被接收啦`);
            else if (o.status === '已完成') this.showToast(`心愿 #${o.wishNumber} 已完成 ♡`);
          }
        });
        this.orders = list;
        if (this.detailOrder) this.detailOrder = list.find(o => o.id === this.detailOrder.id) || null;
        this.knownStatuses.clear();
        this.lastIds.clear();
        list.forEach(o => this.knownStatuses.set(o.id, o.status));
        list.forEach(o => this.lastIds.add(o.id));
      } catch (e) {
        if (token===this._current) this.loadError=true
      }
    },
    openDetail(order) {
      this.detailOrder = order;
    },
    async cancelOrder(order) {
      if (this.cancelling) return;
      this.cancelling = true;
      try {
        await cancelOrder(order.id);
        this.cancelTarget=null;
        await this.refresh();
        this.showToast('已取消 ♡');
      } catch (e) {
        this.showToast('取消失败');
      } finally {
        this.cancelling = false;
      }
    },
    shareText(order) {
      const itemNames = order.items.map(it => it.name).join('、');
      uni.setClipboardData({
        data: `我刚刚许了个心愿：${itemNames} 💕 记得帮我实现哦～`,
        success: () => this.showToast('已复制，去提醒他吧 ♡'),
        fail: () => this.showToast('复制失败，请稍后再试')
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
    statusIcon(s) { return { '待实现':'mail','已接单':'plane','已完成':'tick','已取消':'close' }[s] || 'heart' },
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
    showToast(msg) {
      this.toastMsg = msg;
      clearTimeout(this._toastTimer);
      this._toastTimer=setTimeout(() => { this.toastMsg = ''; }, 1800);
    }
  }
};
</script>

<style>
.o-header { height:285rpx; flex:none; position:relative; padding:110rpx 36rpx 0 }
.o-back { position:absolute; left:27rpx; top:21rpx; width:68rpx; height:68rpx; background:#fffc; font-size:36rpx }
.o-header .ink-title,.summary { position:relative }
.o-header .ink-title { margin-left:-4rpx }
.summary { color:#794658; margin-top:12rpx; font-size:24rpx }
.o-tabs { display:flex; align-items:center; justify-content:space-between; margin:0 28rpx 12rpx; flex:none }
.o-tab { color:#875668; padding:18rpx; font-size:26rpx; text-align:center; border-radius:48rpx; transition:background .25s }
.o-tab.active { color:#fff; background:#dd577b; font-weight:600 }
.o-list { flex:1; height:0; min-height:0 }
.book-list { padding:12rpx 30rpx 46rpx }
.o-card { border-radius:34rpx; background:#fff; margin-bottom:26rpx; padding:24rpx 28rpx 15rpx; border:1px solid #ffedf0; box-shadow:0 6rpx 24rpx #9939510b; animation:appear .32s ease backwards }
.card-head,.o-footer,.timestamp { color:#946f7f; font-size:22rpx }
.card-head { padding-bottom:18rpx; border-bottom:1px dashed #f2dade }
.o-status-tag,.o-action-btn { display:inline-flex; align-items:center; border-radius:40rpx; padding:10rpx 20rpx; font-size:24rpx; font-weight:600 }
.o-status-tag .wish-icon,.o-action-btn .wish-icon { font-size:30rpx; margin-right:7rpx }
.o-status-tag { animation:pop .44s }
.pending { color:#bd4467; background:#ffecf0 }
.accepted { color:#845292; background:#f4eafa }
.done { color:#30806b; background:#e5f8ef }
.cancelled { color:#877c87; background:#f5f1f4 }
.record-item { display:flex; align-items:center; padding:17rpx 0; color:var(--muted); font-size:25rpx }
.record-item .catalog-art,.unknown { width:98rpx; height:98rpx; border-radius:22rpx; background:var(--blush); flex:none; margin-right:22rpx }
.unknown { display:flex; justify-content:center; align-items:center; color:#df6d89; font-size:45rpx }
.record-name { flex:1; min-width:0; padding-right:10rpx; overflow-wrap:anywhere }
.record-name text { display:block }
.record-name text:first-child { color:var(--ink); font-weight:600; font-size:29rpx; margin-bottom:8rpx }
.note-strip { padding:18rpx 24rpx; margin-bottom:14rpx; color:#8b4a5e; background:#fff6f4; border-radius:4rpx 19rpx 19rpx 4rpx; border-left:5rpx solid #f5bdc1; line-height:1.65; white-space:pre-wrap; overflow-wrap:anywhere }
.more-items,.timestamp { font-size:23rpx; color:var(--muted); margin:18rpx 0 }
.o-footer { border-top:1px dashed #f2dade; padding:14rpx 0 5rpx; min-height:65rpx }
.o-actions { display:flex; align-items:center }
.o-action-btn { color:#bf4065; background:#ffeaf0; padding:16rpx 24rpx }
.o-action-btn.ghost { color:#886c76; background:transparent; font-weight:400; margin-right:10rpx }
.o-detail,.cancel-sheet { background:linear-gradient(180deg,#fff4f5,white 40%); width:87%; max-height:80vh; padding:32rpx; border-radius:40rpx; overflow:auto; animation:bloom .36s ease }
.cancel-sheet > text { margin:20rpx 0 28rpx; display:block }
.cancel-sheet .primary,.cancel-sheet .soft-button { width:48%; padding:0 }
.timeline { display:flex; justify-content:space-between; margin:30rpx 0 }
.stage { display:flex; align-items:center; flex-direction:column; flex:1; color:#a19098; font-size:23rpx; position:relative }
.stage:not(:first-child):before { content:""; position:absolute; top:36rpx; left:-50%; width:100%; height:3rpx; background:#ebe2e6 }
.stage.arrived { color:#c84968; font-weight:600 }
.stage.arrived:before { background:#f69aad }
.pin { z-index:1; display:flex; align-items:center; justify-content:center; border-radius:50%; color:#998896; background:#f6eff2; width:76rpx; height:76rpx; font-size:35rpx; margin:0 0 13rpx }
.arrived .pin { background:#f1698e; color:#fff; animation:pop .48s .18s }
.network-hint { color:#a7425d; padding:18rpx; text-align:center }
</style>
