.DEFAULT_GOAL := help

FLUTTER ?= flutter
DART ?= dart
PYTHON ?= python3
ENV ?= local
DEVICE ?=
DEFINES = --dart-define-from-file=config.json --dart-define=PICPAC_ENV=$(ENV)

.PHONY: help run release xcode splash check-config run-local run-prod release-local release-prod xcode-local xcode-prod

help:
	@echo 'make run-local / run-prod          启动前端（可加 DEVICE=设备ID）'
	@echo 'make release-local / release-prod  构建 iOS Release IPA'
	@echo 'make xcode-local / xcode-prod      生成 Xcode Release 配置'
	@echo 'make splash                        生成 iOS 和 Android 原生启动页'
	@echo '地址统一在 config.json 中维护；首次克隆请复制 config.example.json。'

splash:
	$(DART) run scripts/generate_splash.dart

check-config:
	@$(PYTHON) scripts/check_config.py "$(ENV)"

run: check-config
	$(FLUTTER) run $(DEFINES) $(if $(DEVICE),-d "$(DEVICE)")

release: check-config
	$(FLUTTER) build ipa --release $(DEFINES)

xcode: check-config
	$(FLUTTER) build ios --config-only --release $(DEFINES)

run-local release-local xcode-local:
	@$(MAKE) $(patsubst %-local,%,$@) ENV=local

run-prod release-prod xcode-prod:
	@$(MAKE) $(patsubst %-prod,%,$@) ENV=prod
