const fs = require('fs');
const path = require('path');
const root = process.cwd();
const role = process.argv[2];
if (!['uniapp-qiqi','boyfriend-app'].includes(role)) throw Error('Unknown client');
const src = path.join(root,'src-' + role);
const output = path.join(root,'dist',role);
Object.assign(process.env, {
  NODE_ENV:'production',
  UNI_PLATFORM:'h5',
  UNI_INPUT_DIR:src,
  UNI_OUTPUT_DIR:output,
  UNI_CLI_CONTEXT:root,
  BROWSERSLIST:'Chrome >= 70',
  VUE_APP_PLATFORM:'h5',
  UNI_CLOUD_SPACES:'[]'
});

// The stock navigation shadow is hosted on a CDN. Render it offline instead.
process.on('exit', code => {
  if (code) return;
  const css = path.join(output,'static','index.css');
  const local = fs.readFileSync(css,'utf8').replace(/url\(https:\/\/cdn\.dcloud\.net\.cn\/img\/shadow-[a-z]+\.png\)/g,'linear-gradient(rgba(0,0,0,.1),transparent)');
  fs.writeFileSync(css, local);
});

process.argv.splice(2, process.argv.length, 'uni-build');
require('@vue/cli-service/bin/vue-cli-service.js');
