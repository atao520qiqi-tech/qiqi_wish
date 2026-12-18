# 琪琪许愿铺 · 本地 Android 构建

应用使用 uni-app Vue 2。页面、字体、图片和声音直接装入 APK，在 Android 系统 WebView 内运行。独立站点无需部署。心愿与订单数据经 HTTPS 访问 `wish.zhongtao.me/api/`。

| 客户端 | 源码 | 包名 |
| --- | --- | --- |
| 琪琪许愿铺 | uniapp-qiqi | com.qiqi.wishboutique |
| 心愿守护 | boyfriend-app | com.qiqi.wishguardian |

## 生成签名包

以下命令适用于 Windows，在仓库根目录打开 PowerShell。使用 Node.js 24、npm 10、Python 3.12、Pillow 和 JDK 17。先准备专用的构建目录，按下表放置解压后的 Android 工具。请勿在源码目录内放置签名文件。

| 构建目录下的路径 | 内容 |
| --- | --- |
| `jdk-17*/bin` | JDK 17 |
| `android-15` | Android SDK Build Tools 35，含 aapt2、zipalign 和 lib |
| `platform/android-35` | Android 35 平台，含 android.jar |

在环境变量 `WISH_SIGNING_DIR` 指向的私有目录下保存 PKCS12 文件 `release.p12` 和同密码的单行文件 `release.pass`，签名别名为 `wish`。这两个文件只用于本机签名。要覆盖安装保留原证书，并提升对应 manifest.json 中的 versionCode。

```powershell
$src = (Resolve-Path .\android-local).Path
$work = Join-Path $env:LOCALAPPDATA 'qiqi-wish-build'
Set-Location -LiteralPath $work
Copy-Item -LiteralPath "$src\package.json","$src\package-lock.json" -Destination $work
npm.cmd ci --legacy-peer-deps --ignore-scripts --no-audit --no-fund
if ($LASTEXITCODE) { throw '依赖安装失败' }
$role = 'uniapp-qiqi'
python "$src\prepare.py" $role
if ($LASTEXITCODE) { throw '资源准备失败' }
node --openssl-legacy-provider .\compile.cjs $role
if ($LASTEXITCODE) { throw '编译失败' }
python "$src\package_apk.py" "$work\release" $env:WISH_SIGNING_DIR $role
if ($LASTEXITCODE) { throw '签名或校验失败' }
```

prepare.py 重建所选客户端的临时源码目录，商品照片限制到最长边 448 像素。music.py 可重新生成内置音乐。女友端初次启动时自动循环播放，应用内音量为 100%，内置音轨的峰值预留 1.5 dB 余量。音乐按钮会记住用户选择，切到后台时暂停。标题使用 Ma Shan Zheng，字体分片和 OFL 许可随包分发。

## 回归测试

本地测试使用 Playwright 与 Chrome。audio、audio-blocked、spring、dates、long 和 live 仅需女友端。双端联测模式 mock 和 numbering 还要把心愿守护 1.0.2 的构建产物放入同一个 dist 下的 boyfriend-app 目录。使用 Node 运行 test.cjs，依次传入 Playwright 模块路径、Chrome 可执行文件路径、模式和 dist 目录。

| 模式 | 覆盖内容 |
| --- | --- |
| audio / audio-blocked | 首次播放、音量、前后台切换、手动关闭或开启后重启、自动播放受限时轻触恢复 |
| dates | 约会签分组抽取和去重、上新、兑换券、混合心愿篮和订单缩略图 |
| spring | 收藏、动效、随机选择、分批加载全部 210 项并检查配图、窄屏、输入与回执 |
| numbering | 乱序和非连续 ID、分组筛选、双端心愿序号、回执、详情和状态提醒，确认操作使用原 ID |
| mock | 模拟下单、重试、接单、退回、完成和取消 |
| long | 36 条模拟心愿的列表滚动 |
| live | 只读检查线上 GET 请求，拦截写入，关闭截图 |

这些测试在移动视口中运行。系统安装、硬件返回手势与真实邮件投递仍需实机验证。
