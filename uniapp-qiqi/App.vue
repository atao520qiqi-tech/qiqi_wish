<script>
export default {
  onLaunch: function() {
    console.log('琪琪许愿铺 App Launch')
  },
  onShow: function() {
    console.log('琪琪许愿铺 App Show')
  },
  onHide: function() {
    console.log('琪琪许愿铺 App Hide')
  }
}
</script>

<style>
/* App 全局样式 */
page {
  background-color: #fff8fa;
}

/* 全平台彻底隐藏滚动条（H5 + 小程序 + App） */
::-webkit-scrollbar,
::-webkit-scrollbar-thumb,
::-webkit-scrollbar-track,
::-webkit-scrollbar-button,
::-webkit-scrollbar-corner {
  display: none !important;
  width: 0 !important;
  height: 0 !important;
  background: transparent !important;
}
* {
  scrollbar-width: none !important;
  -ms-overflow-style: none !important;
}

/* uni-app H5 编译产物内部容器 */
.uni-scroll-view,
.uni-scroll-view-content,
.uni-page-wrap,
uni-scroll-view,
uni-page {
  scrollbar-width: none !important;
  -ms-overflow-style: none !important;
}
.uni-scroll-view::-webkit-scrollbar,
.uni-scroll-view-content::-webkit-scrollbar,
.uni-page-wrap::-webkit-scrollbar,
uni-scroll-view::-webkit-scrollbar,
uni-page::-webkit-scrollbar {
  display: none !important;
  width: 0 !important;
  height: 0 !important;
}
/* Spring theme */
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-107-400-normal.woff2') format('woff2'); unicode-range: U+742a; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-109-400-normal.woff2') format('woff2'); unicode-range: U+5bc4; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-110-400-normal.woff2') format('woff2'); unicode-range: U+7bee; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-112-400-normal.woff2') format('woff2'); unicode-range: U+94fa; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-113-400-normal.woff2') format('woff2'); unicode-range: U+613f; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-116-400-normal.woff2') format('woff2'); unicode-range: U+8bb8; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-117-400-normal.woff2') format('woff2'); unicode-range: U+5355,U+5df2,U+8bb0; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-118-400-normal.woff2') format('woff2'); unicode-range: U+6211,U+5fc3,U+51fa,U+5f55; }
@font-face { font-family: 'WishInk'; font-display: swap; src: url('/static/letter/ma-shan-zheng-119-400-normal.woff2') format('woff2'); unicode-range: U+7684; }

page { height:100%; background:#fff8f7 }
.wish-page,.wish-page view,.wish-page text,.wish-page scroll-view,.wish-page image,.wish-page textarea,.wish-page input { box-sizing:border-box }
.wish-page {
  --ink:#4b313f; --muted:#936f7c; --rose:#cf446b; --blush:#ffedf1;
  position:relative; height:100vh; width:100%; overflow:hidden;
  display:flex; flex-direction:column; font-size:26rpx; color:var(--ink);
  font-family:-apple-system,BlinkMacSystemFont,"PingFang SC","Microsoft YaHei",sans-serif;
  background:linear-gradient(180deg,#fff8f7 35%,#fff4f4 100%); -webkit-tap-highlight-color:transparent;
}
.line,.round,.soft-button,.primary,.ink-title,.blank,.panel-title { display:flex; align-items:center }
.line { justify-content:space-between }
.ink-title { font:400 62rpx/1.25 'WishInk',serif; color:#71384c }
.ink-title .wish-icon { font-size:.65em; margin-left:8rpx; color:#e36583; transform:rotate(10deg) }
.round { border-radius:50%; width:78rpx; height:78rpx; justify-content:center; flex:none; font-size:39rpx; color:#865769; background:#fff6f6 }
.soft-button,.primary { justify-content:center; height:88rpx; padding:0 38rpx; font-size:28rpx; font-weight:600; border-radius:60rpx }
.primary { color:white; background:linear-gradient(110deg,#f77e93,#e84c78); box-shadow:0 9rpx 22rpx #ee648937,inset 0 2rpx 1rpx #fff5; position:relative; overflow:hidden }
.primary .wish-icon { font-size:37rpx; margin-right:13rpx }
.primary:after { content:""; position:absolute; left:-50%; top:-50%; height:190%; width:35%; transform:skew(-25deg); background:linear-gradient(90deg,transparent,#fffa,transparent); animation:ribbon 7s ease infinite; pointer-events:none }
@keyframes ribbon { 0%,72% { transform:translateX(0) skew(-25deg) } 95%,100% { transform:translateX(500%) skew(-25deg) } }
.soft-button { color:#bb4466; background:#ffedf1 }
.round,.primary,.soft-button,.dock-tab,.minus,.mt-add-btn,.favorite,.category,.o-action-btn { transition:transform .18s ease, background-color .22s ease; cursor:pointer }
.round:active,.primary:active,.soft-button:active,.dock-tab:active,.minus:active,.mt-add-btn:active,.favorite:active,.category:active,.o-action-btn:active { transform:scale(.93) }
.blank { flex-direction:column; text-align:center; color:var(--muted); padding:64rpx 20rpx }
.blank .wish-icon { font-size:76rpx; color:#e4748f; animation:floaty 4s ease-in-out infinite }
.blank-title { color:var(--ink); font-size:32rpx; font-weight:600; margin:22rpx 0 10rpx }
.blank .soft-button { margin-top:30rpx }
@keyframes floaty { 50% { transform:translateY(-8rpx) rotate(5deg) } }
.veil { position:fixed; z-index:20; left:0; top:0; right:0; bottom:0; display:flex; align-items:center; justify-content:center; background:rgba(56,22,43,.39); animation:fade .19s ease both }
@keyframes fade { from { opacity:0 } }
@keyframes appear { from { opacity:0; transform:translateY(20rpx) scale(.975) } to { opacity:1; transform:none } }
@keyframes bloom { 0% { transform:scale(.83) translateY(24rpx); opacity:0 } 76% { transform:scale(1.025) } 100% { opacity:1; transform:none } }
@keyframes sheet { from { transform:translateY(100%) } }
.panel-title { font-weight:700; color:var(--ink); font-size:36rpx }
.handle { width:76rpx; height:8rpx; background:#eddae0; border-radius:15rpx; margin:0 auto 18rpx }
.wish-toast { position:fixed; left:50%; transform:translateX(-50%); top:74%; width:max-content; text-align:center; max-width:86%; color:white; background:#583747f2; padding:20rpx 32rpx; border-radius:44rpx; z-index:80; pointer-events:none; animation:fade .18s }
@media (prefers-reduced-motion:reduce) {
  .wish-page *,.wish-page *:after,.wish-page *:before { animation:none!important; transition:none!important }
  .wish-page .petal,.wish-page .flight,.wish-page .firework { display:none!important }
}
.wish-page.quiet *,.wish-page.quiet *:after,.wish-page.quiet *:before { animation:none!important; transition:none!important }
.wish-page.is-away * { animation-play-state:paused!important }
.quiet .petal,.quiet .flight,.quiet .firework { display:none }

</style>
