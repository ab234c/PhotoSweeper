# PhotoSweeper · iOS 相册批量清理 App

一个**完全自用、纯本地**的 iOS 相册清理工具：网格浏览全部照片与视频，按拍摄时间或文件体积排序、按类型筛选，多选后批量删除。

- 技术栈：SwiftUI + PhotoKit，最低 iOS 16.0
- 工程描述：XcodeGen（`project.yml`），不手写 `project.pbxproj`
- Bundle ID：`com.local.photosweeper`
- 编译方式：**GitHub Actions 云端 macOS 编译**，产出未签名 `PhotoSweeper.ipa`
- 安装方式：**Windows + Sideloadly 侧载**，无需任何 Mac 设备

---

## 一、功能清单

| 功能 | 说明 |
| --- | --- |
| 权限 | 首次启动请求 `readWrite` 完整读写权限；被拒后显示引导页，可一键跳系统设置；有限访问模式下提供「管理可访问照片」入口 |
| 浏览 | 相册全部照片与视频，三列瀑布流；视频显示时长角标；截图、实况照片带类型标识；每格右下角显示体积 |
| 排序 | 拍摄时间降序 / 升序、文件体积降序 / 升序，四种模式随时切换 |
| 筛选 | 全部 / 仅照片 / 仅视频 / 仅截图 / 仅实况照片 |
| 多选 | 点击切换选中态，选中显示渐变描边 + 勾选遮罩 + 缩放回弹；支持「全选当前筛选结果」「清空」 |
| 底部栏 | 毛玻璃材质，实时显示已选数量与已选总体积（自动 B/KB/MB/GB） |
| 删除 | `performChanges` + `PHAssetChangeRequest.deleteAssets` 批量删除，带二次确认弹窗，成功后有列表收缩动画并自动刷新、清除选中态 |
| 体积缓存 | 首次扫描把每项字节数写入 Application Support 下的 JSON，后续启动只增量扫描新增资源；设置页可手动清空并重扫 |
| 进度 | 扫描阶段顶部显示「正在统计文件大小 x/y」与进度条，不白屏 |

### 体积读取的实现细节（重要）

```
主路径：PHAssetResource.assetResources(for: asset)
        → resource.value(forKey: "fileSize") as? Int64   // KVC 非公开接口
降级路径：pixelWidth × pixelHeight 估算，UI 上显示为「≈ 12.3 MB」
```

`fileSize` 是**非公开 KVC 键**，App Store 审核会拒绝。本项目定位为**自签名调试安装**（Sideloadly / 免费 Apple ID），不上架、不分发。若你将来要上架，需要把 `AssetSizeResolver` 换成公开可用的方案（例如导出资源数据后统计字节数，速度会明显变慢）。

---

## 二、目录结构

```
PhotoSweeper/
├── .github/
│   └── workflows/
│       └── build.yml                 # GitHub Actions：云编译 + 打包 ipa + artifact
├── .gitignore
├── project.yml                       # XcodeGen 工程描述
├── README.md                         # 本文档
└── PhotoSweeper/
    ├── Info.plist                    # 相册权限、启动屏、深色样式
    ├── App/
    │   └── PhotoSweeperApp.swift     # @main 入口
    ├── Models/
    │   ├── MediaItem.swift           # 单项资源模型
    │   ├── SortOption.swift          # 4 种排序
    │   └── FilterOption.swift        # 5 种筛选
    ├── Services/
    │   ├── PhotoLibraryService.swift # 权限 + 资源枚举 + 体积解析
    │   ├── SizeCacheStore.swift      # JSON 体积缓存
    │   └── ThumbnailProvider.swift   # 缩略图请求 + 预取
    ├── ViewModels/
    │   └── LibraryViewModel.swift    # 状态中枢：加载/排序/筛选/选中/删除
    ├── Views/
    │   ├── RootView.swift            # 授权状态分流
    │   ├── StateViews.swift          # 引导页 / 占位 / 空状态
    │   ├── TopBarView.swift          # 标题栏 + 筛选胶囊组 + 排序菜单
    │   ├── GalleryView.swift         # 三列瀑布流 + 扫描进度
    │   ├── AssetCell.swift           # 网格单元
    │   ├── BottomActionBar.swift     # 毛玻璃底部栏
    │   └── SettingsView.swift        # 设置页
    ├── Support/
    │   ├── Theme.swift               # 配色与圆角常量
    │   └── ByteFormatter.swift       # 体积/时长格式化
    └── Resources/
        └── Assets.xcassets/          # 已内置 1024×1024 App 图标（AppIcon.appiconset/AppIcon1024.png）
```

---

## 三、Windows 用户完整上手流程（零 Mac）

> **建议把仓库设为 Public（公开）**。GitHub 免费账号每月有 2000 分钟 Actions 额度，但 macOS 机器按 **10 倍**扣减，即实际只有约 200 分钟；本项目一次构建约 5–8 分钟，私有仓库大约能跑 25 次就用完。公开仓库的 Actions 完全免费、不计额度。仓库里只有源码，不含任何个人数据。

