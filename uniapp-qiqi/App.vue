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
</style>
