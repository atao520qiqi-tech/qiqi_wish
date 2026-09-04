@echo off
chcp 65001 > nul
echo ============================================================
echo   琪琪许愿铺 - 一键打包 APK
echo ============================================================
echo.
echo [1/3] 打开 HBuilderX 项目...

start "" "C:\myApps\HbuilderX\HBuilderX.4.87.2025121004\HBuilderX\HBuilderX.exe" "C:\Users\19812\Desktop\WishBoutique\uniapp-qiqi"

echo.
echo [2/3] HBuilderX 正在打开...
echo.
echo 请等待 HBuilderX 完全加载（可能需要 10-30 秒）
echo.
echo ============================================================
echo   接下来在 HBuilderX 里操作：
echo ============================================================
echo.
echo   A. 第一次需要登录 DCloud 账号：
echo      菜单栏 -> 账户 -> 登录（用手机号注册，免费）
echo.
echo   B. 确认 manifest.json 配置：
echo      在左侧项目文件树 双击 manifest.json
echo      检查：
echo        - 应用名称：琪琪许愿铺
echo        - 应用版本号：1.0.0
echo        - 应用版本名称：1.0.0
echo.
echo   C. 修改后端地址（如需）：
echo      双击 common/api.js
echo      确认：return 'http://8.148.237.11:3001';
echo.
echo   D. 开始打包 APK：
echo      在 uniapp-qiqi 项目根目录 右键
echo      选择：发行 -> 原生 APP-云打包
echo.
echo   E. 在弹窗中：
echo      - Android 证书：使用公共测试证书
echo      - 取消勾选"打包后自动提交到 xxx"
echo      - 包名：com.qiqi.wishboutique（可改）
echo      - 版本：1.0.0
echo      - 打包：点"打包"按钮
echo.
echo   F. 等待 3-5 分钟，控制台显示下载链接
echo      下载 APK 文件，传到手机安装
echo.
echo ============================================================
echo.
echo [3/3] 按任意键退出（本窗口）
pause > nul
