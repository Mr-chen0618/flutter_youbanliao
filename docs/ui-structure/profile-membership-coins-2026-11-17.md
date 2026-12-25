# 2026-11-17 会员中心与金币充值

Figma 文件 `sZdTOBC0a94JYUYKgAJr8e` 的「设计中」页面包含两张新增画板。已读取两张 375×812 画板的设计上下文及截图。

| 我的页入口 | Figma 画板 | 页面结构 |
| --- | --- | --- |
| VIP 会员 → 前往开通 | 会员中心 `3421:12802` | 导航与背景 → VIP 卡片（名称、提示、徽章）→ 1/3/12 个月套餐 → 四项权益 → 开通操作与会员服务协议 |
| 金币 → 点击充值 | 金币充值 `3416:3985` | 导航与背景 → 金币余额（本地余额及金币图）→ 60/320/820 金币档位 → 充值操作与用户充值协议 |

两页由 `lib/features/user/presentation/pages/profile_shop_page.dart` 的 `MembershipCenterPage`、`CoinRechargePage` 提供，从 `ProfilePage` 通过 `AppNavigator.push` 打开。共用可滚动内容、选项卡、底部操作组件与 `AppImage`、`AppToast`。导航用带 Figma 返回图标的系统 `NavigationToolbar` 实现 48px 设计高度。资产按 `assets/profile/profile_shop_*` 打包，底图、余额投影与会员徽章的 Figma SVG 含滤镜或遮罩，使用原始 SVG 以 3 倍尺寸渲染 PNG，保留应透明的图层。其余按原始 SVG 或 PNG 使用。

会员默认选 12 个月，金币默认选 60。点击档位更新选中状态。档位金额当前来自画板，用于展示；820 金币的 ¥8 与另外两档比例异常，正式价格待确认。画板中的 9999 为示例，余额沿用现有本地 0。两页购买和协议入口会提示暂不可用，当前项目缺少正式商品、交易服务与专项协议链接。本轮无持久化契约变动。

已完成两页 UI、切换与导航。开发验证：对两处 Dart 源码执行 `flutter analyze --no-pub`，无问题。确认九份资源均有效，`git diff --check` 通过。Widget 验证由根 Agent 独立执行，记录见测试索引。未验证原生设备上的视觉及尺寸适配。后续接入正式商品和协议时，先核实 820 金币定价和两类产品的独立条款，再验证余额、会员状态和交易恢复。

## 2026-11-18 金币价格更正

用户明确确认 820 金币价格为 80 元，覆盖上文 ¥8 及价格待确认的历史记录。已将 `lib/features/user/presentation/pages/profile_shop_page.dart` 中该档位从 8 改为 80，其余档位保持原值，无数据契约变动。验证：源码核对及 `git diff --check` 通过；本次仅修改展示价格，未运行自动化测试或 App。支付服务仍未接入，后续接入商品时采用该确认价格并核对服务端商品配置。

## 2026-11-18 苹果内购接入增量

支付客户端已接入用户提供的六个消耗型商品，页面读取 Apple 商店价格并监听交易状态；验证发放后端暂缺，默认禁用购买。此说明覆盖上文仅展示占位支付的历史状态。具体实现、依赖、数据归属及剩余事项见 [苹果内购客户端](apple-iap-2026-11-18.md)。

## 2026-11-25 充值协议接入

用户明确提供充值协议链接 `https://docs.qq.com/doc/DYUtKYWJCTkZCZXdL`。已新增LegalLinks.rechargeAgreementUrl，并仅将金币充值页《用户充值协议》按钮接入项目既有AppWebPage方式；会员协议和其他协议维持原配置。涉及legal_links.dart、profile_shop_page.dart，未更改支付交易和权益规则。定向分析零问题，点击导航独立回归见本轮测试报告。未完成：无本项代码待办；会员协议缺失仍是既有审计待办，本轮未授权替换。未验证：工具无法读取外部文档正文、匿名权限及真机页面加载；不声明协议合规已确认，未构建。下一步设备点击充值协议确认可访问和正确正文。

### 2026-11-25 充值问题反馈入口

用户追加充值页底部协议旁蓝色“充值遇到问题？”入口。已在原协议Wrap内增加仅金币充值显示的TextButton（蓝色#1890FF），通过AppNavigator打开既有FeedbackPage；会员页不显示。沿用Wrap支持窄屏换行，保留充值协议新链接与原购买行为。涉及profile_shop_page.dart。实现完成，下一步tester检查点击目的页、会员不显示及窄屏；未做设备视觉验收或构建。

## 2026-12-02 VIP 标识与会员入口双态

范围：Figma `4039:14657` 下会员中心 `4039:14111`、友伴昵称 `4039:14251`、活动 `4039:14427`、我的 `4039:14669`。已读取各节点高保真上下文及截图。第五项权益为“增加活动热度”，排在权益卡第三行左侧；卡片最小高度137。

已完成：ProfilePage按当前auth账号的购买权益及到期时间显示昵称VIP标识；有效会员入口使用黄色卡与棕色“续费订阅”按钮，未开通/已到期保留“前往开通”，两者进入既有会员中心。VipBadge复用Figma原图（4039:14253，41.613×16），活动标题和友伴昵称展示橙色及标识。原图658×253，比例匹配。会员卡及按钮原SVG为343×69、76×30，对应布局槽位69.h、76.w×30.h，已由pubspec的assets/profile目录打包。

首页MockServer仅对预置目录按稳定ID哈希取模3分配，活动8/24、友伴6/20（排除本人前），筛选/刷新保持稳定；新发布内容不随机授予会员。HomeActivityModel、HomeCompanionModel增加可选isVip，旧JSON默认false、序列化和copyWith保留。未修改购买、发放或真实服务。涉及profile_page、profile_shop_page、首页两卡、HomeMockServer、两模型及shared VipBadge和三份profile资源。

