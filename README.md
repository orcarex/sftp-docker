# Docker Compose SFTP Server

這個專案提供一個可直接部署的 SFTP 伺服器。

## 一鍵部署

直接執行：

```bash
./deploy.sh
```

這個指令會：

- 建立必要的資料夾
- 依照 `users.conf` 建立每個使用者的目錄
- 如果使用者還沒有公鑰，會自動產生一組本機 client key
- 依照 `users.conf` 產生每個使用者對應的掛載設定
- 強制重建並啟動 Docker Compose 服務

## 預設結構

- `users.conf`：多使用者設定
- `data/<user>/`：每個使用者的 home 目錄
- `data/<user>/upload/`：使用者可上傳檔案的資料夾
- `data/<user>/.ssh/keys/`：SSH 公鑰目錄
- `client-keys/<user>/`：自動產生的 client 私鑰與公鑰
- `hostkeys/`：持久化的 SSH host key
- `.generated/compose.users.yaml`：由部署腳本產生的使用者掛載設定

## 多使用者設定

`users.conf` 使用 `atmoz/sftp` 的格式：

```text
user:password[:e][:uid[:gid[:dir1[,dir2]...]]]
```

範例：

```text
alice::1001:1001:upload
bob::1002:1002:upload
```

空密碼代表不使用密碼登入，必須搭配 SSH 金鑰。

第一次執行 `./deploy.sh` 時，如果某個使用者的 `data/<user>/.ssh/keys/` 沒有任何 `.pub`，腳本會自動產生一組 `client-keys/<user>/id_ed25519`，並把對應的公鑰複製進去。
部署腳本也會根據 `users.conf` 產生對應的 compose override，讓每個使用者的 `upload/` 與 `.ssh/keys/` 子目錄掛到 `/home/<user>/...`。

## SSH 金鑰登入

將使用者的公開金鑰放在：

```text
data/<user>/.ssh/keys/*.pub
```

例如：

```bash
ssh-keygen -t ed25519 -f ~/.ssh/alice -N ''
cp ~/.ssh/alice.pub data/alice/.ssh/keys/
```

登入時使用：

```bash
sftp -P 2222 -i ~/.ssh/alice alice@localhost
```

## 需求

- Docker
- Docker Compose v2

## 停止

```bash
docker compose down
```

## 自訂連接埠

預設對外連接埠是 `2222`。如果要改成其他埠：

```bash
SFTP_PORT=2223 ./deploy.sh
```

## 檔案說明

- `compose.yaml`：Docker Compose 設定
- `deploy.sh`：一鍵部署腳本
- `users.conf`：實際使用的多使用者設定
- `users.conf.example`：設定範本
- `client-keys/`：由部署腳本自動產生的使用者登入私鑰
- `.generated/`：由部署腳本產生的 Compose override
- `scripts/persist-host-keys.sh`：保存 SSH host key，避免容器重建後 fingerprint 改變

## 備註

目前使用的 `atmoz/sftp:alpine` image 為 `linux/amd64`，所以在 Apple Silicon 或其他 ARM 主機上，Docker 會透過相容層執行。
