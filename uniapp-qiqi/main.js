import Vue from 'vue'
import App from './App'

Vue.config.productionTip = false

App.mpType = 'app'

const app = new Vue({
  ...App
})
app.$mount()

// #ifdef H5
// Handle Android's system Back inside the packaged WebView before backgrounding it.
window.wishBack = function () {
  const pages = getCurrentPages()
  const current = pages[pages.length - 1]
  if (!current) return false
  const vm = current.$vm || current
  if (vm.submitting) return true
  if (vm.preview) { vm.preview = null; return true }
  if (vm.sentOpen) { vm.sentOpen = false; return true }
  if (vm.detailOrder) { vm.detailOrder = null; return true }
  if (vm.cartOpen) { vm.cartOpen = false; return true }
  if (vm.cancelTarget) { vm.cancelTarget = null; return true }
  if (vm.searchText) { vm.clearSearch(); return true }
  if (pages.length > 1) { uni.navigateBack(); return true }
  return false
}
window.addEventListener('wishresume', () => {
  const pages = getCurrentPages()
  const page = pages[pages.length - 1]
  if (!page) return
  const vm = page.$vm || page
  if (vm.refreshOrders) vm.refreshOrders(true)
  if (vm.refreshStats) vm.refreshStats(true)
  if (vm.refresh) vm.refresh(true)
})
// #endif
