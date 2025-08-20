# =========================
# Dev Container Makefile
# =========================

# ---- 공통 유틸 ----
SHELL := /bin/bash
trim = $(strip $(1))

# ---- 이미지/컨테이너 식별자 ----
REGISTRY        ?=                 # 예: 10.0.1.150:5000
IMAGE_NAME      ?= personal        # 프로젝트별로 바꾸세요
TAG             ?= v0.1.0

REGISTRY_CLEAN   := $(call trim,$(REGISTRY))
IMAGE_NAME_CLEAN := $(call trim,$(IMAGE_NAME))
TAG_CLEAN        := $(call trim,$(TAG))

IMAGE := $(if $(REGISTRY_CLEAN),$(REGISTRY_CLEAN)/,)$(IMAGE_NAME_CLEAN):$(TAG_CLEAN)

# ---- 실행 설정 ----
CONTAINER_NAME  ?= $(IMAGE_NAME_CLEAN)
HOSTNAME        ?= $(IMAGE_NAME_CLEAN)
WORKDIR         ?= /workspace
MOUNT_SRC       ?= $(shell pwd)                # 현재 디렉토리
MOUNTS          ?= -v $(MOUNT_SRC):$(WORKDIR)

# 포트 예시: PORTS="-p 8080:8080 -p 3000:3000"
PORTS           ?=
ENV_FILE        ?= .env

# ---- UID/GID 자동 보정: 호스트가 root(0)이면 1000으로 대체 ----
HOST_UID := $(shell id -u)
HOST_GID := $(shell id -g)
UID      ?= $(if $(filter 0,$(HOST_UID)),1000,$(HOST_UID))
GID      ?= $(if $(filter 0,$(HOST_GID)),1000,$(HOST_GID))

USERNAME        ?= dev
BASE_IMAGE      ?= ubuntu:22.04

# ---- 빌드/런 옵션 ----
DOCKER_BUILD_OPTS ?= --build-arg BASE_IMAGE=$(BASE_IMAGE) \
                     --build-arg UID=$(UID) --build-arg GID=$(GID) \
                     --build-arg USERNAME=$(USERNAME)

DOCKER_RUN_OPTS   ?= --name $(CONTAINER_NAME) --hostname $(HOSTNAME) -it --rm \
                     -w $(WORKDIR) $(MOUNTS) $(PORTS)

# .env 주입
ifeq (,$(wildcard $(ENV_FILE)))
ENV_ARG :=
else
ENV_ARG := --env-file $(ENV_FILE)
endif

.PHONY: help
help:
	@echo "======================================"
	@echo " 🚀 Dev Container Makefile Help"
	@echo "======================================"
	@echo ""
	@echo "Usage: make <target> [VAR=VALUE ...]"
	@echo ""
	@echo "Targets:"
	@echo "  build                - 이미지 빌드"
	@echo "      예: make build"
	@echo "      예: make build TAG=v1.2.3 IMAGE_NAME=my-dev-env"
	@echo ""
	@echo "  rebuild              - 캐시 없이 강제 빌드"
	@echo "      예: make rebuild"
	@echo ""
	@echo "  run                  - 컨테이너 실행 (현재 디렉토리 → /workspace 마운트)"
	@echo "      예: make run"
	@echo "      예: make run PORTS=\"-p 8080:8080 -p 3000:3000\""
	@echo ""
	@echo "  bash                 - 실행 중 컨테이너에 접속, 없으면 새로 실행"
	@echo "      예: make bash"
	@echo ""
	@echo "  stop                 - 실행 중인 컨테이너 정지"
	@echo "      예: make stop"
	@echo ""
	@echo "  rm                   - 컨테이너 삭제(정지 포함)"
	@echo "      예: make rm"
	@echo ""
	@echo "  logs                 - 컨테이너 로그 팔로우"
	@echo "      예: make logs"
	@echo ""
	@echo "  tag NEW_TAG=...      - 이미지에 새 태그 부여"
	@echo "      예: make tag NEW_TAG=v0.2.0"
	@echo ""
	@echo "  retag OLD=... NEW=... - 기존 태그를 새 태그로 변경"
	@echo "      예: make retag OLD=v0.1.0 NEW=v0.2.0"
	@echo ""
	@echo "  commit NEW_TAG=...   - 실행중 컨테이너 상태를 새 이미지로 저장"
	@echo "      예: make commit NEW_TAG=dev-snap-2025-08-20"
	@echo ""
	@echo "  push REGISTRY=...    - 이미지 레지스트리로 푸시"
	@echo "      예: make push REGISTRY=10.0.1.150:5000"
	@echo ""
	@echo "  save TAR=...         - 이미지를 tar 파일로 저장"
	@echo "      예: make save TAR=dev-env.tar"
	@echo ""
	@echo "  load TAR=...         - tar 파일에서 이미지 로드"
	@echo "      예: make load TAR=dev-env.tar"
	@echo ""
	@echo "======================================"
	@echo "Variables:"
	@echo "  REGISTRY       - 레지스트리 (예: 10.0.1.150:5000)"
	@echo "  IMAGE_NAME     - 이미지 이름 또는 네임스페이스/레포"
	@echo "  TAG            - 태그 (default: v0.1.0)"
	@echo "  CONTAINER_NAME - 컨테이너 이름 (default: IMAGE_NAME)"
	@echo "  PORTS          - 포트 매핑 (예: \"-p 8080:8080 -p 3000:3000\")"
	@echo "  MOUNTS         - 볼륨 (default: 현재 디렉토리 → /workspace)"
	@echo "  ENV_FILE       - 환경변수 파일 (default: .env)"
	@echo "  UID/GID        - 호스트가 0이면 자동으로 1000으로 대체"
	@echo "======================================"

