<template>
  <view class="page-meituan">
    <!-- 顶部 Header（多元素版） -->
    <view class="mt-header">
      <view class="mt-greeting">
        <view class="mt-greeting-left">
          <text class="mt-hi">今天又是想你的一天 ♡</text>
          <view class="mt-logo">
            <text class="mt-logo-emoji">💝</text>
            <text>琪琪许愿铺</text>
          </view>
        </view>
        <view class="mt-header-extra">
          <view class="mt-day-badge">
            <text>第</text>
            <text class="mt-day-badge-num">{{ stats.devDay || 1 }}</text>
            <text>天</text>
          </view>
          <view :class="['mt-cart-btn', 'mt-music-btn']" @click="toggleMusic" hover-class="mt-hover">
            <text :class="['mt-music-icon', { on: musicOn }]">{{ musicOn ? '🎵' : '🔇' }}</text>
          </view>
          <view class="mt-cart-btn" @click="openOrders" hover-class="mt-hover">
            <text style="font-size:30rpx;">💌</text>
            <text class="mt-cart-badge" v-if="pendingOrderCount">{{ pendingOrderCount }}</text>
          </view>
          <view class="mt-cart-btn" @click="openCart" hover-class="mt-hover">
            <text class="mt-cart-icon">🛒</text>
            <text class="mt-cart-badge" v-if="cartCount">{{ cartCount }}</text>
          </view>
        </view>
      </view>

      <!-- 搜索框 -->
      <view class="mt-search">
        <text class="mt-search-icon">🔍</text>
        <input
          class="mt-search-input"
          type="text"
          v-model="searchText"
          @input="onSearchInput"
          :placeholder="placeholderText"
          confirm-type="search"
          @confirm="onSearch"
        />
        <view class="mt-search-clear" v-if="searchText" @click="clearSearch">×</view>
      </view>

      <!-- 热搜：横向滚动（视口裁剪，词条永远不会进入 🔥 区域） -->
      <view class="mt-hotwords" v-if="!searchText">
        <text class="mt-hotwords-icon">🔥</text>
        <view class="mt-hotwords-viewport">
          <view class="mt-hotwords-track">
            <view
              class="mt-hotword"
              v-for="(w,i) in hotWordsDup"
              :key="i"
              @click="quickSearch(w)"
              hover-class="mt-hotword-hover"
            >
              <text class="mt-hotword-text">{{ w }}</text>
            </view>
          </view>
        </view>
      </view>
    </view>

    <!-- Banner 心愿小卡 -->
    <view class="mt-banner-row" v-if="!searchText && orders.length === 0">
      <view class="mt-banner mt-banner-1">
        <text class="mt-banner-title">写下小心愿</text>
        <text class="mt-banner-sub">我会一一帮你实现 ♡</text>
        <text class="mt-banner-emoji">🌸</text>
      </view>
      <view class="mt-banner mt-banner-2">
        <text class="mt-banner-title">已许下 {{ stats.totalWishes }} 个</text>
        <text class="mt-banner-sub">每一份都是浪漫 ♪</text>
        <text class="mt-banner-emoji">💫</text>
      </view>
    </view>

    <!-- 主体：左侧菜单 + 右侧菜品 -->
    <view class="mt-body">
      <!-- 左侧分类（带 emoji + 红点标识） -->
      <scroll-view class="mt-left" scroll-y :show-scrollbar="false">
        <view class="mt-left-inner">
          <view
            v-for="cat in categories"
            :key="cat.id"
            :class="['mt-cat-item', { active: activeId === cat.id }]"
            @click="switchCat(cat.id)"
          >
            <text class="mt-cat-emoji">{{ cat.emoji }}</text>
            <view class="mt-cat-text">{{ cat.name }}</view>
            <view class="mt-cat-count" v-if="cat.count">{{ cat.count }}款</view>
          </view>
        </view>
      </scroll-view>

      <!-- 右侧商品 -->
      <!-- 右侧商品 -->
      <scroll-view
        ref="rightScroll"
        class="mt-right"
        scroll-y
        :scroll-into-view="scrollIntoViewId"
        :scroll-with-animation="true"
        :upper-threshold="50"
        :lower-threshold="50"
        :show-scrollbar="false"
        @scroll="onRightScroll"
      >
        <view class="mt-right-inner">
        <!-- 搜索结果标题（仅搜索时显示） -->
        <view class="mt-search-header" v-if="searchText">
          <text class="mt-search-header-text">✨ 找到 {{ filteredCount }} 个相关心愿</text>
          <text class="mt-search-header-tip">关键词：{{ searchText }}</text>
        </view>

        <!-- 分类块 -->
        <view v-for="cat in visibleCategories" :key="cat.id" :id="'cat-' + cat.id">
          <view class="mt-cat-title">
            <text class="mt-cat-title-emoji">{{ cat.emoji }}</text>
            <text class="mt-cat-title-text">{{ cat.name }}</text>
            <text class="mt-cat-title-sub">{{ cat.subtitle }}</text>
          </view>

          <view v-for="item in itemsByCat[cat.id]" :key="item.id" class="mt-item" @click="onItemTap(item, $event)">
            <view class="mt-item-img">
              <image
                :src="item.image"
                mode="aspectFill"
                :class="{loaded: loadedIds.has(item.id)}"
                style="width:100%;height:100%;border-radius:16rpx;"
                @load="onImgLoad(item.id)"
                @error="onImgError(item.id, $event)"
                v-if="!imgFailed.has(item.id)"
              ></image>
              <view
                class="mt-item-img mt-item-emoji-card"
                :style="{ background: emojiBg(item.emoji) }"
                v-else
              >
                <text class="mt-item-emoji-bg">{{ item.emoji }}</text>
              </view>
              <text class="mt-item-badge" v-if="hotIds.has(item.id)">本周心愿榜</text>
            </view>
            <view class="mt-item-info">
              <view class="mt-item-name-row">
                <text class="mt-item-emoji-inline">{{ item.emoji }}</text>
                <text class="mt-item-name">{{ item.name }}</text>
                <text class="mt-hot-tag" v-if="hotIds.has(item.id)">HOT</text>
              </view>
              <text class="mt-item-price-label">{{ item.priceLabel }}</text>
              <view class="mt-item-bottom">
                <text class="mt-item-sold" v-if="itemStatsLoaded">
                  已许愿 <text class="mt-item-sold-strong">{{ itemSoldMap[item.id] || 0 }}</text> 次
                </text>
                <text class="mt-item-sold mt-item-sold-error" v-else>
                  已许愿 <text class="mt-item-sold-strong">—</text> 次 <text style="font-size:18rpx;opacity:.7">({{ itemStatsError || '加载中' }})</text>
                </text>
                <view class="mt-qty-ctrl" v-if="getQty(item.id) > 0">
                  <view class="mt-qty-btn minus" @click.stop="changeQty(item, -1)">−</view>
                  <text class="mt-qty-num">{{ getQty(item.id) }}</text>
                </view>
                <view class="mt-add-btn" @click.stop="addToCart(item, $event)">
                  <text>+</text>
                </view>
              </view>
            </view>
          </view>

          <view v-if="!itemsByCat[cat.id] || !itemsByCat[cat.id].length" class="mt-empty">
            <text class="mt-empty-emoji">🌱</text>
            <text>这个分类暂时还没有心愿哦</text>
          </view>
        </view>

        <view v-if="searchText && filteredCount === 0" class="mt-empty" style="padding:120rpx 0;">
          <text class="mt-empty-emoji">🍃</text>
          <text>没有找到相关的美味~</text>
          <text style="font-size:22rpx;color:#ccc;margin-top:12rpx;">换个关键词试试吧</text>
        </view>
        </view>
      </scroll-view>
    </view>

    <!-- 底部购物车栏 -->
    <view class="mt-cart-bar">
      <view :class="['mt-cart-bar-icon', { pulse: cartCount > 0 }]" @click="openCart">
        <text class="mt-cart-emoji">🛒</text>
        <view class="mt-cart-bar-badge" v-if="cartCount">{{ cartCount }}</view>
      </view>
      <view class="mt-cart-bar-info" @click="openCart">
        <text class="mt-cart-bar-total" v-if="cartCount">已挑 {{ cartCount }} 份心愿 💕</text>
        <text class="mt-cart-bar-tip" v-else>♡ 还没有选心愿哦</text>
        <text class="mt-cart-bar-tip" v-if="cartCount">一起变得更甜 ♪</text>
      </view>
      <view
        :class="['mt-cart-bar-btn', cartCount ? 'go' : 'disabled']"
        @click="goCheckout"
      >
        <text>{{ cartCount ? '去看看' : '挑一份吧' }}</text>
      </view>
    </view>

    <!-- 心愿单弹层 -->
    <view v-if="cartOpen" class="mt-overlay" @click="cartOpen = false">
      <view class="mt-drawer" @click.stop>
        <view class="mt-drawer-head">
          <view class="mt-drawer-title-wrap">
            <text class="mt-drawer-title">我的心愿单</text>
            <text class="mt-drawer-title-badge" v-if="cartCount">待发送</text>
          </view>
          <view class="mt-drawer-clear" @click="clearCart">
            <text>🗑</text>
            <text>清空</text>
          </view>
        </view>

        <scroll-view class="mt-drawer-list" scroll-y :show-scrollbar="false">
          <view v-if="!cart.length" class="mt-drawer-empty">
            <text class="mt-drawer-empty-emoji">💌</text>
            <text class="mt-drawer-empty-main">心愿单空空如也</text>
            <text class="mt-drawer-empty-sub">挑一份喜欢的吧 ♡</text>
          </view>
          <view v-for="x in cart" :key="x.id" class="mt-drawer-item">
            <view class="mt-drawer-img">
              <image
                :src="x.image"
                mode="aspectFill"
                :class="{loaded: loadedIds.has(x.id)}"
                style="width:100%;height:100%;border-radius:14rpx;"
                @load="onImgLoad(x.id)"
                @error="onImgError(x.id, $event)"
                v-if="!imgFailed.has(x.id)"
              ></image>
              <view
                class="mt-drawer-img mt-item-emoji-card"
                :style="{ background: emojiBg(x.emoji) }"
                v-else
              >
                <text class="mt-item-emoji-bg" style="font-size:60rpx;">{{ x.emoji }}</text>
              </view>
            </view>
            <view class="mt-drawer-info">
              <text class="mt-drawer-name">{{ x.emoji }} {{ x.name }}</text>
              <text class="mt-drawer-price">{{ x.priceLabel }}</text>
            </view>
            <view class="mt-qty-ctrl drawer">
              <view class="mt-qty-btn minus" @click="changeQty(x, -1)">−</view>
              <text class="mt-qty-num">{{ x.qty }}</text>
              <view class="mt-add-btn small" @click="addToCart(x, $event)">+</view>
            </view>
          </view>
        </scroll-view>

        <view class="mt-drawer-foot" v-if="cart.length">
          <label class="mt-note">
            <view class="mt-note-label">
              <text class="mt-note-label-emoji">💝</text>
              <text>想说的话（最多 50 字）</text>
            </view>
            <view class="mt-note-textarea-wrap">
              <textarea
                v-model="note"
                placeholder="想说点什么都可以…"
                maxlength="50"
              />
              <text class="mt-note-count">{{ note.length }}/50</text>
            </view>
          </label>
          <view class="mt-checkout-row">
            <view class="mt-co-info">
              <text class="mt-co-sub">共 {{ cartCount }} 个小心愿</text>
              <text class="mt-co-total"><text class="mt-co-total-strong">{{ cartCount }}</text> 件待兑现</text>
            </view>
            <view class="mt-checkout-btn" @click="submitWish">
              <text class="mt-checkout-btn-emoji">💌</text>
              <text>提交心愿</text>
            </view>
          </view>
        </view>
      </view>
    </view>

    <!-- 提交成功提示 -->
    <view v-if="sentOpen" class="mt-sent-modal" @click="sentOpen = false">
      <view class="mt-sent">
        <view class="mt-particles">
          <text
            class="mt-particle"
            v-for="(p, i) in particles"
            :key="i"
            :style="{ '--px': p.x + 'rpx', '--py': p.y + 'rpx', '--pr': p.r + 'deg', 'animation-delay': (i * 0.07) + 's' }"
          >💕</text>
        </view>
        <text class="mt-sent-emoji">💌</text>
        <text class="mt-sent-title">心愿已送达 ♡</text>
        <text class="mt-sent-desc">我会记得你的每一个小心愿</text>
        <text class="mt-sent-tip">（轻轻点击关闭）</text>
      </view>
    </view>

    <!-- Toast -->
    <view v-if="toastMsg" class="mt-toast">
      <text>{{ toastMsg }}</text>
    </view>

    <!-- 飞入购物车的心 -->
    <text
      v-for="fly in flyingHearts"
      :key="fly.id"
      class="mt-fly-heart"
      :style="{ left: fly.startX + 'px', top: fly.startY + 'px', '--fly-x': fly.dx + 'px', '--fly-y': fly.dy + 'px' }"
    >💕</text>
  </view>