### 第 0 步：准备清单

| 需要 | 说明 |
| --- | --- |
| 一个 Apple ID | 免费账号即可，**不需要**加入开发者计划（99 美元） |
| iPhone / iPad | iOS 16.0 及以上 |
| Windows 电脑 | 安装 iTunes（微软商店版）或仅装 Apple 驱动 |
| Sideloadly | Windows 版签名侧载工具，免费 |
| GitHub 账号 | 存放代码并使用 Actions 免费 macOS 编译 |

### 第 1 步：注册 / 准备 Apple ID

1. 如果还没有 Apple ID：打开 <https://appleid.apple.com> → 「创建你的 Apple ID」，填邮箱、密码、地区、手机号验证。
2. **强烈建议为自签名单独准备一个 Apple ID**，避免用主账号给来路不明的 ipa 签名。
3. 在该 Apple ID 上**开启双重认证**（Apple 现在强制要求，Sideloadly 登录时需要输入 6 位验证码）。
4. 记住这个账号密码，后面 Sideloadly 会用它做「个人免费签名」。

> 免费 Apple ID 的限制：签名有效期 **7 天**，最多同时存在 **3 个**自签名 App，无需付费但需要每 7 天重签一次。

### 第 2 步：把工程推到自己的 GitHub 仓库

在 Windows 上用 Git 或 GitHub Desktop 均可：

```powershell
# 进入本项目目录（包含 .github、project.yml、PhotoSweeper 的那一层）
cd PhotoSweeper
git init
git add .
git commit -m "init PhotoSweeper"
git branch -M main
git remote add origin https://github.com/<你的用户名>/PhotoSweeper.git
git push -u origin main
```

> `.gitignore` 已忽略 `*.xcodeproj`，只上传源码与 `project.yml`，工程文件由 Actions 现场生成。

### 第 3 步：触发云端编译

1. 打开仓库页面 → 顶部 **Actions** 标签页。
2. 左侧选 **Build Unsigned IPA**。
3. 右侧点 **Run workflow** → 分支选 `main` → 点绿色 **Run workflow**。
   （推送到 `main` / `master` 也会自动触发。）
4. 等待约 5–10 分钟，任务变绿勾。展开步骤可看到：
   - `Install XcodeGen`：安装 XcodeGen
   - `Generate Xcode project`：`xcodegen generate`
   - `Archive (unsigned)`：`xcodebuild archive`，带 `CODE_SIGNING_ALLOWED=NO`
   - `Package IPA`：把 `.app` 放进 `Payload/` 并 zip 成 `PhotoSweeper.ipa`
   - `Upload IPA`：上传 artifact

### 第 4 步：下载 ipa

1. 进入这次 workflow 运行详情页，页面底部 **Artifacts** 区域。
2. 点击 **PhotoSweeper-ipa** 下载，得到一个 `.zip`。
3. 解压后得到 **`PhotoSweeper.ipa`**（GitHub 会把 artifact 再压一层 zip，这是正常的）。

> Artifact 保留 30 天，过期需重新跑一次 workflow。

### 第 5 步：安装 Sideloadly 并准备驱动

1. 打开 <https://sideloadly.io> 下载 Windows 版安装包并安装。
2. 安装 iTunes：微软商店搜索 **iTunes**，或从 Apple 官网下载 Windows 版 iTunes。
   Sideloadly 依赖其中的 `Apple Mobile Device Support` 驱动。
