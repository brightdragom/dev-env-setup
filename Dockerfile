# ./Dockerfile
ARG BASE_IMAGE=ubuntu:22.04
FROM ${BASE_IMAGE}

# (옵션) 사내 CA/미러가 있을 때만 사용하세요.
# 파일이 없으면 빌드가 실패하므로, 실제 사용할 때만 주석 해제하세요.
COPY ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY sources.list        /etc/apt/sources.list

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

# ----- 빌드 인자: 호스트 UID/GID로 컨테이너 사용자 생성 -----
ARG USERNAME=dev
ARG UID=1000
ARG GID=1000

# ----- 기본 유틸 & 빌드 도구 -----
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      bash-completion ca-certificates curl wget git jq \
      build-essential cmake pkg-config \
      vim nano less zip unzip \
      python3 python3-pip \
      net-tools iproute2 iputils-ping dnsutils \
      sudo tzdata locales && \
    rm -rf /var/lib/apt/lists/*

# 로캘(선택)
RUN locale-gen en_US.UTF-8 || true

# ----- 비루트 사용자 (안전/멱등) -----
# 호스트가 root(UID/GID=0)인 경우 Makefile이 1000으로 보정합니다.
# 혹시 직접 UID/GID=0을 넣더라도, 아래 로직은 충돌을 회피합니다.
RUN set -eux; \
    if [ "${UID}" = "0" ] || [ "${GID}" = "0" ]; then \
        echo "UID/GID indicates root on host; recommend using non-root (Makefile auto-fixes to 1000)."; \
    fi; \
    # 그룹 생성 (없을 때만)
    if ! getent group "${GID}" >/dev/null 2>&1; then \
        groupadd -g "${GID}" "${USERNAME}"; \
    fi; \
    # 사용자 생성 (없을 때만)
    if ! id -u "${USERNAME}" >/dev/null 2>&1; then \
        useradd -m -s /bin/bash -u "${UID}" -g "${GID}" "${USERNAME}"; \
    fi; \
    echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME}

# ----- 워크스페이스 -----
ENV WORKDIR=/workspace
WORKDIR ${WORKDIR}
RUN chown -R ${USERNAME}:${USERNAME} ${WORKDIR}

USER ${USERNAME}

# 편의: git 기본설정
RUN git config --global init.defaultBranch main && \
    git config --global pull.rebase false

# 필요한 언어나 SDK는 여기서 추가 (예: Node, Go, Java 등)
# RUN curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash - && sudo apt-get install -y nodejs

CMD [ "bash" ]
