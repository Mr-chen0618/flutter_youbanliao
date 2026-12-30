# 2026-12-29 Figma 1.2.1 页面差异清单

对照 [Figma 1.2.1 区段](https://www.figma.com/design/sZdTOBC0a94JYUYKgAJr8e?node-id=5171-28113) 与 Flutter 工作区 `8f2486b`。官方 Figma MCP 返回 4 张业务画板及 3 个独立 `首页icon` 实例（`5171:29035`、`5171:29038`、`5171:29041`），4 张业务画板均已读取节点树和截图。两张「完善资料」按实际内容对应他人主页的「资料」「活动」两态。两张首页稿都选中「推荐」，该区段未说明采用哪种卡片方案或切换规则。

## 首页

| 画板 | 当前已实现 | 与画板的差异 |
| --- | --- | --- |
| [横排列表 `5200:29691`](https://www.figma.com/design/sZdTOBC0a94JYUYKgAJr8e?node-id=5200-29691) | 顶部「真实搭子」、城市选择、分类入口、底部四栏，及昵称、认证、年龄/身高/体重/城市、相册、在线和打招呼。点头像或昵称可进入对方主页。 | 画板为「推荐 / 友伴 / 新人 / 活动」，当前只有「友伴 / 活动」，默认友伴。画板搜索框高 36，写「搜索用户」，当前高 40，支持搜活动和用户。画板分类为 72×28 横向胶囊，当前图标在上、文字在下。画板一行卡片 351×120，左图 72×93、三张 40×40 缩略图，打招呼和「当前在线」在右侧。当前是 48 的圆头像、头像下「在线」、等分缩略图及底部「可搭」和打招呼。 |
| [双列大图 `5224:31638`](https://www.figma.com/design/sZdTOBC0a94JYUYKgAJr8e?node-id=5224-31638) | 共用首页顶部、底部和现有用户数据能力。 | 首页用户流仍使用单列 `SliverList`。画板的双列 173×228 大图卡、左上在线、下方渐变信息层、蓝色认证图标及卡底居中的黄色打招呼均未接入。顶部差异同横排稿。 |

源码见 [首页列表和分类入口](../../lib/features/home/presentation/pages/home_page.dart#L100)、[首页 Tab](../../lib/features/home/presentation/widgets/home_feed_switch_widget.dart#L23)、[搜索框](../../lib/features/home/presentation/widgets/home_header_widget.dart#L67)、[搜索逻辑](../../lib/features/home/presentation/pages/search_page.dart#L31)、[分类样式](../../lib/features/home/presentation/widgets/home_category_strip_widget.dart#L24) 和 [友伴卡片](../../lib/features/home/presentation/widgets/home_companion_card_widget.dart#L33)。历史「活动 / 友伴」已调整为「友伴 / 活动」，见 [11-20 首页切换顺序](index.md#2026-11-20-首页切换顺序调整) 及提交 `3166d67`。

## 他人主页

| 画板 | 当前已实现 | 与画板的差异 |
| --- | --- | --- |
| [资料态 `5214:30490`](https://www.figma.com/design/sZdTOBC0a94JYUYKgAJr8e?node-id=5214-30490) | 大图封面、头像和可切换缩略图、关注、在线/性别年龄/ID、渐变签名、基本资料、个性标签、五组彩色兴趣、Ta 的公开动态。 | 签名下没有「资料 / 活动」切换。基本资料与兴趣后会继续渲染约玩、直接邀约及发布的活动，再显示动态。画板动态卡含作者头像、昵称、摘要及图片下的相对发布时间，操作顺序为更多、点赞、评论。当前动态卡没有作者头，日期放在正文前，两图各 145 宽，操作顺序为更多、评论、点赞。画板顶部 ID 独立显示，当前 ID 与城市合在一行。 |
| [活动态 `5214:31284`](https://www.figma.com/design/sZdTOBC0a94JYUYKgAJr8e?node-id=5214-31284) | 已有「我想约玩」轮播和圆点、发布的活动、右侧 82×82 封面及活动详情跳转。 | 没有独立活动态，当前这些模块位于资料长页中，另有「直接邀约」入口。轮播卡标题取分类名称，各卡副标题使用同一组用户兴趣。画板示例为「户外搭子」配该类活动说明。画板活动卡显示带起止时段的「时间」，当前显示「发布时间」，采用已有数据语义。 |

两态画板的底栏都是「视频通话 / 私信」。当前为「视频通话 / 打招呼」。`409cd42` 在 12 月 15 日提审整改中把原先直接开聊改为发送招呼并提示等待回复，视频入口在对方有效回复前也会拦截。签名及两态内容见 [用户详情](../../lib/features/user/presentation/pages/user_detail_page.dart#L294)，底栏见 [打招呼入口](../../lib/features/user/presentation/pages/user_detail_page.dart#L378) 和 [视频呼叫检查](../../lib/features/messages/presentation/pages/call_page.dart#L241)。既有决定和当轮验证见 [12-15 审核整改](../testing/app-review-21-12-2026-12-15.md)。

## 核对结果与下一步

- 已完成 4 张画板与当前首页、他人主页入口的源码对照，本次仅更新审计记录及索引。
- macOS 上使用 Flutter 3.44.0 / Dart 3.12.0 运行 `flutter test --no-pub --reporter expanded test/home_page_test.dart`，两次正式运行均为 0 通过、15 失败，退出码 1。测试反复报 `ListTile background color or ink splashes may be invisible.`，诊断显示带背景色的 `ColoredBox` 挡住上层 `Material` 的绘制。失败包括 375×812 首页布局与切换、首页进入用户主页和发布活动、个人主页打招呼等用例。详细日志在本次工作区所属机器的 `/tmp/flutter-ios-app-figma-5171-28113-home-test.log`。该批测试未能验证上述交互，静态源码差异单独成立。
- 尚未完成首页新版卡片及主页双态接入。若后续进入实现，先确定首页两版的选用规则，再对齐主页内容分流、动态卡和活动时间字段，保留已记录的连接前行为。修复 Widget 测试渲染断言后重跑同一测试文件，并在 iOS 核对顶部安全区、相册和底栏。当前未运行模拟器、真机或构建。