# ---- 빌드 ----
.PHONY: build
build:
	@echo "==> Building $(IMAGE)"
	docker build $(DOCKER_BUILD_OPTS) -t "$(IMAGE)" -f Dockerfile .

.PHONY: rebuild
rebuild:
	@echo "==> Rebuilding (no-cache) $(IMAGE)"
	docker build --no-cache $(DOCKER_BUILD_OPTS) -t "$(IMAGE)" -f Dockerfile .

# ---- 실행/접속 ----
.PHONY: run
run:
	@echo "==> Running $(CONTAINER_NAME) from $(IMAGE)"
	docker run $(DOCKER_RUN_OPTS) $(ENV_ARG) "$(IMAGE)"

.PHONY: bash
bash:
	@if docker ps --format '{{.Names}}' | grep -q '^$(CONTAINER_NAME)$$'; then \
		echo "==> Exec into running container $(CONTAINER_NAME)"; \
		docker exec -it $(CONTAINER_NAME) bash; \
	else \
		echo "==> Container not running. Starting new one."; \
		$(MAKE) run; \
	fi

.PHONY: logs
logs:
	docker logs -f $(CONTAINER_NAME)

.PHONY: stop
stop:
	- docker stop $(CONTAINER_NAME) >/dev/null 2>&1 || true

.PHONY: rm
rm: stop
	- docker rm $(CONTAINER_NAME) >/dev/null 2>&1 || true

# ---- 태깅/커밋/푸시 ----
.PHONY: tag
tag:
	@if [ -z "$(NEW_TAG)" ]; then \
	  echo "Usage: make tag NEW_TAG=v0.2.0"; exit 1; \
	fi
	@echo "==> Tagging $(IMAGE_NAME_CLEAN):$(TAG_CLEAN) -> $(IMAGE_NAME_CLEAN):$(NEW_TAG)"
	docker tag "$(IMAGE_NAME_CLEAN):$(TAG_CLEAN)" "$(IMAGE_NAME_CLEAN):$(NEW_TAG)"
ifneq ($(REGISTRY_CLEAN),)
	docker tag "$(IMAGE_NAME_CLEAN):$(NEW_TAG)" "$(REGISTRY_CLEAN)/$(IMAGE_NAME_CLEAN):$(NEW_TAG)"
endif

.PHONY: retag
retag:
	@if [ -z "$(OLD)" ] || [ -z "$(NEW)" ]; then \
	  echo "Usage: make retag OLD=v0.1.0 NEW=v0.2.0"; exit 1; \
	fi
	docker tag "$(IMAGE_NAME_CLEAN):$(OLD)" "$(IMAGE_NAME_CLEAN):$(NEW)"

.PHONY: commit
commit:
	@if [ -z "$(NEW_TAG)" ]; then \
	  echo "Usage: make commit NEW_TAG=v0.2.0"; exit 1; \
	fi
	@if ! docker ps --format '{{.Names}}' | grep -q '^$(CONTAINER_NAME)$$'; then \
	  echo "Container '$(CONTAINER_NAME)' is not running."; exit 2; \
	fi
	@echo "==> Commit running container $(CONTAINER_NAME) -> $(IMAGE_NAME_CLEAN):$(NEW_TAG)"
	docker commit "$(CONTAINER_NAME)" "$(IMAGE_NAME_CLEAN):$(NEW_TAG)"
ifneq ($(REGISTRY_CLEAN),)
	docker tag "$(IMAGE_NAME_CLEAN):$(NEW_TAG)" "$(REGISTRY_CLEAN)/$(IMAGE_NAME_CLEAN):$(NEW_TAG)"
endif

.PHONY: push
push:
ifneq ($(REGISTRY_CLEAN),)
	docker push "$(REGISTRY_CLEAN)/$(IMAGE_NAME_CLEAN):$(TAG_CLEAN)"
else
	@echo "REGISTRY is empty; skip push."
endif

# ---- 아카이브 ----
.PHONY: save
save:
	@if [ -z "$(TAR)" ]; then echo "Usage: make save TAR=img.tar"; exit 1; fi
	docker save -o "$(TAR)" "$(IMAGE)"

.PHONY: load
load:
	@if [ -z "$(TAR)" ]; then echo "Usage: make load TAR=img.tar"; exit 1; fi
	docker load -i "$(TAR)"
