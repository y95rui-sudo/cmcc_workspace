# 云电脑 / 云手机保活面板（cloud 子模块）

整合自 [coultop/cloud-dashboard](https://github.com/coultop/cloud-dashboard)（MIT，许可证见 `cloud/LICENSE`），作为本项目子模块放在 `cloud/`：天翼云电脑、中国移动云电脑（和家亲/爱家）、中国移动云手机统一面板，保活心跳、自动开机守护、状态看板、话费只读查询。

与工具台本体（5500 端口）相互独立：独立容器、独立数据卷 `cloud-data`、独立口令，不共享账号池。

## 启动

```bash
./cloud-setup.sh                                  # 生成 .env 随机面板密码 + 导出口令（600 权限）
docker compose --profile cloud up -d --build      # 只启动云面板（工具台照常单独启动）
# 打开 http://127.0.0.1:8555 ，用 .env 里的 CLOUD_PANEL_PASSWORD 登录
```

不用 Docker 时也可本机直跑（需 Node 22 + Python3）：

```bash
cd cloud && CLOUD_PANEL_PASSWORD=你的强口令 EXPORT_PASS=另一随机口令 \
  CTYUN_DIR=$PWD/ctyun-dashboard CMCC_DIR=$PWD/cmcc-phone DATA_ROOT=$PWD/data \
  node deploy/boot.js
```

## 整合版安全修复（相对上游）

审计发现的风险已逐项修复：

1. **二维码本地生成**：上游把含一次性登录凭证的扫码登录二维码发给第三方 `api.qrserver.com` 生成图片。整合版改用本地 `qrcode.js`（MIT，Kazuhiko Arase）在浏览器内生成 SVG，凭证不出本机。
2. **默认登录墙**：上游面板默认免登录。整合版在 8555 网关加统一密码登录（`CLOUD_PANEL_PASSWORD` 必填，HttpOnly+SameSite=Strict 会话 Cookie、12 小时过期、5 次失败锁 5 分钟）；未设置密码时一律 503 拒绝（fail-closed）。云手机子面板的 `LOCAL_NOAUTH` 也改为默认关、显式 `=1` 才免登录。
3. **导出口令无默认值**：上游 compose 默认 `EXPORT_PASS=change-me`。整合版 compose 用 `${EXPORT_PASS:?}` 强制必填，`cloud-setup.sh` 生成随机值；未设置时导出/导入接口一律拒绝。
4. **PushPlus 改 HTTPS**：上游通知走明文 `http://www.pushplus.plus/send`，整合版改 `https://`。仍建议优先用微信中控等自有通道，不用就别配。
5. **只绑回环、只发布网关端口**：compose 只发布 `127.0.0.1:8555`，子面板 8566/8577 不发布（网关内部反代），删除了上游全网卡暴露的内层 compose 文件。需要局域网访问请自行加反代鉴权，不要直接改绑 `0.0.0.0`。
6. **资费库同步默认关**（`TARIFF_SYNC_HOURS=0`）：上游每 12 小时拉第三方公示资费；需要时设为 12。
7. **本地构建、不拉现成镜像**：compose 从 `./cloud` 本地 build，不使用上游预构建镜像，源码与运行一致。
8. `cloud/package.json` 声明 CommonJS，避免被工具台根目录的 ESM 配置影响。

## 残余风险（知情使用）

- `cloud/cmcc-phone/public/vendor/cloudphone-client.js` 是上游带来的压缩版云手机 Web SDK，无法逐行审计；不用云手机串流功能可不启用该部分。
- 凭证加密落盘，但密钥与密文同在数据卷，能读卷即可解密；`cloud-data` 卷和 `.env` 按凭证库保护，备份加密保管。
- 接口为逆向运营商官方 App 协议，平台改版可能失效，保活有风控收紧/封号风险，副卡先试。
- 配置导出文件含明文密码/token，只在可信环境导出。

## 目录

- `cloud/deploy/boot.js`：8555 网关（登录墙 + 反代 + 健康检查）
- `cloud/ctyun-dashboard/`：天翼云 / 移动云电脑面板（8566，内部）
- `cloud/cmcc-phone/`：移动云手机面板（8577，内部）
- `cloud/Dockerfile`：单容器三进程镜像
