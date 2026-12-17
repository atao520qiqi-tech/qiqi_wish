const path = require('path');
module.exports = {
  productionSourceMap:false,
  parallel:false,
  configureWebpack: {
    performance: {hints:false},
    resolve: {alias: {'@babel/polyfill$': path.resolve(__dirname,'runtime.js')}}
  }
};
