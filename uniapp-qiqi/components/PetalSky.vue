<template>
  <view class="sky" aria-hidden="true">
    <image class="sky-picture" src="/static/letter/spring.png" mode="aspectFill"/>
    <view class="sky-glow" />
    <view class="shooting" /><view class="shooting second" />
    <view v-for="n in 6" :key="'s'+n" :class="'glint g'+n" />
    <view v-for="n in 7" :key="'p'+n" :class="'petal p'+n" />
  </view>
</template>
<style>
.sky,.sky-picture,.sky-glow { position:absolute; top:0; left:0; width:100%; height:100%; pointer-events:none }
.sky { overflow:hidden; background:#ffe5e3 }
.sky-glow { background:linear-gradient(0deg, #fff8f7, transparent 20%), radial-gradient(ellipse 53% 59% at 21% 45%,rgba(255,249,241,.65),transparent) }
.glint,.petal { position:absolute; pointer-events:none }
.glint { width:24rpx; height:24rpx; animation:shine 3s ease-in-out infinite; filter:drop-shadow(0 0 4px #ffc574) }
.glint:before,.glint:after { content:""; position:absolute; left:43%; width:14%; height:100%; border-radius:100%; background:#fffdef; clip-path:polygon(50% 0,100% 50%,50% 100%,0 50%) }
.glint:after { transform:rotate(90deg) }
.g1 { left:56%; top:15%; animation-delay:-.5s; font-size:1.25em }
.g2 { left:89%; top:53%; animation-delay:-1s }
.g3 { left:53%; top:63%; animation-delay:-1.6s }
.g4 { left:9%; top:7%; animation-delay:-2s }
.g5 { left:74%; top:71%; animation-delay:-2.4s }
.g6 { left:40%; top:14% }
@keyframes shine {
  0%,100% { opacity:.18; transform:scale(.45) rotate(0) }
  50% { opacity:1; transform:scale(1.4) rotate(45deg) }
}
.petal { left:65%; top:-12%; width:14rpx; height:22rpx; border-radius:80% 10% 70% 20%;
  background:linear-gradient(145deg,#fff9f5,#f999ad); animation:drift 8s linear infinite }
.p1 { left:14%; animation-delay:-2s }
.p2 { left:54%; animation-delay:-6s; animation-duration:10s }
.p3 { left:94%; animation-delay:-4s }
.p4 { left:34%; animation-duration:12s; animation-delay:-9s }
.p5 { left:101%; animation-duration:11s; animation-delay:-7s }
.p6 { left:78%; animation-duration:9s; animation-delay:-1s }
.p7 { left:49%; animation-delay:-3s; width:10rpx; height:15rpx }
@keyframes drift {
  0% { transform:translate(0,0) rotate(10deg); opacity:0 }
  15% { opacity:.95 }
  43% { transform:translate(-62rpx,140rpx) rotate(128deg) scaleX(.65) }
  68% { transform:translate(-36rpx,214rpx) rotate(186deg) }
  100% { transform:translate(-112rpx,340rpx) rotate(350deg); opacity:0 }
}
.shooting { position:absolute; width:139rpx; height:3rpx; background:linear-gradient(90deg,#fff,transparent); top:0; left:89%; opacity:0; animation:fly-star 7s 1s ease-in infinite }
.shooting:before { content:''; width:8rpx; height:8rpx; position:absolute; top:-3rpx; background:white; border-radius:50%; box-shadow:0 0 6px 2px #fff8bb }
.shooting.second { left:64%; width:88rpx; animation-delay:4.8s; animation-duration:9s }
@keyframes fly-star { 0% { transform:translate(60rpx,-10rpx) rotate(-27deg) } 5% { opacity:1 } 18%,100% { opacity:0; transform:translate(-399rpx,223rpx) rotate(-27deg) } }
</style>
