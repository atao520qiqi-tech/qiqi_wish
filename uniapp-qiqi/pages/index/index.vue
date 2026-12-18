<template>
  <view :class="['wish-page', 'shop', { quiet, 'is-away': away }]">
    <view class="mt-header">
      <petal-sky />
      <view class="hero-copy">
        <view class="hero-caption"><text class="flourish"/>今天也在想你<text class="flourish"/></view>
        <view class="ink-title">琪琪许愿铺<wish-icon name="script" /></view>
        <view class="days" v-if="stats.devDay">第 {{ stats.devDay }} 天<text class="dot">·</text>已许下 {{ stats.totalWishes || 0 }} 个心愿</view>
        <view class="days" v-else>把小小的喜欢，写给我吧</view>
      </view>
      <view class="bunny" role="button" aria-label="听听小兔说什么" @click="bunnyNote">
        <view v-if="bunnyStars && !quiet" :key="bunnyStars" class="rabbit-kiss" aria-hidden="true">
          <wish-icon v-for="n in 5" :key="n" name="heart" solid />
        </view>
      </view>
    </view>
    <view class="tools">
      <view class="search" :class="{ focused: searching }">
        <wish-icon name="search" />
        <input class="mt-search-input" v-model="searchText" placeholder="搜一搜，今天想要什么？" confirm-type="search"
          @focus="searching = true" @blur="searching = false" @confirm="finishSearch" />
        <view v-if="searchText" class="mt-search-clear" role="button" aria-label="清空搜索" @click="clearSearch"><wish-icon name="close" /></view>
      </view>
      <view :class="['round','effects',{ lit: !quiet }]" role="button" aria-label="切换动效" :aria-pressed="!quiet" @click="toggleEffects">
        <wish-icon name="stars" />
      </view>
      <view class="round mt-music-btn" :class="{ lit: musicOn }" role="button" aria-label="切换音乐" :aria-pressed="musicOn" @click="toggleMusic">
        <wish-icon name="music" />
        <view v-if="musicOn" class="equalizer"><text/><text/><text/></view>
      </view>
    </view>

    <scroll-view v-if="!query" class="categories" scroll-x :show-scrollbar="false" :scroll-into-view="anchor" :scroll-with-animation="!quiet">
      <view class="rail">
        <view v-for="c in categories" :id="'tab-'+c.id" :key="c.id" class="category" :class="{ chosen: activeId === c.id }"
          role="button" :aria-pressed="activeId === c.id" @click="switchCat(c.id)">
          <wish-icon v-if="c.id === 'saved'" name="heart" :solid="activeId === c.id" />
          <wish-icon v-if="c.id === 'dates'" name="stars" solid />{{ c.name }}
        </view>
      </view>
    </scroll-view>
    <view v-else class="results"><text>找到 {{ filtered.length }} 个心愿</text><text @click="clearSearch">返回全部</text></view>

    <scroll-view class="shelf" scroll-y :show-scrollbar="false" :key="section" @scroll="checkShelf">
      <view v-if="section === 'dates'" class="date-strip">
        <view class="date-places">
          <view v-for="place in places" :key="place" class="place" :class="{ selected:place===outing }"
            role="button" :aria-pressed="place===outing" @click="outing=place">{{ place }}</view>
        </view>
        <view class="date-draw" role="button" @click="surprise"><wish-icon name="stars" solid />抽一签</view>
      </view>
      <view v-if="filtered.length" class="catalog">
        <view v-for="(item,i) in shown" :key="item.id" class="mt-item"
          :style="{animationDelay: Math.min(i,5)*38+'ms'}" @click="inspect(item)">
          <view class="picture">
            <catalog-art :item="item" />
            <view class="favorite" role="button" :aria-label="saved.includes(item.id) ? '取消收藏' : '收藏'"
              :class="{ liked:saved.includes(item.id) }" @click.stop="favorite(item)">
              <wish-icon name="heart" :solid="saved.includes(item.id)" />
              <view v-if="sparkId===item.id" class="heart-dust" aria-hidden="true"/>
            </view>
            <view v-if="hotIds.has(item.id)" class="popular"><wish-icon name="stars" solid />心愿榜</view>
          </view>
          <view class="item-body">
            <text class="item-name">{{ item.name }}</text>
            <text class="item-phrase">{{ item.priceLabel }}</text>
            <view class="item-foot">
              <text class="sold" v-if="!counts[item.id]">{{ itemSoldMap[item.id] ? '已许愿 '+itemSoldMap[item.id]+' 次' : item.category }}</text>
              <view class="stepper">
                <view v-if="counts[item.id]" class="minus" role="button" aria-label="减少一份" @click.stop="remove(item)"><wish-icon name="minus"/></view>
                <text v-if="counts[item.id]" class="mt-qty-num">{{ counts[item.id] }}</text>
                <view :id="'add-'+item.id" class="mt-add-btn" role="button" aria-label="加入心愿篮" @click.stop="add(item)"><wish-icon name="plus"/></view>
              </view>
            </view>
          </view>
        </view>
      </view>
      <view v-else class="blank">
        <wish-icon :name="query?'search':'heart'" />
        <text class="blank-title">{{ query ? '没有找到这个心愿' : '把喜欢的留在这里' }}</text>
        <text>{{ query ? '换个词，或去看看其他小心愿' : '轻触图片上的爱心，随时回来找它' }}</text>
        <view class="soft-button" @click="clearSearch">去逛逛</view>
      </view>
    </scroll-view>

    <view class="dock">
      <view class="dock-tab records" @click="openOrders" role="button">
        <wish-icon name="mail" /><text>心愿单</text><text v-if="pendingOrderCount" class="bubble">{{ pendingOrderCount }}</text>
      </view>
      <view class="dock-tab basket" @click="cartOpen = true" role="button">
        <wish-icon name="bag" :key="cartCount" /><text>心愿篮</text><text v-if="cartCount" class="bubble">{{ cartCount }}</text>
      </view>
      <view class="primary mt-cart-bar-btn" role="button" @click="cartCount ? cartOpen = true : surprise()">
        <wish-icon :name="cartCount?'plane':'shuffle'" />{{ cartCount ? '去许愿 · '+cartCount : section==='dates' ? '抽一张约会签' : '帮我挑一个' }}
      </view>
    </view>

    <view class="veil" v-if="preview" @click="preview=null">
      <view class="peek" :class="{ invitation:preview.tip }" @click.stop>
        <view class="peek-photo" :key="preview.id">
          <catalog-art :item="preview" />
          <view v-if="preview.tip" class="rays" aria-hidden="true">
            <view v-for="n in 9" :key="n" :style="{ transform:'rotate('+(40*n)+'deg)' }"><wish-icon name="stars" solid/></view>
          </view>
          <text v-if="preview.tile" class="illustration-note">商品示意图</text>
          <view class="round close" role="button" aria-label="关闭" @click="preview=null"><wish-icon name="close"/></view>
        </view>
        <view class="peek-copy">
          <view class="line">
            <text class="panel-title">{{ preview.name }}</text>
            <view class="round preview-fav" :class="{ liked:saved.includes(preview.id) }" @click="favorite(preview)" aria-label="收藏心愿" role="button">
              <wish-icon name="heart" :solid="saved.includes(preview.id)"/>
              <view v-if="sparkId===preview.id" class="heart-dust" aria-hidden="true"/>
            </view>
          </view>
          <text v-if="preview.tip" class="play-tip">{{ preview.tip }}</text>
          <text v-else>{{ preview.priceLabel }}</text>
          <view class="line actions">
            <view class="soft-button" role="button" @click="surprise">{{ section==='dates' ? '换一签' : '换一个' }}</view>
            <view class="primary" @click="add(preview); preview=null"><wish-icon name="bag"/>加入心愿篮</view>
          </view>
        </view>
      </view>
    </view>

    <view class="veil sheet-veil" v-if="cartOpen" @click="closeCart">
      <view class="mt-drawer" @click.stop>
        <view class="handle" />
        <view class="line drawer-title">
          <text class="panel-title">心愿篮</text>
          <text class="clear" v-if="cartCount" @click="clearCart">清空</text>
          <view class="round" role="button" aria-label="关闭心愿篮" @click="closeCart"><wish-icon name="close"/></view>
        </view>
        <scroll-view scroll-y class="draft" v-if="cartCount">
          <view class="line draft-row" v-for="x in cart" :key="x.id">
            <catalog-art :item="x" small/>
            <view class="draft-copy"><text>{{ x.name }}</text><text>{{ x.priceLabel }}</text></view>
            <view class="stepper">
              <view class="minus" role="button" aria-label="减少一份" @click="remove(x)"><wish-icon name="minus" /></view>
              <text class="mt-qty-num">{{ x.qty }}</text>
              <view class="mt-add-btn" role="button" aria-label="再加一份" @click="add(x,$event)"><wish-icon name="plus" /></view>
            </view>
          </view>
        </scroll-view>
        <view class="blank" v-else>
          <wish-icon name="bag" /><text class="blank-title">还没放进小心愿</text>
          <view class="soft-button" @click="closeCart">去挑一份</view>
        </view>
        <view v-if="cartCount" class="drawer-base">
          <view class="postcard">
            <view class="line"><text>给你的悄悄话</text><text>{{ note.length }}/50</text></view>
            <textarea v-model="note" :disabled="submitting" maxlength="50" placeholder="今天想和你一起…" />
          </view>
          <view class="primary mt-checkout-btn" role="button" @click="submitWish">
            <wish-icon name="plane"/>{{ submitting ? '正在寄出…' : '寄出心愿 · '+cartCount+' 份' }}
          </view>
        </view>
      </view>
    </view>

    <view v-if="sentOpen" class="mt-sent-modal veil" @click="sentOpen=false">
      <view class="celebration">
        <view class="firework">
          <view v-for="n in 14" :key="n" :style="{transform:'rotate('+n*360/14+'deg)'}">
            <wish-icon :name="n%2?'heart':'stars'" solid />
          </view>
        </view>
        <view class="envelope"><view class="letter"><wish-icon name="heart" solid /></view><view class="fold"/></view>
        <text class="ink-title">心愿已寄出</text>
        <text v-if="sentNumber">第 {{ sentNumber }} 号心愿，等他来签收</text>
        <text v-else>等他来签收</text>
        <view class="soft-button">收好回执</view>
      </view>
    </view>
    <view v-for="fly in flights" :key="fly.id" class="flight" :style="fly.style"><wish-icon name="heart" solid /></view>
    <view v-if="toastMsg" class="wish-toast">{{ toastMsg }}</view>
  </view>
