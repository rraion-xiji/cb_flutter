# CB Flutter

Flutter 版 `CB Lock Portal`，已从原先 `ref` 目录中的网页迁移到原生 App。

## 已迁移功能

- 账号系统
  - 注册
  - 登录
  - 登出
  - 注销账号
  - DOM / SUB 绑定关系编辑
  - 会话本地持久化
- DOM 工作台
  - 查看绑定的 SUB
  - 设置自动开锁时间
  - 立即开锁
  - 给 SUB 留言
  - 倒计时环显示
  - 设备在线状态显示
- SUB 工作台
  - 查看绑定的 DOM
  - 查看 DOM 留言
  - 倒计时环显示
  - 设备在线状态显示
  - 蓝牙扫描
  - 蓝牙连接
  - 每秒向蓝牙特征发送当前锁状态 JSON
- 关系图
  - App 内关系图页面
  - 显示 DOM -> SUB 单向关系
  - 支持缩放、平移、拖动节点
- Worker 配置
  - App 内可直接设置 Cloudflare Worker Base URL

## 当前项目结构

- `lib/main.dart`
  - 当前整个 App 主实现
  - 包含 UI、状态管理、HTTP 请求、蓝牙同步、关系图
- `android/app/src/main/AndroidManifest.xml`
  - 已加入联网和蓝牙相关权限
- `test/widget_test.dart`
  - 最小 smoke test

## App 依赖

- `http`
- `shared_preferences`
- `flutter_blue_plus`

注意：

- 当前蓝牙实现使用 `flutter_blue_plus`
- 代码中连接时使用的是 `License.nonprofit`
- 如果你的项目属于商业用途或公司内部正式商用，需要改成合法的商业授权方案，或者替换为别的 BLE 包

## 现在如何运行

```powershell
flutter pub get
flutter run
```

已经验证通过：

- `flutter analyze`
- `flutter test`
- `flutter build apk --debug`

Debug APK 输出路径：

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## 你的 Cloudflare Worker 接下来要做什么

Flutter 端现在默认依赖这些接口，新的 Worker 需要保持兼容：

- `POST /api/register`
- `POST /api/login`
- `POST /api/logout`
- `GET /api/me`
- `GET /api/users`
- `PATCH /api/account/profile`
- `DELETE /api/account`
- `GET /api/planet`
- `POST /api/device-status`
- `GET /api/state?mode=dom_control`
- `POST /api/state?mode=dom_control`
- `GET /api/state?mode=sub_view`

## Worker 返回数据要求

### `GET /api/me`

```json
{
  "user": {
    "id": 1,
    "account": "dom001",
    "dom": "",
    "sub": "sub001"
  }
}
```

### `GET /api/users`

```json
{
  "users": [
    { "account": "dom001", "dom": "", "sub": "sub001" },
    { "account": "sub001", "dom": "dom001", "sub": "" }
  ]
}
```

### `GET /api/state?...`

```json
{
  "user": {
    "id": 2,
    "account": "sub001",
    "dom": "dom001",
    "sub": ""
  },
  "actor": {
    "id": 1,
    "account": "dom001",
    "dom": "",
    "sub": "sub001"
  },
  "locked": true,
  "unlockTime": "2026-06-27T14:30:00.000Z",
  "scheduledAt": "2026-06-27T13:30:00.000Z",
  "remainingTime": "00:52:11",
  "domMessage": "message from dom",
  "deviceOnline": true
}
```

### `GET /api/planet`

```json
{
  "nodes": [
    { "id": "dom001", "label": "dom001", "dom": "", "sub": "sub001" },
    { "id": "sub001", "label": "sub001", "dom": "dom001", "sub": "" }
  ],
  "links": [
    { "source": "dom001", "target": "sub001" }
  ]
}
```

## App 内 Base URL 如何设置

进入 App 后：

1. 右上角点设置
2. 输入 Worker 完整地址
3. 例如：

```text
https://your-worker.your-subdomain.workers.dev
```

保存后即可登录和调用接口。

## 蓝牙发送内容

SUB 连接蓝牙设备后，App 会每秒向特征 UUID `0000ff01-0000-1000-8000-00805f9b34fb` 写入 JSON。

服务 UUID：

```text
000000ff-0000-1000-8000-00805f9b34fb
```

写入 JSON 结构：

```json
{
  "account": "sub001",
  "dom": "dom001",
  "sub": "",
  "locked": true,
  "unlockTime": "2026-06-27T14:30:00.000Z",
  "remainingTime": "00:52:11",
  "domMessage": "message from dom",
  "source": "sub",
  "sentAt": "2026-06-27T13:37:49.000Z"
}
```

## 后续建议

建议你下一步做这几件事：

1. 新建 Cloudflare Worker，并保持上面的 API 契约。
2. 把原 `worker.js` 的数据库逻辑迁过去，尤其是用户、会话、锁状态、设备状态、关系图接口。
3. 在真机里填入新的 Worker 地址，验证注册、登录、DOM/SUB 绑定、倒计时和蓝牙发送。
4. 如果准备正式商用，评估 `flutter_blue_plus` 的授权要求。