3. 数据线连接 iPhone，手机端弹出「要信任此电脑吗」→ 点**信任**并输入锁屏密码。
4. 若 Sideloadly 顶部显示不出设备（iDevice 为灰色），按顺序排查：
   - 换一根**能传数据**的线（很多充电线没有数据线芯）
   - 打开 iTunes 确认能识别设备后再回到 Sideloadly
   - 安装 [Apple Devices](https://apps.microsoft.com/detail/9np83lwlpz9k) 应用替代 iTunes
   - 关闭其他占用设备的软件（爱思助手、iMazing 等）

### 第 6 步：用 Sideloadly 签名安装

1. 打开 Sideloadly。
2. **IPA 文件**：拖入或点选 `PhotoSweeper.ipa`。
3. **Apple ID**：填第 1 步准备好的 Apple ID。
4. 勾选 **Sideload with Apple ID / Normal Install**（默认即是）。
5. 点 **Start**，按提示输入 Apple ID 密码。
6. 若弹出双重认证，输入手机上收到的 6 位验证码。
7. 日志出现 `Done.` 即安装完成，桌面出现 App。

> 如果报 `Provision.cpp:81` / `Unable to add device`：说明该 Apple ID 已有 3 个自签名 App 占满额度，去「设置 → 通用 → VPN与设备管理」删掉一个旧的，或在 Sideloadly 里勾选 `Remove App Extension` 后重试。
> 如果报 `Guru Meditation`：换 USB 口、换线、重启 Apple Mobile Device 服务（`services.msc` → Apple Mobile Device Service）。

### 第 7 步：在 iPhone 上信任开发者证书

首次启动会提示「未受信任的开发者」：

1. 打开 **设置 → 通用 → VPN与设备管理**。
2. 在「开发者 App」下点你的 Apple ID。
3. 点 **信任 "xxx@xx.com"** → 确认信任。
4. 回到桌面打开 PhotoSweeper，授予相册完整访问权限即可使用。

### 第 8 步：7 天重签（免费 Apple ID 必做）

免费签名 7 天后会失效，点开 App 直接闪退。两种处理方式：

**方式 A（推荐，保留数据）**：直接用 Sideloadly 重新安装同一份 ipa，不要删除 App。
Sideloadly 会覆盖安装，App 内数据（含体积缓存）保留。

1. 每 7 天重复一次第 6 步。
2. 若 Sideloadly 提示签名冲突，先勾选 **Remove App Extension** 再开始。

**方式 B（成本更低，固定周期）**：在手机上开启「自动重签」不现实（需要付费证书或 AltStore 常驻），所以最简单的是**设一个 6 天一次的 Windows 提醒**，插线重签 1 分钟搞定。

> 想要「一次签名一年有效」，需要付费 Apple Developer 账号（99 美元/年），用 Sideloadly 登录付费账号签名即可，流程与上面完全一致。

---

## 四、本地编译（给有 Mac 的人看，可选）

```bash
brew install xcodegen
cd PhotoSweeper
xcodegen generate
open PhotoSweeper.xcodeproj
# 在 Xcode 里选自己的 Team，真机运行
```

命令行产出未签名 ipa：

```bash
xcodebuild archive \
  -project PhotoSweeper.xcodeproj \
  -scheme PhotoSweeper \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -archivePath build/PhotoSweeper.xcarchive \
  CODE_SIGNING_ALLOWED=NO

mkdir -p build/Payload
cp -R build/PhotoSweeper.xcarchive/Products/Applications/PhotoSweeper.app build/Payload/
cd build && zip -qry PhotoSweeper.ipa Payload
```

---

## 五、修改与扩展指引

| 想改的东西 | 改哪里 |
| --- | --- |
| 配色、圆角、渐变 | `Support/Theme.swift` |
| 列数 / 间距 / 单元格高度比例 | `Views/GalleryView.swift` 顶部常量与 `cellHeight(for:)` |
| 新增筛选类型（如全景、连拍） | `Models/FilterOption.swift` 加 case + `matches(_:)` |
| 新增排序（如按文件名） | `Models/SortOption.swift` 加 case + 比较器 |
| 体积估算系数 | `Services/PhotoLibraryService.swift` → `AssetSizeResolver` |
| 缓存文件名 / 目录 | `Services/SizeCacheStore.swift` |
| Bundle ID / 版本号 | `project.yml` 与 `Info.plist` |

改完 `project.yml` 后必须重新 `xcodegen generate`；改了 Swift 源码则不需要。

---

## 六、常见问题

**Q：Actions 编译报 `xcodegen: command not found`？**
A：workflow 里已用 `brew install xcodegen` 处理；若你自己克隆了仓库并删掉了那一步，请恢复。

**Q：Archive 报 `No signing certificate "iOS Development" found`？**
A：确认 `CODE_SIGNING_ALLOWED=NO` / `CODE_SIGNING_REQUIRED=NO` 都在 xcodebuild 参数里（workflow 已内置），并确认 `project.yml` 里没有强制 `DEVELOPMENT_TEAM`。

**Q：安装后点开闪退？**
A：九成是没做第 7 步的证书信任；其次检查 iOS 版本是否 ≥ 16.0；再检查是否 7 天签名过期。

**Q：App 里体积显示「≈」？**
A：说明该资源从 `fileSize` 取不到值，已按像素估算。iCloud 未下载的原图、部分第三方 App 写入的资源常见这种情况。

**Q：删除后相册还占空间？**
A：iOS 的删除会先进入「最近删除」，30 天后才真正释放。需要立即释放就打开「照片 → 相簿 → 最近删除」手动清空。

**Q：用免费账号会被封吗？**
A：自签名给**自己的设备**安装自用 App 是 Apple 允许的用途；但不要用它分发、不要签名来路不明的 ipa。免费账号签名的是你自己的 App，风险很低。

---

## 七、安全与合规说明

- 本 App **不含任何网络请求代码**，所有照片元数据、体积缓存均只存于设备本地 `Application Support`。
- 使用 `fileSize` KVC 属于**非公开接口**，仅适用于自签名调试场景；上架 App Store 会被拒审，本项目明确不用于分发。
- 删除操作通过系统 PhotoKit 完成，删除项进入系统「最近删除」，30 天内可恢复，不是不可逆擦除。
