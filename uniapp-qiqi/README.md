# 琪琪许愿铺 - uni-app 项目

这是为 **HBuilderX** 云打包准备的 uni-app 项目。

## 项目结构

```
uniapp-qiqi/
├── manifest.json          # 应用配置（应用名、图标、权限等）
├── pages.json             # 页面路由配置
├── main.js                # Vue 入口
├── App.vue                # 应用全局配置
├── pages/
│   └── index/
│       └── index.vue      # 主页面（心愿铺）
├── common/
│   ├── style.css          # 全局样式
│   ├── api.js             # 后端 API 调用
│   └── items.js           # 商品数据
└── static/
    └── logo.png           # 应用图标
```

## 用 HBuilderX 打开

1. 打开 HBuilderX（已安装在 `C:\myApps\HbuilderX`）
2. 菜单栏：**文件** → **打开目录** → 选择 `C:\Users\19812\Desktop\WishBoutique\uniapp-qiqi`
3. 项目会显示在左侧文件树

## 配置后端地址

打包前**必须修改**后端地址，否则 APP 提交订单会失败：

编辑 `common/api.js`：

```javascript
function getBaseUrl() {
  // #ifdef H5
  return '';
  // #endif
  // #ifdef APP-PLUS
  return 'https://你的服务器域名';  // ← 改成你部署后的地址
  // #endif
}
```

如果还没部署后端，先用你的服务器公网 IP 测试：
```javascript
return 'http://你的服务器IP:3001';  // 仅测试用，正式上线需 HTTPS
```

## 云打包 APK

1. 在 HBuilderX 中右键项目根目录 → **发行** → **原生 APP-云打包**
2. 第一次会提示登录 DCloud 账号（用手机号注册即可，免费）
3. 配置：
   - Android 证书：选「**使用公共测试证书**」（先测试用）
   - 包名：默认 `com.qiqi.wishboutique`（或改成你喜欢的）
   - 版本号：1.0.0
   - 版本号（build）：100
4. 点「**打包**」，等待 2-5 分钟
5. 打包完成后，HBuilderX 控制台会显示下载链接，下载 APK 文件
6. 把 APK 传到手机，安装即可

## 真机调试

1. 手机开启「USB 调试」+「开发者模式」
2. USB 连接电脑
3. HBuilderX：**运行** → **运行到手机或模拟器** → **运行到 Android App 基座**
4. 修改代码保存后会自动同步到手机

## 注意事项

- ✅ HBuilderX 云打包是**免费的**，由 DCloud 服务器编译
- ✅ 不需要本地安装 Android SDK / Gradle
- ⚠️ 「公共测试证书」打包的 APK 仅供测试，分发给他人最好用自己的证书
- ⚠️ 后端必须有 HTTPS（云打包要求）或用 `http://` 但加 `usesCleartextTraffic` 配置

## 调试小贴士

如果 APP 提交订单失败：
1. 在 HBuilderX 控制台看日志
2. 手机上打开「**设置 → 无线 → HTTP 代理**」抓包
3. 检查 `common/api.js` 里的 `getBaseUrl()` 是否正确