验证：Dart格式化及同范围Dart analyze无问题；git diff --check通过。Flutter analyze因SDK缺少旧名analysis_server.dart.snapshot无法运行，改用SDK自带dart analyze。现有首页/个人资料/购买3个测试文件启动失败（0通过，3个加载失败），缺少darwin-x64/flutter_tester，见[专项记录](../testing/vip-2026-12-02.md)。未完成：本次无已知代码待办；未验证：原生视觉、会员购买返回后的双态设备操作、构建和测试用例执行。下一步恢复Flutter宿主测试组件后重跑专项命令，在设备检查非会员/有效会员/已过期三态及长昵称。

## 2026-12-21 会员按钮重查商品

- 会员中心已接入「立即开通」重查。业务账号及交易前置条件满足时，选中档位未加载或 StoreKit 不可用也可以点击。点击期间显示查询状态并防重复提交。查到原选中档位后，同一次点击接着调用现有 Apple 购买流程。退出页面、切换套餐或业务账号、出现未完成交易时，中止自动发起。
- App Store 未返回所选商品、商品类型不匹配、查询失败或商店不可用时，在按钮上方显示对应原因。查询结束后可再次点击。金币充值继续使用既有购买入口。涉及 `profile_shop_page.dart` 和 `apple_purchase_controller.dart`，无商品 ID 或数据契约变更。
- 已完成客户端交互与自动化回归。macOS 定向支付及本机账本测试 33/33 通过，静态分析与格式检查通过。命令、范围与真机下一步见 [本轮支付验证](../testing/apple-iap-local-2026-11-18.md#2026-12-21-会员按钮重查回归)。

### 2026-12-21 选中套餐缺失时自动补查

会员中心进入页面、恢复前台或选中缺失的套餐时，商品查询以当前选中档位为准。若查询已返回其他商品但缺少选中套餐，会等待约 0.5 秒和 1 秒自动补查，单轮最多查询 3 次。已有启动查询在运行时，页面先等结果，再按当前档位补查。补查恢复后等待用户点击购买。仍未返回时保持「立即开通」可重试，并在按钮上方提示原因。识别到商品类型不符时直接提示类型问题。涉及 `profile_shop_page.dart`、`apple_purchase_controller.dart`，不涉及商品 ID 或数据契约。实现及定向回归已完成，iPhone 真机沙盒仍待验证。见[回归记录](../testing/apple-iap-local-2026-11-18.md#2026-12-21-选中套餐自动补查回归)。

### 2026-12-21 金币余额与会员卡标题

金币余额卡统一显示「金币余额」，会员卡统一显示「友伴聊 VIP」。本条覆盖历史沙盒标题附带「测试」的展示规则。变更仅在 `profile_shop_page.dart`，账本继续按 Production、Sandbox 和 Xcode 分区。已完成 UI 文案调整。macOS 支付与账本定向测试 35/35 通过，含两个页面读取 Sandbox 权益时的标题断言，定向静态分析和格式检查通过。未重新打包或在 iPhone 验证标题。下一步随充值修复包核对真机文案及支付流程。

## 2026-12-25 Guideline 1.1.6「苹果支付」文案整改

- 范围：App Store 审核反馈 Guideline 1.1.6（In-App Purchase 商品被误标为 Apple Pay）。
- 决策与变更：移除 4 处用户可见的「苹果支付」文案及 1 处「等待苹果确认付款」文案，避免被理解为 Apple Pay；发起购买时改为静默（按钮已显示 `处理中…` 且禁用），不可用、非 iOS 与等待确认提示改为中性的购买/应用内购买表达。涉及 `lib/features/purchases/presentation/providers/apple_purchase_controller.dart` 与 `lib/features/user/presentation/pages/profile_shop_page.dart`，不涉及商品 ID、交易逻辑或数据契约。
  - `正在连接苹果支付` → `_emit()`（不显示文字）
  - `当前无法使用苹果支付` → `应用内购买暂不可用，请稍后重试`
  - `苹果支付仅支持 iOS`（两处）→ `当前平台暂不支持应用内购买`
  - `等待苹果确认付款` → `等待确认购买`
  - 其余 `苹果商店` / `App Store` / `Apple` 提示文案也统一简化为中性文案（如 `无法查询所选套餐，请检查网络后重试`、`正在加载商品…`、`暂未获取到所选套餐…`、`交易还未同步，请重试确认` 等），同步更新 `test/apple_purchase_test.dart` 两处断言。
- 已完成：上述源码修改；`grep` 确认 `lib/` 与 `ios/Runner/` 无残留 `Apple Pay` / `苹果支付`；在 Flutter 3.35.7 与 Flutter 3.44.0 下 `flutter test test/apple_purchase_test.dart test/local_purchase_fulfillment_test.dart` 均 39/39 通过；`dart analyze` 两文件无问题；Flutter 3.44.0（`/opt/homebrew/bin/flutter`）下 `flutter build ios --simulator --debug` 构建通过（`build/ios/iphonesimulator/Runner.app`，同时引入 SwiftPM 工程配置与依赖锁定更新）。
- 未完成（外部人工核查）：App Store Connect 元数据（应用描述、宣传文本、截图、6 个内购商品显示名称与说明、审核备注 Review Notes）及在线《用户充值协议》文档（`https://docs.qq.com/doc/DYUtKYWJCTkZCZXdL`）需人工确认并移除任何 `Apple Pay` / 「苹果支付」字样。
- 未验证：未做 Release 签名归档、未在真机复测文案展示、未重提审核。
- 下一步：人工完成 App Store Connect 与在线协议核查后，重新构建上传并回复审核。
