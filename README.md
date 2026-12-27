# u2flutter

Flutter 视频客户端，支持分类浏览、搜索、频道、收藏、本地 DASH 播放和 DLNA 投屏。投屏助手也可以单独使用，输入播放地址即可投屏。

## 本地开发

项目使用 Flutter 3.50 或以上版本，Dart 版本范围为 `^3.14.0`。请根据 `pubspec.yaml` 将两个本地依赖放在本仓库的同级目录。

| 相对路径 | 项目 |
| --- | --- |
| `../u2flutter_player` | [u2flutter_player](https://github.com/suconghou/u2flutter_player) |
| `../dlna_dart` | [dlna-dart](https://github.com/suconghou/dlna-dart) |

在仓库根目录运行以下命令。

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

iOS 最低支持 15.0，插件由 Swift Package Manager 管理。使用 `flutter build ios --release --no-codesign` 可以验证编译，安装到设备前需要完成签名。

验证投屏时，请让手机与接收设备处于同一局域网，并确保接收设备可以访问播放地址。

## Android TV

手机和电视共用同一个 APK。Android TV、支持 Leanback 的设备及从电视桌面启动的应用会进入电视界面。手机横屏保留触摸布局。

| 位置 | 遥控器操作 |
| --- | --- |
| 首页 | 左右选择分类，按确定切换。向下进入精选视频和推荐列表。在推荐区按返回回到顶部分类。右上角可搜索、打开收藏或进入更多功能。 |
| 视频卡片 | 确定播放，长按确定进入频道、收藏、查看相关视频或投屏。 |
| 我的收藏 | 长按确定后按提示取消收藏。 |
| 播放中 | 确定播放或暂停，左右每次跳转 10 秒，向下显示进度，向上打开视频菜单，返回退出播放。 |
| 更多 → 播放地址 | 输入 HTTP 或 HTTPS 地址并播放，返回后可重新选择最近播放的地址。 |

可用 `flutter run --dart-define=TV_MODE=true` 在横屏模拟器预览电视界面。使用键盘方向键和回车键模拟遥控器。

## 服务配置

在「系统设置」里修改地址并保存，留空使用内置地址。视频解析可填写多个镜像，用英文分号分隔。投屏使用第一个镜像。

| 设置 | 默认值 |
| --- | --- |
| 内容 API | `https://r.suconghou.cn/video/api/v3/` |
| 视频解析 | `http://43.172.68.245/stream/video/` |

## 界面

<img src="https://z3.ax1x.com/2021/08/20/fjP4fg.md.jpg" width="300px" alt="首页"/><img src="https://z3.ax1x.com/2021/08/20/fjiPn1.md.jpg" width="300px" alt="搜索" /><img src="https://z3.ax1x.com/2021/08/20/fjiIUK.md.jpg" width="300px" alt="频道" />

<img src="https://z3.ax1x.com/2021/08/20/fjijbt.md.jpg" width="300px" alt="播放"/><img src="https://z3.ax1x.com/2021/08/20/fjF2i8.md.jpg" width="300px" alt="投屏播放"/><img src="https://z3.ax1x.com/2021/08/20/fjFILn.md.jpg" width="300px" alt="投屏选清晰度" />

<img src="https://z3.ax1x.com/2021/08/20/fjFeaV.md.jpg" width="300px" alt="设置"/><img src="https://z3.ax1x.com/2021/08/20/fjFYa6.md.jpg" width="300px" alt="收藏"/>


<img src="https://z3.ax1x.com/2021/08/20/fjkpe1.md.jpg" width="300px" alt="投屏助手"/><img src="https://z3.ax1x.com/2021/08/20/fjkVQH.md.jpg" width="300px" alt="投屏助手状态"/>

## TODO

1. 清晰度配置
2. 完善播放器部分
3. 多线路负载均衡
4. 开启P2P
5. 投屏服务器端
6. 手机端可投屏到服务器端
7. 支持直播
8. 支持直播弹幕
9. 自定义弹幕加载

## 相关项目

https://github.com/suconghou/u2web

https://github.com/suconghou/videortc