</template>

<script>
import items from '@/common/items.js'
import CatalogArt from '@/components/CatalogArt.vue'
import { fetchOrders, createOrder, fetchStats, fetchItemStats } from '@/common/api.js'
import PetalSky from '@/components/PetalSky.vue'
import WishIcon from '@/components/WishIcon.vue'

const names = ['美食','甜品','水果','小零食','饮料','约会','出游','美妆','兑换券','陪伴','宠爱']
const categories = [{ id:'all', name:'全部' }, { id:'saved', name:'收藏' },
  { id:'dates', name:'约会签' }, { id:'fresh', name:'上新' },
  ...names.map((name,i) => ({ id:'c'+i, name }))]
const letters = ['今天也想听你说说小愿望', '有空一起去看晚霞吧', '抱抱已经给你留好了', '下一封信，想写给你']
const batch = 12

export default {
  components: { CatalogArt, PetalSky, WishIcon },
  data() {
    const saved = uni.getStorageSync('wish-favorites')
    return {
      categories, activeId:'all', anchor:'', limit:batch,
      searchText:'', searching:false, outing:'不限', places:['不限','在家','出门'],
      bunnyStars:0, sparkId:'',
      saved:Array.isArray(saved) ? saved : [], preview:null,
      cart:[], cartOpen:false, note:'', submitting:false, sentOpen:false, sentOrderId:null,
      quiet:uni.getStorageSync('wish-motion') === 'off', away:false,
      musicOn:uni.getStorageSync('wish-music') !== 'off', bgm:null,
      orders:[], stats:{}, itemSoldMap:{}, toastMsg:'', flights:[]
    }
  },
  computed: {
    query() { return this.searchText.trim().toLowerCase() },
    section() { return this.query ? 'q:'+this.query : this.activeId },
    filtered() {
      if (this.query) return items.filter(it => [it.name,it.category,it.priceLabel,it.place,it.tip].some(v => (v||'').toLowerCase().includes(this.query)))
      if (this.activeId === 'all') return items
      if (this.activeId === 'fresh') return items.filter(it => it.fresh)
      if (this.activeId === 'dates') return items.filter(it => it.tip && (this.outing === '不限' || it.place === this.outing))
      if (this.activeId === 'saved') return items.filter(it => this.saved.includes(it.id))
      const cat = this.categories.find(c => c.id === this.activeId)
      return items.filter(it => it.category === cat.name)
    },
    shown() { return this.filtered.slice(0,this.limit) },
    counts() { return this.cart.reduce((map,x) => { map[x.id]=x.qty; return map },{}) },
    cartCount() { return this.cart.reduce((s,x) => s+x.qty,0) },
    sentNumber() {
      const order = this.orders.find(o => o.id === this.sentOrderId)
      return order && order.wishNumber
    },
    pendingOrderCount() { return this.orders.filter(o => ['待实现','已接单'].includes(o.status)).length },
    hotIds() {
      const top = {}
      for (const it of items) top[it.category] = Math.max(top[it.category] || 0,this.itemSoldMap[it.id] || 0)
      return new Set(items.filter(it => top[it.category] && this.itemSoldMap[it.id] === top[it.category]).map(it=>it.id))
    }
  },
  watch: {
    section() { this.limit = batch },
    outing() { this.limit = batch; this._drawn=[] }
  },
  onLoad() {
    this._flightId = 0
    this._message = 0
    // #ifdef H5
    this._pauseTrack = () => {
      this.away = true
      if (this.bgm) this.bgm.pause()
    }
    this._resumeTrack = () => {
      this.away = false
      if (this.musicOn) this.initBgm()
    }
    this._visibilityChanged = () => {
      if (document.hidden) this._pauseTrack()
      else this._resumeTrack()
    }
    window.addEventListener('wishpause', this._pauseTrack)
    window.addEventListener('wishresume', this._resumeTrack)
    document.addEventListener('visibilitychange', this._visibilityChanged)
    // #endif
    if (this.musicOn) this.initBgm()
  },
  onShow() {
    this.away=false
    this.refreshAll()
    clearInterval(this._poll)
    this._poll=setInterval(this.refreshAll,15000)
  },
  onHide() { this.away=true; clearInterval(this._poll) },
  onUnload() {
    clearInterval(this._poll)
    clearTimeout(this._sparkTimer)
    clearTimeout(this._sentTimer)
    clearTimeout(this._toastTimer)
    this.releaseBgm()
    // #ifdef H5
    window.removeEventListener('wishpause',this._pauseTrack)
    window.removeEventListener('wishresume',this._resumeTrack)
    document.removeEventListener('visibilitychange', this._visibilityChanged)
    // #endif
  },
  methods: {
    toggleEffects() {
      this.quiet=!this.quiet
      uni.setStorageSync('wish-motion',this.quiet?'off':'on')
      if (this.quiet) { this.flights=[]; this.sparkId=''; this.bunnyStars=0 }
      this.showToast(this.quiet?'已减少动效':'花瓣和星光已开启')
    },
    bunnyNote() {
      if (!this.quiet) this.bunnyStars++
      this.showToast(letters[this._message++ % letters.length])
    },
    finishSearch() { uni.hideKeyboard() },
    clearSearch() { this.searchText=''; this.switchCat('all') },
    switchCat(id) {
      this.activeId=id
      const i=this.categories.findIndex(c=>c.id===id)
      this.anchor='tab-'+this.categories[Math.max(0,i-1)].id
    },
    checkShelf({detail}) {
      if (this.limit >= this.filtered.length) return
      // Avoid scrolltolower's debounce when several fast swipes reach the last row.
      if (detail.scrollHeight-detail.scrollTop <= uni.getSystemInfoSync().windowHeight+140) {
        this.limit+=batch
      }
    },
    favorite(item) {
      this.saved = this.saved.includes(item.id) ? this.saved.filter(id=>id!==item.id) : [item.id,...this.saved]
      uni.setStorageSync('wish-favorites',this.saved)
      clearTimeout(this._sparkTimer)
      this.sparkId = !this.quiet && this.saved.includes(item.id) ? item.id : ''
      if (this.sparkId) this._sparkTimer=setTimeout(()=>{ this.sparkId='' },680)
    },
    inspect(item) { this.preview=item },
    surprise() {
      const list=this.filtered.length ? this.filtered : items
      // Draw the entire selected deck once before repeating a date.
      let candidates=list.filter(i=>i!==this.preview)
      if (this.section==='dates') {
        const drawn=this._drawn || []
        const unseen=candidates.filter(i=>!drawn.includes(i.id))
        if (unseen.length) candidates=unseen
        else this._drawn=[]
      }
      if (!candidates.length) candidates=list
      const pick=candidates[Math.floor(Math.random()*candidates.length)]
      if (this.section==='dates') this._drawn=[...(this._drawn || []),pick.id]
      this.inspect(pick)
    },
    add(item) {
      if (this.submitting) return
      const hit=this.cart.find(x=>x.id===item.id)
      if (hit) hit.qty++
      else this.cart.push({...item,qty:1})
      if (this.cartOpen || this.quiet) return
      // #ifdef H5
      if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
      const dock=document.querySelector('.basket')
      const source=this.preview ? document.querySelector('.peek .primary') : document.getElementById('add-'+item.id)
      if (!dock || !source || !source.getBoundingClientRect) return
      const target=dock.getBoundingClientRect()
      const rect=source.getBoundingClientRect()
      const x=rect.left+rect.width/2, y=rect.top+rect.height/2
      const id=++this._flightId
      const style={ left:x+'px',top:y+'px','--dx':(target.left+target.width/2-x)+'px','--dy':(target.top+20-y)+'px' }
      this.flights=[...this.flights.slice(-4),{id,style}]
      setTimeout(()=>{ this.flights=this.flights.filter(f=>f.id!==id) },760)
      // #endif
    },
    remove(item) {
      const entry=this.cart.find(x=>x.id===item.id)
      if (!entry || this.submitting) return
      if (--entry.qty===0) this.cart=this.cart.filter(x=>x.id!==item.id)
    },
    clearCart() { if (!this.submitting) { this.cart=[]; this.note='' } },
    closeCart() { if (!this.submitting) this.cartOpen=false },
    openOrders() { uni.navigateTo({url:'/pages/orders/orders'}) },
    async submitWish() {
      if (this.submitting || !this.cart.length) return
      this.submitting=true
      const payload={items:this.cart.map(({id,name,priceLabel,emoji,qty})=>({id,name,priceLabel,emoji,qty})), note:this.note}
      try {
        const order=await createOrder(payload)
        if (!order || !order.id) throw new Error('请在心愿单确认是否已送达')
        this._ordersToken=null
        this.orders=[order,...this.orders.filter(o=>o.id!==order.id)]
        this.cart=[]
        this.note=''
        this.cartOpen=false
        this.sentOrderId=order.id
        this.toastMsg=''
        this.sentOpen=true
        // 提交只返回单条记录。刷新全量列表后再显示序号，避免把旧缓存的条数当作新编号。
        this.refreshOrders()
        this.refreshStats()
        this.refreshItemStats()
        clearTimeout(this._sentTimer)
        this._sentTimer=setTimeout(()=>{this.sentOpen=false},5500)
      } catch(e) {
        this.showToast(e.message || '请检查网络后重试')
      } finally { this.submitting=false }
    },
    refreshAll() { if (!this.away) { this.refreshOrders(); this.refreshStats(); this.refreshItemStats() } },
    async refreshOrders() {
      const token=this._ordersToken={}
      try { const rows=await fetchOrders(); if(this._ordersToken===token) this.orders=rows } catch(e) { /* Keep the last successful snapshot. */ }
    },
    async refreshStats() { try { this.stats=await fetchStats() } catch(e) { /* Optional stats. */ } },
    async refreshItemStats() { try { this.itemSoldMap=await fetchItemStats() } catch(e) { /* Optional ranking. */ } },
    showToast(msg) {
      clearTimeout(this._toastTimer)
      this.toastMsg=msg
      this._toastTimer=setTimeout(()=>{this.toastMsg=''},2100)
    },
    initBgm() {
      if (!this.musicOn) return
      // #ifdef H5
      if (document.hidden) return
      // #endif
      if (!this.bgm) {
        // Use the WebView player directly so a rejected play() can be retried on tap.
        let audio
        // #ifdef H5
        audio = new Audio()
        // #endif
        // #ifndef H5
        audio = uni.createInnerAudioContext()
        audio.onError(() => this.musicFailed(audio))
        // #endif
        audio.loop = true
        audio.volume = 1
        audio.src = '/static/audio/bgm.wav'
        this.bgm = audio
      }
      this.tryPlayBgm()
    },
    tryPlayBgm() {
      const audio = this.bgm
      if (!audio || !this.musicOn || audio.paused === false) return
      const play = audio.play()
      // #ifdef H5
      if (play && play.catch) play.catch(error => {
        if (audio !== this.bgm || !this.musicOn || error.name === 'AbortError') return
        if (error.name !== 'NotAllowedError') return this.musicFailed(audio)
        if (this._bgmHandler) return
        this._bgmHandler = e => {
          if (e.target && e.target.closest && e.target.closest('.mt-music-btn')) return
          this.removeBgmListener()
          if (!document.hidden) this.tryPlayBgm()
        }
        document.addEventListener('click', this._bgmHandler, true)
      })
      // #endif
    },
    musicFailed(audio) {
      if (audio !== this.bgm) return
      this.musicOn = false
      this.releaseBgm()
      this.showToast('音乐暂时无法播放')
    },
    releaseBgm() {
      this.removeBgmListener()
      const audio = this.bgm
      this.bgm = null
      if (!audio) return
      audio.pause()
      if (audio.destroy) audio.destroy()
    },
    removeBgmListener() {
      // #ifdef H5
      if (this._bgmHandler) document.removeEventListener('click', this._bgmHandler, true)
      this._bgmHandler = null
      // #endif
    },
    toggleMusic() {
      this.removeBgmListener()
      this.musicOn=!this.musicOn
      uni.setStorageSync('wish-music',this.musicOn?'on':'off')
      if (this.musicOn) this.initBgm()
      else if (this.bgm) this.bgm.pause()
    }
  }
}
</script>
<style>
@import '@/common/mt-style.css';
</style>
