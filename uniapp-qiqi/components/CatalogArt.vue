<template>
  <view class="catalog-art" :class="[tone, { ticket: coupon, mini: small }]" :aria-label="item.name">
    <text v-if="failed" class="art-fallback">{{ item.emoji || '♡' }}</text>
    <template v-else>
      <view v-if="item.illustrated && !small" class="art-orbit" />
      <image :src="item.image" :style="slice" :class="{ sticker:item.illustrated }"
        :mode="item.tile ? 'scaleToFill' : item.illustrated ? 'aspectFit' : 'aspectFill'" @error="failed=true"/>
      <text v-if="item.number && !small" class="stub">{{ item.place }} · {{ item.number }}</text>
      <text v-if="coupon && !small" class="ticket-title">{{ item.name }}</text>
    </template>
  </view>
</template>

<script>
export default {
  props:{ item:{ type:Object, required:true }, small:Boolean },
  data() { return { failed:false } },
  computed:{
    coupon() { return this.item.category === '兑换券' },
    tone() {
      if (!this.item.illustrated) return ''
      const n = Number(this.item.number) || this.item.id.charCodeAt(0)
      return 'art-tone-' + n%5
    },
    slice() {
      if (!this.item.tile) return {}
      // Leave a small inset around each cell. Square miniatures crop the sides.
      const i = this.item.tile.index
      const w = this.small ? 156 : 104
      return {
        position:'absolute', width:w*4+'%', height:'416%',
        left:50-(i%4+.5)*w+'%', top:-2-Math.floor(i/4)*104+'%'
      }
    }
  },
  watch:{ 'item.id'() { this.failed=false } }
}
</script>

<style>
.catalog-art { width:100%; height:100%; overflow:hidden; position:relative; display:flex; align-items:center; justify-content:center; background:#fff1eb }
.catalog-art image { width:100%; height:100%; flex:none }
.art-fallback { font-size:64rpx }
.mini .art-fallback { font-size:39rpx }
.art-tone-0 { background:linear-gradient(140deg,#fff2d5,#ffd7b9); color:#974e2b }
.art-tone-1 { background:linear-gradient(140deg,#ffebed,#ffc7dc); color:#9c3c61 }
.art-tone-2 { background:linear-gradient(140deg,#ddf6ff,#bcdffb); color:#345986 }
.art-tone-3 { background:linear-gradient(140deg,#f3e7ff,#dacaff); color:#6b4694 }
.art-tone-4 { background:linear-gradient(140deg,#e4f9e3,#b4ebdf); color:#216556 }
.catalog-art .sticker { width:61%; height:61%; position:relative; filter:drop-shadow(0 8rpx 9rpx #763e651f) }
.mini .sticker { width:72%; height:72%; filter:none }
.art-orbit { width:78%; height:56%; border:2rpx solid #ffffffcd; border-radius:50%; position:absolute; transform:rotate(-18deg) }
.art-orbit:before,.art-orbit:after { content:''; position:absolute; top:14%; left:10%; width:14rpx; height:14rpx; border-radius:50%; background:white; box-shadow:0 0 9px white }
.art-orbit:after { left:85%; top:81%; width:9rpx; height:9rpx }
.stub { position:absolute; top:16rpx; left:16rpx; font-size:20rpx; font-weight:600; letter-spacing:1rpx; background:#fffaf0b8; padding:5rpx 13rpx; border-radius:30rpx }
.ticket:not(.mini):before { content:''; position:absolute; inset:12rpx; border:3rpx dashed #ffffffdc; border-radius:24rpx }
.ticket .art-orbit { display:none }
.ticket:not(.mini) .sticker { height:48%; top:-10% }
.ticket-title { position:absolute; bottom:12%; font-size:25rpx; font-weight:700; letter-spacing:2rpx }
</style>
