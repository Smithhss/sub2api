.PHONY: build build-backend build-frontend test test-backend test-frontend test-frontend-critical
.PHONY: dev dev-stop docker-up docker-down switch-dev switch-docker status help

DEPLOY_DIR := deploy
ENV_FILE   := $(DEPLOY_DIR)/.env

FRONTEND_CRITICAL_VITEST := \
	src/i18n/__tests__/localeKeyCompleteness.spec.ts \
	src/api/__tests__/client.spec.ts \
	src/api/__tests__/tokenRefresh.spec.ts \
	src/api/__tests__/keys.bulkUpdate.spec.ts \
	src/composables/__tests__/useModelWhitelist.spec.ts \
	src/components/account/__tests__/OpenAIReferralCell.spec.ts \
	src/components/account/__tests__/OpenAIReferralCell.transport.spec.ts \
	src/components/account/__tests__/OpenAIQuotaResetCell.spark_shadow.spec.ts \
	src/constants/__tests__/platforms.spec.ts \
	src/components/account/__tests__/credentialsBuilder.platformCatalog.spec.ts \
	src/components/account/__tests__/CreateAccountModal.spec.ts \
	src/components/account/__tests__/EditAccountModal.spec.ts \
	src/components/account/__tests__/credentialsBuilder.spec.ts \
	src/components/account/__tests__/OpenCodeGoProtocolRulesEditor.spec.ts \
	src/components/keys/__tests__/BulkEditKeysModal.spec.ts \
	src/components/admin/user/__tests__/UserPlatformQuotaModal.spec.ts \
	src/views/user/__tests__/KeysView.spec.ts \
	src/api/__tests__/channelMonitorV2.spec.ts \
	src/views/auth/__tests__/LinuxDoCallbackView.spec.ts \
	src/views/auth/__tests__/WechatCallbackView.spec.ts \
	src/views/user/__tests__/PaymentView.spec.ts \
	src/views/user/__tests__/PaymentResultView.spec.ts \
	src/views/user/__tests__/ChannelStatusView.mode.spec.ts \
	src/components/user/profile/__tests__/ProfileInfoCard.spec.ts \
	src/components/user/profile/__tests__/ProfileIdentityBindingsSection.spec.ts \
	src/views/admin/__tests__/SettingsView.spec.ts \
	src/features/channel-monitor-v2/__tests__/designSystem.structure.spec.ts \
	src/features/channel-monitor-v2/__tests__/monitorFormat.spec.ts \
	src/features/channel-monitor-v2/__tests__/monitorZoom.spec.ts \
	src/components/admin/channel/__tests__/PricingEntryCard.modelDefaultPrice.spec.ts

# 一键编译前后端
build: build-backend build-frontend

# 编译后端（复用 backend/Makefile）
build-backend:
	@$(MAKE) -C backend build

# 编译前端（需要已安装依赖）
build-frontend:
	@pnpm --dir frontend run build

# 运行测试（后端 + 前端）
test: test-backend test-frontend

test-backend:
	@$(MAKE) -C backend test

test-frontend:
	@pnpm --dir frontend run lint:check
	@pnpm --dir frontend run typecheck
	@$(MAKE) test-frontend-critical

test-frontend-critical:
	@pnpm --dir frontend exec vitest run $(FRONTEND_CRITICAL_VITEST)

# ============================================================
# 开发模式管理
# ============================================================

# 本地开发模式：仅启动数据库容器
# 启动后在两个新终端运行后端和前端
dev:
	docker compose -f $(DEPLOY_DIR)/docker-compose.localdev.yml --env-file $(ENV_FILE) up -d
	@echo ""
	@echo "=== 数据库已启动，请在两个新终端分别运行 ==="
	@echo "  后端：  cd backend && ./server"
	@echo "  前端：  cd frontend && pnpm dev"
	@echo "  访问：  http://localhost:3000"

# 停止本地开发环境（数据库 + 后端进程）
dev-stop:
	docker compose -f $(DEPLOY_DIR)/docker-compose.localdev.yml --env-file $(ENV_FILE) down
	@pkill -f "backend/server" 2>/dev/null; true
	@echo "本地开发环境已停止"

# Docker 完整部署（重新构建镜像 + 启动）
docker-up:
	docker compose -f $(DEPLOY_DIR)/docker-compose.dev.yml --env-file $(ENV_FILE) up -d --build
	@echo "Docker 部署完成，访问：http://localhost:8080"

# 停止 Docker 部署
docker-down:
	docker compose -f $(DEPLOY_DIR)/docker-compose.dev.yml --env-file $(ENV_FILE) down
	@echo "Docker 部署已停止"

# 从 Docker 模式一键切换到本地开发模式
switch-dev:
	@docker compose -f $(DEPLOY_DIR)/docker-compose.dev.yml --env-file $(ENV_FILE) down 2>/dev/null; true
	@$(MAKE) dev

# 从本地开发模式一键切换到 Docker 部署模式
switch-docker:
	@docker compose -f $(DEPLOY_DIR)/docker-compose.localdev.yml --env-file $(ENV_FILE) down 2>/dev/null; true
	@pkill -f "backend/server" 2>/dev/null; true
	@$(MAKE) docker-up

# 查看当前 sub2api 容器状态
status:
	@echo "=== 当前 sub2api 容器状态 ==="
	@docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null | grep -E "sub2api|NAMES" || echo "  无运行中的容器"
	@echo ""
	@echo "=== 端口占用 ==="
	@ss -tlnp 2>/dev/null | grep -E ":(3000|8080)" | awk '{print "  " $$0}' || echo "  3000/8080 均未占用"

# 显示可用命令
help:
	@echo "Sub2API 开发管理命令："
	@echo ""
	@echo "  本地开发模式（改代码用这个）："
	@echo "    make dev          启动数据库，提示如何启后端+前端"
	@echo "    make dev-stop     停止本地开发环境"
	@echo ""
	@echo "  Docker 完整部署模式（演示/验证用）："
	@echo "    make docker-up    构建镜像并启动所有容器"
	@echo "    make docker-down  停止 Docker 部署"
	@echo ""
	@echo "  一键切换："
	@echo "    make switch-dev     → 切换到本地开发模式"
	@echo "    make switch-docker  → 切换到 Docker 部署模式"
	@echo ""
	@echo "  其他："
	@echo "    make status       查看当前运行状态"
	@echo "    make build        编译前后端"