</template>

<script>
import items from '@/common/items.js';
import { fetchOrders, createOrder, fetchStats, fetchItemStats } from '@/common/api.js';

export default {
  data() {
    return {
      items: items,
      categories: [
        { id: 'food', name: '美食', emoji: '🍲', subtitle: '想把味道都分享给你', count: 0 },
        { id: 'dessert', name: '甜品', emoji: '🍰', subtitle: '一份刚刚好的甜', count: 0 },
        { id: 'fruit', name: '水果', emoji: '🍓', subtitle: '新鲜水灵灵的小心甜', count: 0 },
        { id: 'snack', name: '小零食', emoji: '🍿', subtitle: '赵一鸣同款快乐', count: 0 },
        { id: 'drink', name: '饮料', emoji: '🧋', subtitle: '奶茶汽水果汁都安排', count: 0 },
        { id: 'date', name: '约会', emoji: '🎡', subtitle: '出去玩也要牵着你', count: 0 },
        { id: 'trip', name: '出游', emoji: '🚄', subtitle: '世界那么大带你去', count: 0 },
        { id: 'beauty', name: '美妆', emoji: '💄', subtitle: '把你宠得漂漂亮亮', count: 0 },
        { id: 'voucher', name: '兑换券', emoji: '🎫', subtitle: '撒娇耍赖都好使', count: 0 },
        { id: 'company', name: '陪伴', emoji: '🌅', subtitle: '一起做喜欢的事', count: 0 },
        { id: 'love', name: '宠爱', emoji: '💐', subtitle: '想把最好的都给你', count: 0 }
      ],
      activeId: 'food',
      cart: [],
      note: '',
      cartOpen: false,
      sentOpen: false,
      toastMsg: '',
      orders: [],
      knownId: 0,
      timer: null,
      imgFailed: new Set(),
      loadedIds: new Set(),
      musicOn: true,
      bgm: null,
      particles: [
        { x: -140, y: -180, r: -30 },
        { x: 140, y: -180, r: 30 },
        { x: -200, y: -80, r: -50 },
        { x: 200, y: -80, r: 50 },
        { x: -120, y: 170, r: -20 },
        { x: 120, y: 170, r: 20 },
        { x: 0, y: -220, r: 0 },
        { x: 180, y: 60, r: 60 }
      ],
      searchText: '',
      placeholderText: '想吃啥？搜一搜~',
      placeholders: [
        '想吃啥？搜一搜~',
        '奶茶？辣条？车厘子？',
        '今晚想和你一起吃~',
        '亲一口糖醋排骨吧 ♡',
        '戒不掉你的甜'
      ],
      placeholderIdx: 0,
      placeholderTimer: null,
      hotWords: ['草莓大福', '瑞幸生椰拿铁', '辣条', '车厘子', '炸鸡', '麻辣烫', '芒果', '麻辣小龙虾', '口红', '游乐园', '万能道歉券', '冰糖葫芦', '蓝莓', '高铁短途旅行'],
      hotWordsDup: [],   // 热搜词复制一份用于无缝循环滚动
      scrollIntoViewId: '',          // 点击左菜单时设置，scroll-view 滚动到这个 id
      scrollTopForAnchor: 0,         // 兜底：手动设置 scroll-top
      itemSoldMap: {},            // 真实数据库统计：每个菜品被许愿的次数
      itemStatsLoaded: false,      // item-stats 接口是否成功加载
      itemStatsError: '',         // 加载失败时的错误信息
      stats: { devDay: 1, totalWishes: 0 },
      flyingHearts: [],
      _flyId: 0,
      _catOffsets: {},    // 每个分类块距离顶部的 offset（用于联动）
      _scrollLock: false, // 防止 activeId 改变触发的滚动回弹
      _scrollLockTimer: null
    };
  },
  computed: {
    itemsByCat() {
      const map = {};
      this.categories.forEach(c => (map[c.id] = []));
      let list = this.items;
      if (this.searchText) {
        const kw = this.searchText.toLowerCase();
        list = list.filter(it =>
          it.name.toLowerCase().includes(kw) ||
          it.category.toLowerCase().includes(kw) ||
          (it.priceLabel && it.priceLabel.toLowerCase().includes(kw))
        );
      }
      list.forEach(it => {
        const key = this.mapCategory(it.category);
        if (map[key]) map[key].push(it);
      });
      this.categories.forEach(c => (c.count = (map[c.id] || []).length));
      return map;
    },
    visibleCategories() {
      if (this.searchText) {
        return this.categories.filter(c => (this.itemsByCat[c.id] || []).length);
      }
      return this.categories;
    },
    filteredCount() {
      // 与搜索结果列表同源：统计所有"含匹配项的分类"下的物品总数，
      // 不能只数 activeId 分类（搜索时高亮分类可能不含结果，会导致有结果却显示 0）
      return this.visibleCategories.reduce(
        (sum, c) => sum + ((this.itemsByCat[c.id] && this.itemsByCat[c.id].length) || 0),
        0
      );
    },
    cartCount() {
      return this.cart.reduce((s, x) => s + x.qty, 0);
    },
    pendingOrderCount() {
      return this.orders.filter(o => o.status === '待实现' || o.status === '已接单').length;
    },
    // 本周心愿榜：每个大类中本周许愿次数最多的商品（并列一起标；本周无人许愿的大类不标）
    hotIds() {
      const ids = new Set();
      if (!this.itemStatsLoaded) return ids;
      const byCat = {};
      for (const it of this.items) {
        const key = this.mapCategory(it.category);
        (byCat[key] = byCat[key] || []).push({ id: it.id, sold: this.itemSoldMap[it.id] || 0 });
      }
      for (const key of Object.keys(byCat)) {
        const list = byCat[key];
        if (!list.length) continue;
        const maxSold = Math.max(...list.map(x => x.sold));
        if (maxSold <= 0) continue;
        for (const x of list) {
          if (x.sold === maxSold) ids.add(x.id);
        }
      }
      return ids;
    }
  },
  onLoad() {
    this.hotWordsDup = this.hotWords.concat(this.hotWords); // 无缝循环
    // 背景音乐：App/小程序端无自动播放限制，打开即播；
    // H5 浏览器禁止"无交互自动出声"，延迟到首次触摸/点击页面时再创建播放（见 unlockBgm）
    // #ifndef H5
    this.initBgm();
    // #endif
    // #ifdef H5
    this._bgmHandler = (e) => this.unlockBgm(e);
    ['touchstart', 'touchend', 'click', 'keydown'].forEach(e => {
      document.addEventListener(e, this._bgmHandler, true);
    });
    // #endif
    this.refreshOrders(false);
    this.refreshStats();
    this.refreshItemStats();
    this.timer = setInterval(() => {
      this.refreshOrders(true);
      this.refreshStats(true);
      this.refreshItemStats();
    }, 15000);
    this.placeholderTimer = setInterval(() => {
      this.placeholderIdx = (this.placeholderIdx + 1) % this.placeholders.length;
      this.placeholderText = this.placeholders[this.placeholderIdx];
    }, 3500);
    // 测量分类块 offsetTop（右侧滚动联动用）
    // 图片异步加载，可能改变高度。多次重测保证 onRightScroll 联动准确
    this.$nextTick(() => {
      setTimeout(() => this.measureOffsets(), 200);
      setTimeout(() => this.measureOffsets(), 800);
      setTimeout(() => this.measureOffsets(), 2000);
    });
  },
  onUnload() {
    if (this.timer) clearInterval(this.timer);
    if (this.placeholderTimer) clearInterval(this.placeholderTimer);
    if (this.bgm) { try { this.bgm.destroy(); } catch (e) {} this.bgm = null; }
    // #ifdef H5
    if (this._bgmHandler) {
      ['touchstart', 'touchend', 'click', 'keydown'].forEach(e => {
        document.removeEventListener(e, this._bgmHandler, true);
      });
      this._bgmHandler = null;
    }
    // #endif
  },
  methods: {
    mapCategory(c) {
      if (c === '美食') return 'food';
      if (c === '甜品') return 'dessert';
      if (c === '水果') return 'fruit';
      if (c === '小零食') return 'snack';
      if (c === '饮料') return 'drink';
      if (c === '约会') return 'date';
      if (c === '出游') return 'trip';
      if (c === '美妆') return 'beauty';
      if (c === '兑换券') return 'voucher';
      if (c === '陪伴') return 'company';
      if (c === '宠爱') return 'love';
      return 'food';
    },
    onImgError(id) {
      this.imgFailed.add(id);
    },
    onImgLoad(id) {
      this.loadedIds.add(id);
    },
    // ===== 甜甜 BGM =====
    initBgm() {
      if (this.bgm) { this.tryPlayBgm(); return; }
      try {
        const bgm = uni.createInnerAudioContext();
        bgm.src = '/static/audio/bgm.wav';
        bgm.loop = true;
        bgm.volume = 0.4;
        bgm.autoplay = false;
        bgm.onError(() => { /* 静默：播放失败不影响使用 */ });
        this.bgm = bgm;
        this.tryPlayBgm();
      } catch (e) { /* 老版本兼容 */ }
    },
    tryPlayBgm() {
      if (this.musicOn && this.bgm) {
        try {
          const p = this.bgm.play();
          // H5 下 play() 可能返回 Promise；被自动播放策略拒绝时会 reject，静默吞掉
          if (p && typeof p.catch === 'function') p.catch(() => {});
        } catch (e) {}
      }
    },
    // H5：首次用户交互（触摸/点击/按键）时解锁并播放，成功后移除监听
    unlockBgm(e) {
      // 点的是音乐按钮本身：交给 toggleMusic 处理，避免"刚解锁又被关掉"
      if (e && e.target && e.target.closest && e.target.closest('.mt-music-btn')) return;
      if (this.musicOn) {
        if (!this.bgm) this.initBgm();
        else this.tryPlayBgm();
      }
      this.removeBgmListener();
    },
    removeBgmListener() {
      // #ifdef H5
      if (this._bgmHandler) {
        ['touchstart', 'touchend', 'click', 'keydown'].forEach(e => {
          document.removeEventListener(e, this._bgmHandler, true);
        });
        this._bgmHandler = null;
      }
      // #endif
    },
    toggleMusic() {
      // 播放器还没创建（H5 刷新后首次点）：直接创建并播放，符合"想要声音"的意图
      if (!this.bgm) {
        this.musicOn = true;
        this.initBgm();
        this.removeBgmListener();
        uni.showToast({ title: '音乐开启 ♪', icon: 'none', duration: 1200 });
        return;
      }
      this.musicOn = !this.musicOn;
      if (this.musicOn) {
        try { const p = this.bgm.play(); if (p && typeof p.catch === 'function') p.catch(() => {}); } catch (e) {}
      } else {
        try { this.bgm.pause(); } catch (e) {}
      }
      uni.showToast({
        title: this.musicOn ? '音乐开启 ♪' : '音乐已关',
        icon: 'none',
        duration: 1200
      });
    },
    emojiBg(emoji) {
      const palette = {
        '🍢': '#FFEAE3', '🍗': '#FFF3E0', '🍲': '#FDE8E0', '🌶️': '#FFE5E0',
        '🥘': '#FFECDB', '🍜': '#FFE5DA', '🍕': '#FFECD5', '🍔': '#FFF0E0',
        '🍱': '#FFF2DC', '🥣': '#FFEBD8', '🥟': '#FFE5D5', '🍣': '#FFE4CC',
        '🥩': '#FFE0C8', '🍝': '#FFECD5', '🥗': '#E8F5E9', '🍰': '#FFF0F5',
        '🧋': '#FFF5EE', '🍦': '#FFF8F0', '🧁': '#FFF0F8', '🍮': '#FFF8E0',
        '🍡': '#FFF0F0', '🍪': '#FFF5E6', '🥄': '#FFF8E8', '🥛': '#F5F8FF',
        '🍓': '#FFE8F0', '🥭': '#FFF0D0', '🍒': '#FFEEF0', '🍉': '#E8FFF0',
        '🥝': '#F5FFE8', '🍇': '#F5EEFF', '🍋': '#FFFFF0', '🐉': '#FFE8EE',
        '🍿': '#FFF5E0', '🥔': '#FFF0DC', '🦑': '#F0F8FF',
        '🦆': '#FFF0E8', '🌊': '#EEF5FF', '🧀': '#FFFBE0', '🦐': '#FFF0E8',
        '🐔': '#FFE0C8', '🥜': '#FFF5E0', '🍭': '#FFF0F5',
        '🍫': '#F5E8E0', '🍊': '#FFF5E0', '🍵': '#F0F8E8',
        '🥤': '#EEF8FF', '☕': '#F5EDE0', '💚': '#F0FFF5', '💧': '#F0F8FF',
        '🧊': '#EEF0FF', '🍺': '#FFF8E0', '🎮': '#F0E8FF', '🎬': '#1A1A2E',
        '🌅': '#FFD580', '🍳': '#FFF0D0', '🚴': '#E8F0FF', '📖': '#F8F0E0',
        '🛍️': '#FFF0E8', '🛏️': '#E0EFFF', '💆': '#FFE8F0', '💐': '#FFF0F8',
        '💌': '#FFF5F0', '🎵': '#F0EEFF', '📸': '#FFF8E8', '✨': '#FFFDE0',
        '🤍': '#F8F8F8',
        // —— 新增商品 emoji 底色 ——
        '🦞': '#FFE0D0', '🥓': '#FFE8DC', '🐟': '#E0F0FF', '🌯': '#FFF0D8',
        '🥙': '#FFF0E0', '🍚': '#FFF8E8',
        '🥞': '#FFF5E0', '🍨': '#F0F8FF', '🍩': '#FFF0E8', '🎂': '#FFF0F5',
        '🫐': '#E8EEFF', '🍌': '#FFFBE0', '🥥': '#F5FFF0', '🍈': '#F0FFF0',
        '🍘': '#FFF5E8', '🍬': '#FFF0F8', '🥒': '#E8FFF0', '🌻': '#FFFDE0',
        '🐤': '#FFF8E0', '🦀': '#FFE8E0',
        '🌴': '#F0FFF5', '🍼': '#F5F8FF', '🍑': '#FFE8F0', '🍯': '#FFF8E0',
        '💇': '#FFE8F0', '☂️': '#E8F0FF', '🥐': '#FFF5E0', '💅': '#FFE8F5',
        '🌙': '#E8EEFF', '💬': '#E8F5FF',
        '🎁': '#FFF0F0', '🧸': '#FFF0E8', '🧤': '#F0F0FF', '📿': '#FFF5E0',
        '🧧': '#FFE8E8', '🌹': '#FFF0F2',
        '💄': '#FFE0EC', '🌸': '#FFF0F5', '🧖': '#F0E8FF', '🤲': '#FFE8F0',
        '🎀': '#FFF0F5', '👗': '#F5E8FF', '🎨': '#FFF8E0', '🧴': '#E8FFF8',
        '💝': '#FFE8F0',
        '🎢': '#E8F0FF', '🎡': '#E8F5FF', '🎰': '#F0E8FF', '🌇': '#FFF0E0',
        '🧺': '#FFF5E0', '🏮': '#FFE8E0', '🦒': '#FFF8E0', '🌄': '#FFE8D8',
        '💍': '#FFF8E0',
        '🥺': '#FFF5F0', '🤗': '#FFE8F0', '🤐': '#F0F0F5', '🧹': '#F0FFF0',
        '🛒': '#FFF0E8', '📚': '#F8F0E8', '🎟️': '#FFF0F0', '⏰': '#F0F5FF',
        '🍽️': '#FFF5EA',
        '🏡': '#F0FFF0', '⛄': '#F0F8FF', '🏖️': '#E8F8FF', '⛺': '#F5FFF0',
        '🚄': '#E8F0FF', '♨️': '#FFF0E8', '🎤': '#F0E8FF', '🚗': '#E8F0FF',
        '🎫': '#FFF0F5'
      };
      return palette[emoji] || '#FFE8F0';
    },
    switchCat(id) {
      if (!id) return;
      this.activeId = id;
      // 用 scroll-view 原生的 scroll-into-view 属性（最可靠，uniapp 直接按 id 滚）
      // id 必须以字母开头，前面拼一个 'cat-' 前缀转为合法 id
      // 先置空再赋值，避免连续点同一个分类不滚动
      this.scrollIntoViewId = '';
      this.$nextTick(() => {
        this.scrollIntoViewId = 'cat-' + id;
      });
      // 锁定滚动联动，避免跳过去后又被 onRightScroll 覆盖
      this._scrollLock = true;
      if (this._scrollLockTimer) clearTimeout(this._scrollLockTimer);
      this._scrollLockTimer = setTimeout(() => { this._scrollLock = false; }, 800);
    },
    _scrollToCategory(id) {
      // 方法1：用 selectorQuery 精确计算偏移量（最可靠）
      const query = uni.createSelectorQuery().in(this);
      query.select('#cat-' + id).boundingClientRect();
      query.select('.mt-right').boundingClientRect();
      query.exec(res => {
        if (res && res[0] && res[1] && res[0].top !== undefined) {
          // 目标位置：目标分类距离 scroll-view 顶部的距离
          const offset = res[0].top - res[1].top;
          this._applyScrollTop(offset);
        } else {
          // 兜底：直接给一个较大偏移让 scroll-view 滚动
          this._applyScrollTop(9999);
        }
      });
    },
    _applyScrollTop(top) {
      // uni-app H5 上设置 :scroll-top 不会重复触发，相同值不会重滚
      // 用累加偏移技巧：增加一点点再设回去，uni-app 会认为变化了
      this.scrollTopForAnchor = top + 1;
      this.$nextTick(() => {
        this.scrollTopForAnchor = top;
      });
    },
    onRightScroll(e) {
      // 滚动联动：根据 scrollTop 判断当前显示的分类
      if (this._scrollLock || this.searchText) return;
      const top = e.detail.scrollTop;
      // 从 _catOffsets 里找：第一个 offsetTop > top+100 的分类之前的那个
      const cats = this.visibleCategories;
      let cur = cats[0] ? cats[0].id : '';
      for (const c of cats) {
        const off = this._catOffsets[c.id];
        if (off !== undefined && off <= top + 100) {
          cur = c.id;
        } else {
          break;
        }
      }
      if (cur && cur !== this.activeId) {
        this.activeId = cur;
      }
    },
    measureOffsets() {
      // 每个 cat 块距"当前 scroll-view 顶部"的像素偏移（与 scrollTop 同坐标系）
      // 用 rect.top(视口) - scrollRect.top(视口) + 当前 scrollTop = cat 块在 scroll-view 内容里的偏移
      const query = uni.createSelectorQuery().in(this);
      query.select('.mt-right').boundingClientRect();
      query.select('.mt-right').scrollOffset();  // scrollTop 在 .scrollOffset 里
      this.visibleCategories.forEach(c => {
        query.select('#cat-' + c.id).boundingClientRect();
      });
      query.exec(res => {
        if (!res || !res[0] || !res[1]) return;
        const scrollRect = res[0];                // .mt-right 的 boundingClientRect
        const scrollOff  = res[1].scrollTop || 0;  // 当前 scrollTop
        const map = {};
        this.visibleCategories.forEach((c, i) => {
          const rect = res[i + 2];
          if (rect && scrollRect) {
            // cat 在 scroll 内容里的绝对偏移 = (cat.top - scrollRect.top) + scrollTop
            map[c.id] = (rect.top - scrollRect.top) + scrollOff;
          }
        });
        this._catOffsets = map;
      });
    },
    onSearchInput(e) {
      this.searchText = e.detail.value;
    },
    onSearch(e) {
      this.searchText = e.detail.value || this.searchText;
    },
    clearSearch() {
      this.searchText = '';
    },
    quickSearch(w) {
      this.searchText = w;
    },
    getQty(id) {
      const x = this.cart.find(i => i.id === id);
      return x ? x.qty : 0;
    },
    addToCart(item, ev) {
      const hit = this.cart.find(x => x.id === item.id);
      if (hit) hit.qty++;
      else this.cart.push({ ...item, qty: 1 });
      this.showToast(`💕 已加入心愿单`);
      // 飞入动画
      if (ev && ev.touches && ev.touches[0]) {
        try {
          const t = ev.touches[0];
          // #ifdef MP-WEIXIN
          const win = uni.getSystemInfoSync();
          const cartX = 80;
          const cartY = win.windowHeight - 50;
          const dx = cartX - t.clientX;
          const dy = cartY - t.clientY;
          const id = ++this._flyId;
          this.flyingHearts.push({ id, startX: t.clientX, startY: t.clientY, dx, dy });
          setTimeout(() => {
            this.flyingHearts = this.flyingHearts.filter(f => f.id !== id);
          }, 800);
          // #endif
        } catch (e) {}
      }
    },
    changeQty(x, n) {
      x.qty += n;
      if (x.qty <= 0) this.cart = this.cart.filter(i => i.id !== x.id);
    },
    clearCart() {
      this.cart = [];
      this.showToast('心愿单已清空 ♡');
    },
    openCart() {
      this.cartOpen = true;
    },
    openOrders() {
      uni.navigateTo({ url: '/pages/orders/orders' });
    },
    goCheckout() {
      if (this.cartCount === 0) {
        this.showToast('先挑一份吧 ♪');
        return;
      }
      this.cartOpen = true;
    },
    onItemTap(item, ev) {
      // 留空：可在此跳详情页
    },
    async submitWish() {
      if (!this.cart.length) return;
      const payload = {
        items: this.cart.map(({ id, name, priceLabel, emoji, qty }) => ({ id, name, priceLabel, emoji, qty })),
        note: this.note
      };
      try {
        const order = await createOrder(payload);
        this.orders.unshift(order);
        this.cart = [];
        this.note = '';
        this.cartOpen = false;
        this.knownId = order.id;
        this.sentOpen = true;
        // 立刻刷新 stats（心愿数+1）和 item-stats（每个菜品次数+1）
        this.refreshStats();
        this.refreshItemStats();
        setTimeout(() => { this.sentOpen = false; }, 3800);
      } catch (e) {
        this.showToast('提交失败：' + e.message);
      }
    },
    async refreshOrders(quiet = true) {
      try {
        const list = await fetchOrders();
        this.orders = list;
      } catch (e) { /* 静默 */ }
    },
    async refreshStats(quiet = true) {
      try {
        const s = await fetchStats();
        this.stats = s;
      } catch (e) { /* 静默 */ }
    },
    async refreshItemStats(silent = false) {
      try {
        const map = await fetchItemStats();
        this.itemSoldMap = map || {};
        this.itemStatsLoaded = true;
        this.itemStatsError = '';
      } catch (e) {
        this.itemStatsLoaded = false;
        this.itemStatsError = (e && (e.errMsg || e.message)) || '加载失败';
        // 只有从"成功"变"失败"时才提示，避免每次轮询都弹 toast
        if (!silent && !this._itemStatsEverOk) {
          uni.showToast({ title: '菜品热度加载失败', icon: 'none' });
        }
      }
    },
    showToast(msg) {
      this.toastMsg = msg;
      setTimeout(() => { this.toastMsg = ''; }, 1800);
    }
  }
};
</script>

<style>
@import '@/common/mt-style.css';
  .mt-item-emoji-card {
    border-radius: 16rpx;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #FFE8F0;
  }
  .mt-item-emoji-bg {
    font-size: 96rpx;
    line-height: 1;
  }
</style>
