SHELL := /bin/bash
# Set APT_NONINTERACTIVE=1 for CI/test runs: apt/debconf never prompt.
# Default (unset/0) keeps config questions visible for humans.
APT_NONINTERACTIVE ?= 0
# setsid + </dev/null under sudo: detaches apt from the (absent) controlling
# terminal — without it, apt under pty-less ssh can receive SIGTTOU/SIGTSTP
# and freeze in 'T' state forever (seen repeatedly on fresh 24.04 VMs).
APT_FRONTEND = $(if $(filter 1,$(APT_NONINTERACTIVE)),DEBIAN_FRONTEND=noninteractive,) setsid
# Optional GitHub API auth: export GITHUB_TOKEN, or drop a token file at
# ~/.config/dotfiles/github_token (mode 0600), to raise the 60/hr
# unauthenticated api.github.com limit to 5000/hr. Empty = old behavior.
GITHUB_TOKEN ?= $(shell test -f ~/.config/dotfiles/github_token && cat ~/.config/dotfiles/github_token)
GH_CURL = $(if $(GITHUB_TOKEN),-H "Authorization: Bearer $(GITHUB_TOKEN)",)
swiss-knife: swiss-fzf swiss-console swiss-zsh fonts-swiss-knife
	@echo OK

swiss-fzf: zsh-fzf-repo install-console-fzf zsh-fzf
	@echo FZF OK

swiss-docker: install-docker-dry
	@echo docker ok

swiss-console: install-console-bat install-console-prettytyping install-console-diffsofancy install-console-fd install-console-greps install-console-ncdu install-console-yq install-ngrok install-direnv install-console-lazysuite
	@echo console ok

swiss-console-python: install-pipx-glances
	@echo python based console tools ok

swiss-ops: install-hashicorp-terraform install-terraform-docs install-hashicorp-vault install-hashicorp-packer
	@echo ops tools ok
	@echo if you need reverse engineering consider make install-terraformer

swiss-k8s: install-k8s-stern install-k8s-helm3-fixed install-k8s-deepmind-kapitan install-k8s-kubectl-ubuntu install-k8s-kubefwd install-k8s-popeye install-k8s-polaris install-k8s-kubespy install-k8s-kubectl-krew
	@echo k8s tools ok

swiss-zsh: zsh-alias-tips fonts-awesome-terminal-fonts fonts-source-code-pro
	@echo zsh extras ok

swiss-aws:  install-aws-key-importer install-aws-myaws
	@echo aws tools added

swiss-db: install-db-postgres-pgcli install-db-mysql-mycli
	@echo clients installed

swiss-upgrade: upgrade-kitty-terminal upgrade-nvm upgrade-pre-commit

swiss-pipx: install-pipx install-pipx-pgcli install-pipx-poetry install-pipx-papermill install-pipx-autorandr install-pipx-glances install-pipx-pre-commit install-pipx-nbdime install-pipx-nbstripout install-pipx-nitrokeyapp install-pipx-open-webui install-pipx-pynitrokey install-pipx-uv install-pipx-adr install-pipx-pandoc-mermaid-filter install-pipx-pandoc-plantuml-filter install-pipx-pipenv install-pipx-detect-secrets install-pipx-yamllint install-pipx-ansible-lint install-pipx-virtualenv install-pipx-toggl install-pipx-dotenv install-pipx-s-tui install-pipx-cfn-flip install-pipx-pygments install-ai-hf install-git-machete install-devops-cartography install-gnome-extensions-manager install-borg-borgmatic install-db-mysql-mycli install-db-cli-clickhouse
	pipx upgrade-all
	@echo pipx apps ok

# ZSH
zsh-fix-oh-my-zsh:
	@if [ -d "$(HOME)/dotfiles/oh-my-zsh" ] && [ ! -d "$(HOME)/dotfiles/oh-my-zsh/.git" ]; then \
		echo "oh-my-zsh exists but is not a git repo. Removing and recloning..."; \
		rm -rf $(HOME)/dotfiles/oh-my-zsh; \
		git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git $(HOME)/dotfiles/oh-my-zsh; \
		echo "oh-my-zsh fixed!"; \
	elif [ ! -d "$(HOME)/dotfiles/oh-my-zsh" ]; then \
		echo "oh-my-zsh does not exist. Cloning..."; \
		git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git $(HOME)/dotfiles/oh-my-zsh; \
	else \
		echo "oh-my-zsh is already a valid git repo."; \
	fi

zsh-fzf-repo:
	rm -rf ~/.fzf
	git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
# /ZSH

install-github-mcp-server:
	curl -sLo /tmp/github-mcp-server.tar.gz https://github.com/github/github-mcp-server/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/github/github-mcp-server/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/github-mcp-server_Linux_x86_64.tar.gz
	tar -xvzf /tmp/github-mcp-server.tar.gz -C /tmp
	mv /tmp/github-mcp-server $(HOME)/dotfiles/bin
	chmod +x $(HOME)/dotfiles/bin/github-mcp-server

install-zellij:
	curl -sLo /tmp/zellij.tar.gz https://github.com/zellij-org/zellij/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/zellij-org/zellij/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/zellij-x86_64-unknown-linux-musl.tar.gz
	tar -xvzf /tmp/zellij.tar.gz -C /tmp
	sudo mv /tmp/zellij /usr/local/bin
	sudo chmod +x /usr/local/bin/zellij

# Git Forge CLIs — gh (GitHub), glab (GitLab), tea (Gitea)
install-github-gh:
	curl -sLo /tmp/gh.tar.gz https://github.com/cli/cli/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/cli/cli/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/gh_$(shell curl -s $(GH_CURL) https://api.github.com/repos/cli/cli/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)_linux_amd64.tar.gz
	tar -xvzf /tmp/gh.tar.gz -C /tmp
	mv /tmp/gh_$(shell curl -s $(GH_CURL) https://api.github.com/repos/cli/cli/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)_linux_amd64/bin/gh $(HOME)/dotfiles/bin
	chmod +x $(HOME)/dotfiles/bin/gh

install-gitlab-glab:
	@set -euo pipefail; \
	TAG=$$(curl -fsSL "https://gitlab.com/api/v4/projects/gitlab-org%2Fcli/releases" | grep -o '"tag_name":"[^"]*"' | head -1 | cut -d'"' -f4); \
	if [ -z "$$TAG" ]; then echo "Failed to fetch glab tag from GitLab API"; exit 1; fi; \
	VERSION=$${TAG#v}; \
	echo "Installing glab $$TAG (linux_amd64)"; \
	curl -fsSL -o /tmp/glab.tar.gz "https://gitlab.com/gitlab-org/cli/-/releases/$$TAG/downloads/glab_$${VERSION}_linux_amd64.tar.gz"; \
	tar -xvzf /tmp/glab.tar.gz -C /tmp; \
	if [ -f /tmp/bin/glab ]; then mv /tmp/bin/glab $(HOME)/dotfiles/bin/glab; else mv /tmp/glab $(HOME)/dotfiles/bin/glab; fi; \
	chmod +x $(HOME)/dotfiles/bin/glab; \
	$(HOME)/dotfiles/bin/glab version; \
	rm -f /tmp/glab.tar.gz; \
	echo "glab installed to $(HOME)/dotfiles/bin/glab"

install-gitea-tea:
	@set -euo pipefail; \
	TAG=$$(curl -fsSL "https://gitea.com/api/v1/repos/gitea/tea/releases/latest" | sed -n 's/.*"tag_name":"\([^"]*\)".*/\1/p'); \
	if [ -z "$$TAG" ]; then echo "Failed to fetch tea tag from Gitea API"; exit 1; fi; \
	VERSION=$${TAG#v}; \
	echo "Installing tea $$TAG (linux_amd64)"; \
	curl -fsSL -o $(HOME)/dotfiles/bin/tea "https://gitea.com/gitea/tea/releases/download/$$TAG/tea-$$VERSION-linux-amd64"; \
	chmod +x $(HOME)/dotfiles/bin/tea; \
	$(HOME)/dotfiles/bin/tea --version; \
	echo "tea installed to $(HOME)/dotfiles/bin/tea"
	# Alternative bandwidth-saving variant (requires xz): curl -fsSL "https://gitea.com/gitea/tea/releases/download/$$TAG/tea-$$VERSION-linux-amd64.xz" | unxz > $(HOME)/dotfiles/bin/tea

install-forge-clis: install-github-gh install-gitlab-glab install-gitea-tea
	@echo "Forge CLIs installed: gh, glab, tea"

# CD CI local runners

install-cdci-gitlab-runner:
	sudo curl -sLo /usr/local/bin/gitlab-runner https://gitlab-runner-downloads.s3.amazonaws.com/latest/binaries/gitlab-runner-linux-amd64
	sudo chmod +x /usr/local/bin/gitlab-runner

install-cdci-gitlab-runner-service:
	sudo curl -sLo /usr/local/bin/gitlab-runner https://gitlab-runner-downloads.s3.amazonaws.com/latest/binaries/gitlab-runner-linux-amd64
	sudo chmod +x /usr/local/bin/gitlab-runner
	id -u gitlab-runner &>/dev/null || sudo useradd --comment 'GitLab Runner' --create-home gitlab-runner --shell /bin/bash
	sudo gitlab-runner stop 2>/dev/null; sudo gitlab-runner start || echo "runner start failed (unregistered) — binary+user installed"

install-cdci-circleci-runner:
#	curl -sLo /tmp/circleci.tar.gz https://github.com/CircleCI-Public/circleci-cli/releases/download/v0.1.10993/circleci-cli_0.1.10993_linux_amd64.tar.gz
	curl -sLo /tmp/circleci.tar.gz https://github.com/CircleCI-Public/circleci-cli/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/CircleCI-Public/circleci-cli/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/circleci-cli_$(shell curl -s $(GH_CURL) https://api.github.com/repos/CircleCI-Public/circleci-cli/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)_linux_amd64.tar.gz
	tar -xvzf /tmp/circleci.tar.gz -C /tmp
	rm -rf /tmp/circleci-cli /tmp/circleci-cli_* || true
	cd /tmp && (mv circleci-cli_* circleci-cli 2>/dev/null || true)
	mv /tmp/circleci-cli/circleci ~/dotfiles/bin/circleci 2>/dev/null || mv /tmp/circleci ~/dotfiles/bin/circleci
	chmod +x ~/dotfiles/bin/circleci


# /CD CI local runners


# CONSOLE TOOLS

install-tmuxinator:
	gem-install tmuxinator

install-shellcheck:
	curl -sLo /tmp/shellcheck.tar.xz https://github.com/koalaman/shellcheck/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/koalaman/shellcheck/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/shellcheck-v$(shell curl -s $(GH_CURL) https://api.github.com/repos/koalaman/shellcheck/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-).linux.x86_64.tar.xz
	tar -xJf /tmp/shellcheck.tar.xz -C /tmp
	mv /tmp/shellcheck-v$(shell curl -s $(GH_CURL) https://api.github.com/repos/koalaman/shellcheck/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/shellcheck $(HOME)/dotfiles/bin
	chmod +x $(HOME)/dotfiles/bin/shellcheck

install-trafficmirror:
	curl -sLo /tmp/trafficmirror.tar.gz https://github.com/rb3ckers/trafficmirror/releases/download/v$$(curl -s $(GH_CURL) https://api.github.com/repos/rb3ckers/trafficmirror/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/trafficmirror_$$(curl -s $(GH_CURL) https://api.github.com/repos/rb3ckers/trafficmirror/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)_linux_amd64.tar.gz
	tar -xvzf /tmp/trafficmirror.tar.gz -C /tmp
	mv /tmp/trafficmirror $(HOME)/dotfiles/bin
	chmod +x $(HOME)/dotfiles/bin/trafficmirror


# jsonnet processing tool
install-console-jsonnet: install-console-yq
	curl -sLo /tmp/jsonnet.tar.gz https://github.com/google/jsonnet/releases/download/v0.17.0/jsonnet-bin-v0.17.0-linux.tar.gz
	tar -xvzf /tmp/jsonnet.tar.gz -C /tmp
	cp /tmp/jsonnet ~/dotfiles/bin
	cp /tmp/jsonnetfmt ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/jsonnet ~/dotfiles/bin/jsonnetfmt

# jsonnet bundler
install-console-jb:
	curl -sLo ~/dotfiles/bin/jb https://github.com/jsonnet-bundler/jsonnet-bundler/releases/download/v0.6.0/jb-linux-amd64
	chmod +x ~/dotfiles/bin/jb

install-mysql-skeema:
	curl -sLo /tmp/skeema.tar.gz https://github.com/skeema/skeema/releases/download/v1.4.7/skeema_1.4.7_linux_amd64.tar.gz
	tar -xvzf /tmp/skeema.tar.gz -C /tmp
	cp /tmp/skeema ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/skeema

install-dbmate:
	curl -sLo ~/dotfiles/bin/dbmate https://github.com/amacneil/dbmate/releases/download/v2.23.0/dbmate-linux-amd64
	chmod +x ~/dotfiles/bin/dbmate

install-snyk:
	curl -sLo ~/dotfiles/bin/snyk https://github.com/snyk/cli/releases/download/v1.1109.0/snyk-linux
	chmod +x  ~/dotfiles/bin/snyk

# cat with syntax highlight https://github.com/sharkdp/bat
install-console-bat:
	curl -sLo /tmp/bat_0.25.0_amd64.deb https://github.com/sharkdp/bat/releases/download/v0.25.0/bat_0.25.0_amd64.deb
	sudo dpkg -i /tmp/bat_0.25.0_amd64.deb

install-console-lazysuite: install-console-lazygit install-console-lazydocker install-console-lazycli install-console-lazynpm
	echo "Done"

# https://github.com/jesseduffield/lazygit
install-console-lazygit:
	curl -sLo /tmp/lazygit.tar.gz https://github.com/jesseduffield/lazygit/releases/download/v0.61.1/lazygit_0.61.1_Linux_x86_64.tar.gz
	tar -xvzf /tmp/lazygit.tar.gz -C /tmp
	mv /tmp/lazygit ~/dotfiles/bin

install-console-lazydocker:
	curl -sLo /tmp/lazydocker.tar.gz https://github.com/jesseduffield/lazydocker/releases/download/v0.25.2/lazydocker_0.25.2_Linux_x86.tar.gz
	tar -xvzf /tmp/lazydocker.tar.gz -C /tmp
	mv /tmp/lazydocker ~/dotfiles/bin

install-console-lazycli:
	curl -sLo /tmp/lazycli.tar.gz https://github.com/jesseduffield/lazycli/releases/download/v0.1.15/lazycli-linux-x64.tar.gz
	tar -xvzf /tmp/lazycli.tar.gz -C /tmp
	mv /tmp/lazycli ~/dotfiles/bin

install-console-lazynpm:
	curl -sLo /tmp/lazynpm.tar.gz https://github.com/jesseduffield/lazynpm/releases/download/v0.1.4/lazynpm_0.1.4_Linux_x86_64.tar.gz
	tar -xvzf /tmp/lazynpm.tar.gz -C /tmp
	mv /tmp/lazynpm ~/dotfiles/bin

install-console-osc:
	curl -sLo /tmp/osc.tar.gz https://github.com/theimpostor/osc/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/theimpostor/osc/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/osc_Linux_x86_64.tar.gz
	tar -xvzf /tmp/osc.tar.gz -C /tmp
	mv /tmp/osc $(HOME)/dotfiles/bin
	chmod +x $(HOME)/dotfiles/bin/osc
	rm -f /tmp/osc.tar.gz

install-git-revdiff:
	curl -sLo /tmp/revdiff.tar.gz https://github.com/umputun/revdiff/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/umputun/revdiff/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/revdiff_$(shell curl -s $(GH_CURL) https://api.github.com/repos/umputun/revdiff/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)_linux_amd64.tar.gz
	tar -xvzf /tmp/revdiff.tar.gz -C /tmp
	mv /tmp/revdiff $(HOME)/dotfiles/bin
	chmod +x $(HOME)/dotfiles/bin/revdiff

# http://lnav.org/
install-console-logreader-lnav:
	curl -sLo /tmp/lnav.zip https://github.com/tstack/lnav/releases/download/v0.14.0/lnav-0.14.0-linux-musl-x86_64.zip
	cd /tmp && unzip -o lnav.zip
	mv /tmp/lnav-0.14.0/lnav ~/dotfiles/bin
	lnav -i extra

install-console-csv-qsv:
	mkdir -p /tmp/qsv
	curl -sLo /tmp/qsv/qsv.zip https://github.com/dathere/qsv/releases/download/5.1.0/qsv-5.1.0-x86_64-unknown-linux-musl.zip
	cd /tmp/qsv && unzip -o qsv.zip
	mv /tmp/qsv/qsv* ~/dotfiles/bin/

install-console-loki-logcli:
	curl -sLo /tmp/logcli.zip https://github.com/grafana/loki/releases/download/v2.2.1/logcli-linux-amd64.zip
	cd /tmp && unzip -o logcli.zip
	mv /tmp/logcli-linux-amd64 ~/dotfiles/bin/logcli
	chmod +x ~/dotfiles/bin/logcli

# successor of the archived cortex-tools (its releases carry no assets)
install-console-mimirtool:
	curl -sLo ~/dotfiles/bin/mimirtool "https://github.com/grafana/mimir/releases/latest/download/mimirtool-linux-amd64"
	chmod +x ~/dotfiles/bin/mimirtool

install-console-loki-benchtool:
	curl -sLo ~/dotfiles/bin/benchtool https://github.com/grafana/cortex-tools/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/grafana/cortex-tools/releases/latest | grep tag_name | cut -d '"' -f 4)/benchtool_$(shell curl -s $(GH_CURL) https://api.github.com/repos/grafana/cortex-tools/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2- )_linux_x86_64
	chmod +x ~/dotfiles/bin/benchtool

install-console-grafana-grafanacli:
	curl -sLo /tmp/grafanacli.tar.gz https://github.com/grafana/grafanactl/releases/download/v0.1.4/grafanactl_Linux_x86_64.tar.gz
	tar -xvzf /tmp/grafanacli.tar.gz -C /tmp
	mv /tmp/grafanactl ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/grafanactl


# run github actions locally
# # Run a specific job:
# act -j test
install-github-actions-act:
	curl -sLo /tmp/act.tar.gz https://github.com/nektos/act/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/nektos/act/releases/latest | grep tag_name | cut -d '"' -f 4)/act_Linux_x86_64.tar.gz
	tar -xvzf /tmp/act.tar.gz -C /tmp
	cp /tmp/act ~/dotfiles/bin/act
	chmod +x ~/dotfiles/bin/act

install-github-actionlint:
	@set -euo pipefail; \
	TAG=$$(curl -fsSL $(GH_CURL) https://api.github.com/repos/rhysd/actionlint/releases/latest | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4); \
	if [ -z "$$TAG" ]; then echo "Failed to fetch actionlint tag from GitHub API"; exit 1; fi; \
	VERSION=$${TAG#v}; \
	echo "Installing actionlint $$TAG (linux_amd64)"; \
	mkdir -p /tmp/actionlint; \
	curl -fsSL -o /tmp/actionlint/actionlint.tar.gz "https://github.com/rhysd/actionlint/releases/download/$$TAG/actionlint_$${VERSION}_linux_amd64.tar.gz"; \
	tar -xzf /tmp/actionlint/actionlint.tar.gz -C /tmp/actionlint actionlint; \
	mkdir -p $(HOME)/dotfiles/bin; \
	mv /tmp/actionlint/actionlint $(HOME)/dotfiles/bin/actionlint; \
	chmod +x $(HOME)/dotfiles/bin/actionlint; \
	rm -rf /tmp/actionlint; \
	echo "actionlint installed to $(HOME)/dotfiles/bin/actionlint"

global-console-logreader-lnav:
	sudo cp $(PWD)/bin/lnav /usr/local/bin

# https://github.com/rcoh/angle-grinder#query-syntax
install-console-logreader-agrind:
	curl -sLo /tmp/agrind.tar.gz https://github.com/rcoh/angle-grinder/releases/download/v0.19.6/agrind-x86_64-unknown-linux-musl.tar.gz
	tar -xvzf /tmp/agrind.tar.gz -C /tmp
	cp /tmp/agrind ~/dotfiles/bin/ag
	chmod +x ~/dotfiles/bin/ag

# https://github.com/denilsonsa/prettyping
# prettyping 8.8.8.8
install-console-prettytyping:
	curl -sLo ~/dotfiles/bin/prettyping https://raw.githubusercontent.com/denilsonsa/prettyping/master/prettyping
	chmod +x ~/dotfiles/bin/prettyping

# https://github.com/junegunn/fzf — latest release into ~/dotfiles/bin.
# Single fzf everywhere: the zsh ctrl-R widget (helpers/fzf-key-bindings.zsh)
# uses modern flags (--walker, --scheme=history) an old pinned binary rejects.
install-console-fzf:
	@set -euo pipefail; \
	FZF_VERSION=$$(curl -s $(GH_CURL) https://api.github.com/repos/junegunn/fzf/releases/latest | grep '"tag_name":' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/'); \
	FZF_ASSET=$${FZF_VERSION#v}; \
	echo "Downloading fzf version $$FZF_VERSION..."; \
	curl -sLo /tmp/fzf.tar.gz "https://github.com/junegunn/fzf/releases/download/$$FZF_VERSION/fzf-$$FZF_ASSET-linux_amd64.tar.gz"; \
	tar -xzf /tmp/fzf.tar.gz -C /tmp; \
	cp /tmp/fzf ~/dotfiles/bin; \
	chmod +x ~/dotfiles/bin/fzf; \
	rm -f /tmp/fzf.tar.gz; \
	echo "Consider running make zsh-fzf to install zsh shell integration"

# WTF is a personal information dashboard for your terminal, developed for those who spend most of their day in the command line.
install-console-wtfutil:
	curl -sLo /tmp/wtf.tar.gz  https://github.com/wtfutil/wtf/releases/download/v0.47.1/wtf_0.47.1_linux_amd64.tar.gz
	tar -xvzf /tmp/wtf.tar.gz -C /tmp
	cp /tmp/wtfutil ~/dotfiles/bin/wtfutil
	chmod +x ~/dotfiles/bin/wtfutil

# https://github.com/so-fancy/diff-so-fancy
install-console-diffsofancy:
	curl -sLo ~/dotfiles/bin/diff-so-fancy https://github.com/so-fancy/diff-so-fancy/releases/download/v1.4.4/diff-so-fancy
	chmod +x ~/dotfiles/bin/diff-so-fancy

install-console-dyff:
	@echo "Downloading latest dyff..."
	curl -sLo /tmp/dyff.tar.gz https://github.com/homeport/dyff/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/homeport/dyff/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/dyff_$(shell curl -s $(GH_CURL) https://api.github.com/repos/homeport/dyff/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)_linux_amd64.tar.gz
	tar -xzf /tmp/dyff.tar.gz -C /tmp dyff
	mkdir -p ~/dotfiles/bin
	mv /tmp/dyff ~/dotfiles/bin/
	chmod +x ~/dotfiles/bin/dyff
	@echo "dyff installed successfully in ~/dotfiles/bin"
	rm -f /tmp/dyff.tar.gz


# fd is a simple, fast and user-friendly alternative to find. https://github.com/sharkdp/fd
# fd service
install-console-fd:
#	curl -sLo /tmp/fd.deb https://github.com/sharkdp/fd/releases/download/v7.1.0/fd_7.1.0_amd64.deb
#	sudo dpkg -i /tmp/fd.deb
	curl -sLo /tmp/fd.tar.gz https://github.com/sharkdp/fd/releases/download/v10.2.0/fd-v10.2.0-x86_64-unknown-linux-gnu.tar.gz
	tar -xvzf /tmp/fd.tar.gz -C /tmp
	cp /tmp/fd-v10.2.0-x86_64-unknown-linux-gnu/fd* ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/fd

install-console-ast-grep:
	@set -euo pipefail; \
	MAKEFILE_DIR="$$(cd "$$(dirname "$$(realpath "$(lastword $(MAKEFILE_LIST))")")" && pwd)"; \
	BIN_DIR="$$MAKEFILE_DIR/bin"; mkdir -p "$$BIN_DIR"; \
	LATEST_VERSION=$$(curl -s $(GH_CURL) "https://api.github.com/repos/ast-grep/ast-grep/releases/latest" | grep '"tag_name":' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/'); \
	echo "Downloading ast-grep version $$LATEST_VERSION..."; \
	mkdir -p /tmp/ast-grep; \
	curl -sLo /tmp/ast-grep/ast-grep.zip "https://github.com/ast-grep/ast-grep/releases/download/$$LATEST_VERSION/app-x86_64-unknown-linux-gnu.zip"; \
	cd /tmp/ast-grep && unzip -o -o ast-grep.zip; \
	mv /tmp/ast-grep/ast-grep "$$BIN_DIR/"; \
	mv /tmp/ast-grep/sg "$$BIN_DIR/"; \
	chmod +x "$$BIN_DIR/ast-grep" "$$BIN_DIR/sg"; \
	rm -rf /tmp/ast-grep; \
	echo "ast-grep installed successfully to $$BIN_DIR"

install-console-ripgrep:
	@set -euo pipefail; \
	MAKEFILE_DIR="$$(cd "$$(dirname "$$(realpath "$(lastword $(MAKEFILE_LIST))")")" && pwd)"; \
	BIN_DIR="$$MAKEFILE_DIR/bin"; mkdir -p "$$BIN_DIR"; \
	LATEST_VERSION=$$(curl -s $(GH_CURL) "https://api.github.com/repos/BurntSushi/ripgrep/releases/latest" | grep '"tag_name":' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/'); \
	echo "Downloading ripgrep version $$LATEST_VERSION..."; \
	tmp="$$(mktemp -d)"; trap 'rm -rf "$$tmp"' EXIT INT TERM; \
	curl -fsSL "https://github.com/BurntSushi/ripgrep/releases/download/$$LATEST_VERSION/ripgrep-$$LATEST_VERSION-x86_64-unknown-linux-musl.tar.gz" -o "$$tmp/rg.tar.gz"; \
	tar -xzf "$$tmp/rg.tar.gz" -C "$$tmp"; \
	RG_BIN="$$(find "$$tmp" -type f -name rg -print -quit)"; \
	test -n "$$RG_BIN" || { echo "rg binary not found in archive" >&2; exit 1; }; \
	install -m 0755 "$$RG_BIN" "$$BIN_DIR/rg"; \
	echo "ripgrep $$LATEST_VERSION installed successfully to $$BIN_DIR/rg"

install-console-tgrep:
	@set -euo pipefail; \
	MAKEFILE_DIR="$$(cd "$$(dirname "$$(realpath "$(lastword $(MAKEFILE_LIST))")")" && pwd)"; \
	BIN_DIR="$$MAKEFILE_DIR/bin"; mkdir -p "$$BIN_DIR"; \
	LATEST_VERSION=$$(curl -s $(GH_CURL) "https://api.github.com/repos/microsoft/tgrep/releases/latest" | grep '"tag_name":' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/'); \
	echo "Downloading tgrep version $$LATEST_VERSION..."; \
	tmp="$$(mktemp -d)"; trap 'rm -rf "$$tmp"' EXIT INT TERM; \
	curl -fsSL "https://github.com/microsoft/tgrep/releases/download/$$LATEST_VERSION/tgrep-$$LATEST_VERSION-x86_64-unknown-linux-musl.tar.gz" -o "$$tmp/tg.tar.gz"; \
	tar -xzf "$$tmp/tg.tar.gz" -C "$$tmp"; \
	TG_BIN="$$(find "$$tmp" -type f -name tgrep -print -quit)"; \
	test -n "$$TG_BIN" || { echo "tgrep binary not found in archive" >&2; exit 1; }; \
	install -m 0755 "$$TG_BIN" "$$BIN_DIR/tgrep"; \
	echo "tgrep $$LATEST_VERSION installed successfully to $$BIN_DIR/tgrep"

install-console-greps: install-console-ast-grep install-console-ripgrep install-console-tgrep
	@echo "✅ all greps installed (ast-grep, ripgrep, tgrep) → $$(cd "$$(dirname "$$(realpath "$(lastword $(MAKEFILE_LIST))")")" && pwd)/bin"

install-console-helix:
	@set -euo pipefail; \
	MAKEFILE_DIR="$$(cd "$$(dirname "$$(realpath "$(lastword $(MAKEFILE_LIST))")")" && pwd)"; \
	BIN_DIR="$$MAKEFILE_DIR/bin"; mkdir -p "$$BIN_DIR"; \
	HELIX_CONFIG_DIR="$$HOME/.config/helix"; \
	LATEST_TAG=$$(curl -fsSL $(GH_CURL) https://api.github.com/repos/helix-editor/helix/releases/latest | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4); \
	if [ -z "$$LATEST_TAG" ]; then echo "Failed to fetch helix tag from GitHub API" >&2; exit 1; fi; \
	UNAME_M=$$(uname -m); \
	case "$$UNAME_M" in \
		x86_64|amd64) HELIX_ARCH="x86_64" ;; \
		aarch64|arm64) HELIX_ARCH="aarch64" ;; \
		*) echo "Unsupported arch: $$UNAME_M (only x86_64/aarch64 Linux supported)" >&2; exit 1 ;; \
	esac; \
	echo "Installing helix $$LATEST_TAG ($$HELIX_ARCH-linux)"; \
	tmp="$$(mktemp -d)"; trap 'rm -rf "$$tmp"' EXIT INT TERM; \
	URL="https://github.com/helix-editor/helix/releases/download/$$LATEST_TAG/helix-$$LATEST_TAG-$${HELIX_ARCH}-linux.tar.xz"; \
	echo "Downloading $$URL"; \
	curl -fsSL "$$URL" -o "$$tmp/helix.tar.xz"; \
	tar -xJf "$$tmp/helix.tar.xz" -C "$$tmp"; \
	EXTRACT_DIR="$$tmp/helix-$$LATEST_TAG-$${HELIX_ARCH}-linux"; \
	test -x "$$EXTRACT_DIR/hx" || { echo "hx binary not found in archive" >&2; ls -R "$$tmp" >&2; exit 1; }; \
	test -d "$$EXTRACT_DIR/runtime" || { echo "runtime directory not found in archive" >&2; exit 1; }; \
	install -m 0755 "$$EXTRACT_DIR/hx" "$$BIN_DIR/hx"; \
	mkdir -p "$$HELIX_CONFIG_DIR"; \
	rm -rf "$$HELIX_CONFIG_DIR/runtime"; \
	cp -a "$$EXTRACT_DIR/runtime" "$$HELIX_CONFIG_DIR/"; \
	echo "helix $$LATEST_TAG installed: $$BIN_DIR/hx + $$HELIX_CONFIG_DIR/runtime"; \
	"$$BIN_DIR/hx" --version; \
	"$$BIN_DIR/hx" --health 2>&1 | head -n 30 || true

install-helix: install-console-helix
	@echo "helix installed (alias)"

# https://tldr.sh/
install-console-tldr:
	sudo npm install -g tldr

# disk usage analyzer with an ncurses interface
install-console-ncdu:
	sudo $(APT_FRONTEND) apt-get install -y ncdu

install-console-gdu:
	curl -sLo /tmp/gdu.tar.gz https://github.com/dundee/gdu/releases/download/v4.11.0/gdu_linux_amd64.tgz
	tar -xvzf /tmp/gdu.tar.gz -C /tmp
	mv /tmp/gdu_linux_amd64 ~/dotfiles/bin/gdu
	chmod +x ~/dotfiles/bin/gdu

install-console-procs:
	curl -sLo /tmp/procs.zip https://github.com/dalance/procs/releases/download/v0.11.4/procs-v0.11.4-x86_64-lnx.zip
	cd /tmp && unzip -o procs.zip
	mv /tmp/procs ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/procs

# jql for yml
install-console-xmlstarlet:
	sudo $(APT_FRONTEND) apt-get install -y xmlstarlet

install-console-yq: install-console-xmlstarlet
	curl -sLo ~/dotfiles/bin/yq https://github.com/mikefarah/yq/releases/download/v4.48.1/yq_linux_amd64
	chmod +x ~/dotfiles/bin/yq

install-console-jiq:
	curl -sLo ~/dotfiles/bin/jiq https://github.com/fiatjaf/jiq/releases/download/0.7.1/jiq_linux_amd64
	chmod +x ~/dotfiles/bin/jiq

install-console-jq:
	curl -sLo ~/dotfiles/bin/jq https://github.com/stedolan/jq/releases/download/jq-1.6/jq-linux64
	chmod +x ~/dotfiles/bin/jq

install-ngrok:
	curl -sLo ~/dotfiles/bin/ngrok.zip https://bin.equinox.io/c/4VmDzA7iaHb/ngrok-stable-linux-amd64.zip
	cd ~/dotfiles/bin/ && unzip -o ngrok.zip
	rm ~/dotfiles/bin/ngrok.zip

install-promtool:
	curl -sLo /tmp/prometheus.tar.gz https://github.com/prometheus/prometheus/releases/download/v2.23.0/prometheus-2.23.0.linux-amd64.tar.gz
	cd /tmp && tar -xzf prometheus.tar.gz --wildcards --no-anchored '*promtool*'
	cp /tmp/prometheus-2.23.0.linux-amd64/promtool ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/promtool

# https://github.com/prometheus/promlens
install-promlens:
	curl -sLo /tmp/promlens.tar.gz https://github.com/prometheus/promlens/releases/download/v0.3.0/promlens-0.3.0.linux-amd64.tar.gz
	cd /tmp && tar -xzf promlens.tar.gz --wildcards --no-anchored '*promlens*'
	cp /tmp/promlens-0.3.0.linux-amd64/promlens ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/promlens

install-console-shellharden:
	curl -sLo ~/dotfiles/bin/shellharden https://github.com/anordal/shellharden/releases/download/v4.1.1/shellharden-4.1.1-x86_64-linux-gnu
	chmod +x ~/dotfiles/bin/shellharden

install-console-exa:
	mkdir -p /tmp/exa
	curl -sLo /tmp/exa/exa.zip https://github.com/ogham/exa/releases/download/v0.10.1/exa-linux-x86_64-v0.10.1.zip
	cd /tmp/exa/ && unzip -o exa.zip
	mv /tmp/exa/bin/exa ~/dotfiles/bin
	rm -rf /tmp/exa

install-console-httpie-xh:
	curl -sLo /tmp/xh.tar.gz https://github.com/ducaale/xh/releases/download/v0.10.0/xh-v0.10.0-x86_64-unknown-linux-musl.tar.gz
	tar -xvzf /tmp/xh.tar.gz -C /tmp
	mv /tmp/xh-v0.10.0-x86_64-unknown-linux-musl/xh ~/dotfiles/bin
	chmod +x ~/dotfiles/bin
	ln -sf ~/dotfiles/bin/xh ~/dotfiles/bin/xhs
	cp /tmp/xh-v0.10.0-x86_64-unknown-linux-musl/completions/* ~/dotfiles/completions

# tasks running tool
install-console-task:
	@echo "Fetching latest version for go-task..."
	@set -euo pipefail; \
	VERSION=$$(curl -sf $(GH_CURL) https://api.github.com/repos/go-task/task/releases/latest | grep '"tag_name":' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/'); \
	[ -n "$$VERSION" ] || { echo "Empty version (GitHub API rate limit?)"; exit 1; }; \
	echo "Latest release version: $$VERSION"; echo "Downloading task binary and completions..."; \
	mkdir -p /tmp/task; \
	curl -sfLo /tmp/task.tar.gz https://github.com/go-task/task/releases/download/$$VERSION/task_linux_amd64.tar.gz; \
	tar -xvzf /tmp/task.tar.gz -C /tmp/task; \
	echo "Installing task binary..."; \
	mv /tmp/task/task ~/dotfiles/bin/task; \
	chmod +x ~/dotfiles/bin/task; \
	echo "Installing completions..."; \
	mv /tmp/task/completion/zsh/_task ~/dotfiles/completions/_task; \
	mv /tmp/task/completion/bash/task.bash ~/dotfiles/completions/task.bash; \
	echo "Task installation complete."

#another tasks running tool
# https://just.systems/man/en/introduction.html
install-console-just:
	@set -euo pipefail; \
	TAG=$$(curl -s $(GH_CURL) https://api.github.com/repos/casey/just/releases/latest | grep tag_name | cut -d '"' -f4); \
	URL=https://github.com/casey/just/releases/download/$$TAG/just-$$TAG-x86_64-unknown-linux-musl.tar.gz; \
	TMP=$$(mktemp -d); \
	echo "Installing just $$TAG (amd64)"; \
	curl -sSfL $$URL | tar -xz -C $$TMP; \
	cp $$TMP/just $$HOME/dotfiles/bin/just; \
	chmod +x $$HOME/dotfiles/bin/just; \
	rm -rf $$TMP; \
	echo "Done: $$HOME/dotfiles/bin/just"

# /CONSOLE TOOLS

# WORKSPACE TOOLS

install-workspace-toggle-cli:
	pipx install --force togglCli

install-slack-term:
	curl -sLo ~/dotfiles/bin/slack-term https://github.com/erroneousboat/slack-term/releases/download/v0.4.1/slack-term-linux-amd64
	chmod +x ~/dotfiles/bin/slack-term

install-direnv:
	curl -sLo ~/dotfiles/bin/direnv https://github.com/direnv/direnv/releases/download/v2.24.0/direnv.linux-amd64
	chmod +x ~/dotfiles/bin/direnv

# https://github.com/VirtusLab/git-machete
# https://plugins.jetbrains.com/plugin/14221-git-machete
install-git-machete:
	curl -L https://raw.githubusercontent.com/VirtusLab/git-machete/master/completion/git-machete.completion.zsh -o ~/dotfiles/completions/git-machete.completion.zsh
	pipx install --force git-machete

install-git-changelog:
	curl -sLo ~/dotfiles/bin/git-chglog https://github.com/git-chglog/git-chglog/releases/download/0.9.1/git-chglog_linux_amd64
	chmod +x ~/dotfiles/bin/git-chglog

# /WORKSPACE TOOLS


# DOCKER TOOLS


install-docker-credential-ecr-login:
	curl -sLo ~/dotfiles/bin/docker-credential-ecr-login https://amazon-ecr-credential-helper-releases.s3.us-east-2.amazonaws.com/0.9.0/linux-amd64/docker-credential-ecr-login
	chmod +x ~/dotfiles/bin/docker-credential-ecr-login

install-docker-credential-pass:
	curl -sLo /tmp/docker-credential-pass.tar.gz https://github.com/docker/docker-credential-helpers/releases/download/v0.6.3/docker-credential-pass-v0.6.3-amd64.tar.gz
	tar -xvzf /tmp/docker-credential-pass.tar.gz -C /tmp
	mv /tmp/docker-credential-pass ~/dotfiles/bin/
	chmod +x ~/dotfiles/bin/docker-credential-pass

# docker console manager
install-docker-dry:
	curl -sLo ~/dotfiles/bin/dry https://github.com/moncho/dry/releases/download/v0.11.2/dry-linux-amd64
	chmod +x ~/dotfiles/bin/dry

# A CLI tool and go library for generating a Software Bill of Materials (SBOM) from container images and filesystems.
# Exceptional for vulnerability detection when used with a scanner tool like Grype.
#https://github.com/anchore/syft
install-docker-scanner-syft:
	curl -sLo /tmp/syft.tar.gz https://github.com/anchore/syft/releases/download/v0.19.1/syft_0.19.1_linux_amd64.tar.gz
	tar -xvzf /tmp/syft.tar.gz -C /tmp
	mv /tmp/syft ~/dotfiles/bin/
	chmod +x ~/dotfiles/bin/syft

install-docker-scanner-grype:
	curl -sLo /tmp/grype.tar.gz https://github.com/anchore/grype/releases/download/v0.15.0/grype_0.15.0_linux_amd64.tar.gz
	tar -xvzf /tmp/grype.tar.gz -C /tmp
	mv /tmp/grype ~/dotfiles/bin/
	chmod +x ~/dotfiles/bin/grype

#
install-docker-dive:
	curl -sLo /tmp/dive.deb https://github.com/wagoodman/dive/releases/download/v0.13.1/dive_0.13.1_linux_amd64.deb
	sudo $(APT_FRONTEND) apt install -y /tmp/dive.deb

# https://github.com/slimtoolkit/slim
install-docker-slim:
	curl -sLo /tmp/docker-slim.tar.gz https://github.com/slimtoolkit/slim/releases/download/1.40.11/dist_linux.tar.gz
	tar -xvzf /tmp/docker-slim.tar.gz -C /tmp
	mv /tmp/dist_linux/* ~/dotfiles/bin

# templating utility for easy config patching using bash variables syntax
install-docker-envplate:
	curl -sLo ~/dotfiles/bin/ep https://github.com/kreuzwerker/envplate/releases/download/v0.0.8/ep-linux && chmod +x ~/dotfiles/bin/ep

install-docker-lint:
	curl -sLo ~/dotfiles/bin/hadolint https://github.com/hadolint/hadolint/releases/download/v1.19.0/hadolint-Linux-x86_64
	ln -sf ~/dotfiles/bin/hadolint  ~/dotfiles/bin/docker-lint

install-docker-ctop:
	curl -sLo ~/dotfiles/bin/ctop https://github.com/bcicen/ctop/releases/download/v0.7.7/ctop-0.7.7-linux-amd64
	chmod +x ~/dotfiles/bin/ctop

install-nvm-fnm:
	@LATEST_VERSION=$$(curl -s $(GH_CURL) "https://api.github.com/repos/Schniz/fnm/releases/latest" | grep '"tag_name":' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/'); \
	echo "Downloading fnm version $$LATEST_VERSION..."; \
	mkdir -p /tmp/fnm; \
	curl -sLo /tmp/fnm/fnm.zip "https://github.com/Schniz/fnm/releases/download/$$LATEST_VERSION/fnm-linux.zip"; \
	cd /tmp/fnm && unzip -o fnm.zip; \
	mv /tmp/fnm/fnm ~/dotfiles/bin/; \
	chmod +x ~/dotfiles/bin/fnm; \
	rm -rf /tmp/fnm; \
	echo "fnm installed successfully in ~/dotfiles/bin"

upgrade-nvm:
	cd ~/.nvm && git fetch --tags origin && git checkout "$$(git describe --tags "$$(git rev-list --tags --max-count=1)")"

upgrade-pre-commit:
	pipx upgrade pre-commit || pipx install pre-commit
	pre-commit clean
# /DOCKER TOOLS


install-neo4j-repo:
	sudo apt update
	sudo $(APT_FRONTEND) apt install -y curl gnupg
	sudo install -d -m 0755 /etc/apt/keyrings
	curl -fsSL https://debian.neo4j.com/neotechnology.gpg.key | sudo gpg --dearmor --yes -o /etc/apt/keyrings/neotechnology.gpg
	sudo chmod a+r /etc/apt/keyrings/neotechnology.gpg
	echo 'deb [signed-by=/etc/apt/keyrings/neotechnology.gpg] https://debian.neo4j.com stable latest' | sudo tee /etc/apt/sources.list.d/neo4j.list
	sudo apt update

install-neo4j-cypher-shell:
	sudo $(APT_FRONTEND) apt install -y cypher-shell

install-devops-cartography:
	pipx install --force cartography
	pipx inject cartography 'cartography[neo4j-rust]'


# DEVOPS / CONTAINER REGISTRY TOOLS

# https://github.com/google/go-containerregistry
# crane - interact with remote images and registries (copy, inspect, list, push, pull)
# crane cp alpine myregistry/alpine ; crane manifest registry/repo:tag
install-devops-crane:
	curl -sLo /tmp/crane.tar.gz https://github.com/google/go-containerregistry/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/google/go-containerregistry/releases/latest | grep tag_name | cut -d '"' -f 4)/go-containerregistry_Linux_x86_64.tar.gz
	tar -xvzf /tmp/crane.tar.gz -C /tmp
	cp /tmp/crane ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/crane

# https://github.com/containers/skopeo
# skopeo - copy/inspect/sign images between registries and container engines
# plus xorriso (ISO/image creation) and cloud-image-utils (cloud image tooling)
# NOTE: upstream no longer ships prebuilt binaries, so we use the distro package
# (may lag behind latest; for a bleeding-edge build use: go install github.com/containers/skopeo/cmd/skopeo@latest)
install-devops-skopeo:
	sudo $(APT_FRONTEND) apt-get install -y skopeo xorriso cloud-image-utils

# /DEVOPS / CONTAINER REGISTRY TOOLS


# KUBERNETES
# includes upgrade, disables k3s by default as you don't need it up on dev notebook
install-k3s-local:
	curl -sfL https://get.k3s.io | sh -
	sudo systemctl disable k3s
# https://github.com/alexellis/k3sup/
install-k3s-up:
	curl -sLo ~/dotfiles/bin/k3sup https://github.com/alexellis/k3sup/releases/download/0.10.2/k3sup
	chmod +x ~/dotfiles/bin/k3sup

install-k3d-local:
	@set -e; \
	BIN_DIR="$$HOME/dotfiles/bin"; \
	mkdir -p "$$BIN_DIR"; \
	VERSION="$$(curl -fsSL $(GH_CURL) https://api.github.com/repos/k3d-io/k3d/releases/latest | grep '"tag_name"' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/')"; \
	echo "Installing k3d $$VERSION for linux-amd64 into $$BIN_DIR"; \
	curl -fsSL -o "$$BIN_DIR/k3d" \
		"https://github.com/k3d-io/k3d/releases/download/$$VERSION/k3d-linux-amd64"; \
	chmod +x "$$BIN_DIR/k3d"; \
	"$$BIN_DIR/k3d" version

# tail utility for kubernetes
install-k8s-stern:
	mkdir -p /tmp/stern
	curl -sLo /tmp/stern/stern.tar.gz "https://github.com/stern/stern/releases/download/v1.33.0/stern_1.33.0_linux_amd64.tar.gz"
	cd /tmp/stern && tar -xzf stern.tar.gz && mv /tmp/stern/stern ~/dotfiles/bin/stern
	chmod +x ~/dotfiles/bin/stern

# helm version considered stable
install-k8s-helm3-fixed:
	mkdir -p /tmp/helm
	curl -sLo /tmp/helm/helm.tar.gz "https://get.helm.sh/helm-v$(shell curl -s $(GH_CURL) https://api.github.com/repos/helm/helm/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)-linux-amd64.tar.gz"
	cd /tmp/helm && tar -xzf helm.tar.gz && mv /tmp/helm/linux-amd64/helm ~/dotfiles/bin/helm
	rm -rf /tmp/helm

install-k8s-helm-plugin-s3:
	rm -rf ~/.local/share/helm/plugins/helm-s3.git
	helm plugin install https://github.com/hypnoglow/helm-s3.git

install-k8-helm-plugin-starter:
	rm -rf ~/.local/share/helm/plugins/helm-starter.git
	helm plugin install https://github.com/salesforce/helm-starter.git --verify=false

install-k8s-helm-plugin-diff:
	rm -rf ~/.local/share/helm/plugins/helm-diff
	helm plugin install https://github.com/databus23/helm-diff --version 3.11.0

install-k8s-helm-chartmuseum:
	curl -sLo ~/dotfiles/bin/chartmuseum https://s3.amazonaws.com/chartmuseum/release/latest/bin/linux/amd64/chartmuseum
	chmod +x ~/dotfiles/bin/chartmuseum

install-k0s-ctl:
	curl -sLo ~/dotfiles/bin/k0sctl https://github.com/k0sproject/k0sctl/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/k0sproject/k0sctl/releases/latest | grep tag_name | cut -d '"' -f 4)/k0sctl-linux-amd64
	chmod +x ~/dotfiles/bin/k0sctl

# latest released helm
install-k8s-helm-latest:
	mkdir -p /tmp/helm
	curl -sLo /tmp/helm/helm.tar.gz "https://get.helm.sh/helm-$(shell curl -s $(GH_CURL) https://api.github.com/repos/helm/helm/releases/latest | grep tag_name | cut -d '"' -f 4)-linux-amd64.tar.gz"
	cd /tmp/helm && tar -xzf helm.tar.gz && mv /tmp/helm/linux-amd64/helm ~/dotfiles/bin/helm
	rm -rf /tmp/helm

install-k8s-deepmind-kapitan:
#	pip3 install --user --upgrade git+https://github.com/deepmind/kapitan.git  --process-dependency-links
	curl -sLo ~/dotfiles/bin/kapitan https://github.com/deepmind/kapitan/releases/download/v0.34.7/kapitan-linux-amd64
	chmod +x ~/dotfiles/bin/kapitan
	echo "You can alternatively install with pip, if you have python 3.6"
	echo "pip3 install --user --upgrade kapitan"

install-k8s-weaveworks-eksctl:
	curl --silent --location "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz" | tar xz -C /tmp
	mv /tmp/eksctl ~/dotfiles/bin

# Get latest released kubectl version at https://storage.googleapis.com/kubernetes-release/release/stable.txt
install-k8s-kubectl-ubuntu:
	@echo ">>> Checking if kubectl is installed..."
	@if ! command -v kubectl >/dev/null 2>&1; then \
		echo ">>> kubectl not found. Installing latest stable release..."; \
		KUBECTL_VERSION=$$(curl -L -s https://dl.k8s.io/release/stable.txt); \
		curl -LO "https://dl.k8s.io/release/$${KUBECTL_VERSION}/bin/linux/amd64/kubectl"; \
		chmod +x kubectl; \
		install_path="/usr/local/bin/kubectl"; \
		if command -v sudo >/dev/null 2>&1; then \
			echo ">>> Installing globally using sudo..."; \
			sudo install -o root -g root -m 0755 kubectl $${install_path}; \
		else \
			echo ">>> sudo not found — installing locally to $$HOME/dotfiles/bin/"; \
			install -m 0755 kubectl $$HOME/dotfiles/bin/kubectl; \
		fi; \
		mkdir -p $$HOME/dotfiles/bin; \
		cp kubectl $$HOME/dotfiles/bin/; \
		rm kubectl; \
		echo ">>> kubectl installed successfully: $$(kubectl version --client --short || echo 'Installation complete.')"; \
	else \
		echo ">>> kubectl already installed: $$(kubectl version --client --short)"; \
	fi

install-k8s-kubectl-cert_manager:
	mkdir -p /tmp/kubecertmanager
	curl -sLo /tmp/kubecertmanager/kubectl-cert-manager.tar.gz https://github.com/cert-manager/cert-manager/releases/download/v1.11.0/kubectl-cert_manager-linux-amd64.tar.gz
	cd /tmp/kubecertmanager && tar xzf kubectl-cert-manager.tar.gz && mv /tmp/kubecertmanager/kubectl-cert_manager ~/dotfiles/bin/
	curl -sLo /tmp/kubecertmanager/cmctl.tar.gz https://github.com/cert-manager/cert-manager/releases/download/v1.11.0/cmctl-linux-amd64.tar.gz
	cd /tmp/kubecertmanager && tar xzf cmctl.tar.gz && mv /tmp/kubecertmanager/cmctl ~/dotfiles/bin/

install-k8s-kubectl-convert:
	curl -sLo ~/dotfiles/bin/kubectl-convert  "https://dl.k8s.io/release/$(shell curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl-convert"
	chmod +x ~/dotfiles/bin/kubectl-convert

# terminal UI to interact with your Kubernetes
install-k8s-k9s:
	mkdir -p /tmp/k9s
	curl -sLo /tmp/k9s/k9s.tar.gz https://github.com/derailed/k9s/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/derailed/k9s/releases/latest | grep tag_name | cut -d '"' -f 4)/k9s_Linux_amd64.tar.gz
	cd /tmp/k9s && tar -xzf k9s.tar.gz && mv /tmp/k9s/k9s ~/dotfiles/bin/
	chmod +x ~/dotfiles/bin/k9s
	rm -rf /tmp/k9s

# kubie is an alternative to kubectx, kubens and the k on prompt modification script. It offers context switching, namespace switching and prompt modification
# in a way that makes each shell independent from others. It also has support for split configuration files, meaning it can load Kubernetes contexts from
# multiple files. You can configure the paths where kubie will look for context
install-k8s-kubie:
	curl -sLo ~/dotfiles/bin/kubie https://github.com/sbstp/kubie/releases/download/v0.25.2/kubie-linux-amd64
	chmod +x ~/dotfiles/bin/kubie
	mkdir -p ~/.kube
	ln -sf ~/dotfiles/config/kubie/kubie.yaml ~/.kube/kubie.yaml

# https://github.com/txn2/kubefwd/
# Bulk port forwarding Kubernetes services for local development.
# https://imti.co/kubernetes-port-forwarding/
install-k8s-kubefwd:
	curl -sLo /tmp/kubefwd.deb https://github.com/txn2/kubefwd/releases/download/1.12.0/kubefwd_amd64.deb
	sudo $(APT_FRONTEND) apt install -y /tmp/kubefwd.deb

# https://github.com/instrumenta/kubeval/
install-k8s-kubeval:
	curl -sLo /tmp/kubeval.tar.gz https://github.com/instrumenta/kubeval/releases/download/0.14.0/kubeval-linux-amd64.tar.gz
	tar -xvzf /tmp/kubeval.tar.gz -C /tmp
	cp /tmp/kubeval ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/kubeval

# https://github.com/vmware-tanzu/octant/
# Kubernetes dashboard by VMWare
install-k8s-popeye:
	curl -sLo /tmp/popeye.tar.gz https://github.com/derailed/popeye/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/derailed/popeye/releases/latest | grep tag_name | cut -d '"' -f 4)/popeye_linux_amd64.tar.gz
	tar -xvzf /tmp/popeye.tar.gz -C /tmp
	cp /tmp/popeye ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/popeye

#  https://github.com/FairwindsOps/polaris
#  Validation of best practices in your Kubernetes clusters https://www.fairwinds.com/polaris
install-k8s-polaris:
	curl -sLo /tmp/polaris.tar.gz https://github.com/FairwindsOps/polaris/releases/download/0.6.0/polaris_0.6.0_Linux_x86_64.tar.gz
	tar -xvzf /tmp/polaris.tar.gz -C /tmp
	cp /tmp/polaris ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/polaris
	echo with KUBECONFIG set, polaris --dashboard --dashboard-port 8080
	echo you can also install inside cluster:
	echo kubectl apply -f https://github.com/fairwindsops/polaris/releases/latest/download/dashboard.yaml
	echo kubectl port-forward --namespace polaris svc/polaris-dashboard 8080:80

# https://github.com/pulumi/kubespy
# Tools for observing Kubernetes resources in real time, powered by Pulumi
install-k8s-kubespy:
#	curl -sLo /tmp/kubespy.tar.gz https://github.com/pulumi/kubespy/releases/download/v0.5.0/kubespy-linux-amd64.tar.gz
	curl -sLo /tmp/kubespy.tar.gz https://github.com/pulumi/kubespy/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/pulumi/kubespy/releases/latest | grep tag_name | cut -d '"' -f 4)/kubespy-$(shell curl -s $(GH_CURL) https://api.github.com/repos/pulumi/kubespy/releases/latest | grep tag_name | cut -d '"' -f 4)-linux-amd64.tar.gz
	tar -xvzf /tmp/kubespy.tar.gz -C /tmp
	rm ~/dotfiles/bin/kubectl-spy || true
	cp /tmp/kubespy ~/dotfiles/bin
	ln -s ~/dotfiles/bin/kubespy  ~/dotfiles/bin/kubectl-spy

# https://skaffold.dev/
install-k8s-skaffold:
	curl -Lo ~/dotfiles/bin/skaffold https://storage.googleapis.com/skaffold/releases/latest/skaffold-linux-amd64
	chmod +x ~/dotfiles/bin/skaffold

install-k8s-kubectl-krew:
	~/dotfiles/bin/get_kubectl_krew.sh

install-k8s-critctl:
	curl --output /tmp/crictl.tar.gz -L https://github.com/kubernetes-sigs/cri-tools/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/kubernetes-sigs/cri-tools/releases/latest | grep tag_name | cut -d '"' -f 4)/crictl-$(shell curl -s $(GH_CURL) https://api.github.com/repos/kubernetes-sigs/cri-tools/releases/latest | grep tag_name | cut -d '"' -f 4)-linux-amd64.tar.gz
	tar zxvf /tmp/crictl.tar.gz -C ~/dotfiles/bin/

install-k8s-datree:
	curl -sLo /tmp/datree.zip https://github.com/datreeio/datree/releases/download/1.8.14/datree-cli_1.8.14_Linux_x86_64.zip
	cd /tmp && unzip -o datree.zip
	mv /tmp/datree ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/datree

install-k8s-kubectl-krew-plugins:
	# https://github.com/rajatjindal/kubectl-whoami
	kubectl krew install whoami
	# https://github.com/alecjacobs5401/kubectl-sick-pods
	kubectl krew install sick-pods
	# https://github.com/Ladicle/kubectl-rolesum
	kubectl krew install rolesum
	# https://github.com/Trendyol/kubectl-view-webhook#kubectl-view-webhook
	kubectl krew install view-webhook
	# installed separately via Makefile install-k8s-popeye
#	kubectl krew install popeye
	kubectl krew install access-matrix
	# https://github.com/jordanwilson230/kubectl-plugins/blob/krew/kubectl-exec-as
	kubectl krew install exec-as

install-k8s-kubescape:
	curl -Lo ~/dotfiles/bin/kubescape https://github.com/armosec/kubescape/releases/download/betav1.0.43/kubescape-ubuntu-latest
	chmod +x ~/dotfiles/bin/kubescape
	echo try
	echo kubescape scan framework nsa --exclude-namespaces kube-system,kube-public

install-k8s-kustomize:
	curl -sLo /tmp/kustomize.tar.gz https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv5.5.0/kustomize_v5.5.0_linux_amd64.tar.gz
	tar -xvzf /tmp/kustomize.tar.gz -C /tmp
	mv /tmp/kustomize ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/kustomize

install-k8s-telepresence:
	sudo $(APT_FRONTEND) apt install -y sshfs conntrack torsocks
	curl -sLo ~/dotfiles/bin/telepresence  https://app.getambassador.io/download/tel2/linux/amd64/latest/telepresence
	chmod a+x ~/dotfiles/bin/telepresence

kube-dashboard-normal-install:
	kubectl apply -f https://raw.githubusercontent.com/kubernetes/dashboard/master/src/deploy/recommended/kubernetes-dashboard.yaml

kube-dashboard-insecure-install:
	kubectl apply -f https://raw.githubusercontent.com/kubernetes/dashboard/master/src/deploy/alternative/kubernetes-dashboard.yaml
	echo possible to grant admin via  kubectl create -f ~/dotfiles/bin/k8s/dashboard-admin.yaml
	echo run kubectl proxy followed with http://localhost:8001/api/v1/namespaces/kube-system/services/http:kubernetes-dashboard:/proxy/#!/overview?namespace=default

install-helm-common-repos:
	helm repo add incubator http://storage.googleapis.com/kubernetes-charts-incubator || true
	helm repo add gitlab https://charts.gitlab.io || true
	helm repo add eks https://aws.github.io/eks-charts || true
	helm repo add bitnami https://charts.bitnami.com/bitnami || true
	helm repo add loki https://grafana.github.io/loki/charts || true
	helm repo add prometheus-community https://prometheus-community.github.io/helm-charts || true
	helm repo add stakater https://stakater.github.io/stakater-charts || true
	helm repo add grafana https://grafana.github.io/helm-charts || true
	helm repo add sentry https://sentry-kubernetes.github.io/charts || true
	helm repo add autoscaler https://kubernetes.github.io/autoscaler || true
	helm repo add longhorn https://charts.longhorn.io || true
	helm repo add traefik https://traefik.github.io/charts || true

zsh-kubetail:
	rm -rf ~/.oh-my-zsh/custom/plugins/kubetail || true
	git clone https://github.com/johanhaleby/kubetail.git ~/.oh-my-zsh/custom/plugins/kubetail

# /KUBERNETES

# IGNITE
workplace-init:
	./workplace_init.sh

workplace-init-mongo:
	./workplace_mongo_init.sh

workplace-sourcecodepro:
	./workplace_source_code_pro.sh

init:
	./init.sh

init_simple:
	./init_simple.sh


# GNOME specific extensions

# provides way to install gnome extensions programmatically
# exposes two commands: gext, gnome-extensions-cli

install-console-ydotool:
	curl -sLo ~/dotfiles/bin/ydotool https://github.com/ReimuNotMoe/ydotool/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/ReimuNotMoe/ydotool/releases/latest | grep tag_name | cut -d '"' -f 4)/ydotool-release-ubuntu-latest
	chmod +x ~/dotfiles/bin/ydotool
	curl -sLo ~/dotfiles/bin/ydotoold https://github.com/ReimuNotMoe/ydotool/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/ReimuNotMoe/ydotool/releases/latest | grep tag_name | cut -d '"' -f 4)/ydotoold-release-ubuntu-latest
	chmod +x ~/dotfiles/bin/ydotoold

install-gnome-extensions-manager:
	pipx install --force gnome-extensions-cli --system-site-packages

gnome-set-alttab-currentworkspaceonly:
	gsettings set org.gnome.shell.app-switcher current-workspace-only true

# https://extensions.gnome.org/extension/4709/another-window-session-manager/
gnome-another-window-session-manager:  install-console-ydotool
	sudo $(APT_FRONTEND) apt install -y gir1.2-gtop-2.0 libgtop2-dev
	gext install 4709

# https://extensions.gnome.org/extension/355/status-area-horizontal-spacing/
gnome-status-area-horizontal-spacing:
	gext install 355

# https://extensions.gnome.org/extension/7024/custom-command-list/
gnome-custom-command-list:
	gext install 7024

# https://extensions.gnome.org/extension/5090/space-bar/
gnome-spacebar-workflows:
	gext install 5090

# https://extensions.gnome.org/extension/517/caffeine/
gnome-caffeine:
	gext install 517

# https://extensions.gnome.org/extension/3780/ddterm/
gnome-ddterm:
	gext install 3780

# prior gnome 40
gnome-dropdown-terminal:
	rm -rf /tmp/gnome-dropdown-terminal
	git clone https://github.com/zzrough/gs-extensions-drop-down-terminal /tmp/gnome-dropdown-terminal
	rm -rf ~/.local/share/gnome-shell/extensions/drop-down-terminal@gs-extensions.zzrough.org
	mv /tmp/gnome-dropdown-terminal/drop-down-terminal@gs-extensions.zzrough.org ~/.local/share/gnome-shell/extensions/drop-down-terminal@gs-extensions.zzrough.org

# after gnome 40
gnome-dropdown-terminal-quake:
	rm -rf /tmp/gnome-shell-extension-quake-mode
	git clone https://github.com/repsac-by/gnome-shell-extension-quake-mode.git /tmp/gnome-shell-extension-quake-mode
#	rm -rf ~/.local/share/gnome-shell/extensions/quake-mode@repsac-by.github.com
#	mv /tmp/gnome-shell-extension-quake-mode/quake-mode@repsac-by.github.com ~/.local/share/gnome-shell/extensions/quake-mode@repsac-by.github.com
	cd /tmp/gnome-shell-extension-quake-mode && gnome-extensions pack quake-mode@repsac-by.github.com --extra-source={quakemodeapp,indicator,util}.js
	cd /tmp/gnome-shell-extension-quake-mode && gnome-extensions install quake-mode@repsac-by.github.com.shell-extension.zip

gnome-dash-to-dock:
	rm -rf /tmp/dash-to-dock ~/.local/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com
	mkdir -p /tmp/dash-to-dock
	curl -sLo /tmp/dash-to-dock/dashtodock.zip https://extensions.gnome.org/extension-data/dash-to-dockmicxgx.gmail.com.v68.shell-extension.zip
	rm -rf  ~/.local/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com
	mkdir -p ~/.local/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com
	unzip -o /tmp/dash-to-dock/dashtodock.zip -d ~/.local/share/gnome-shell/extensions/dash-to-dock@micxgx.gmail.com/
	echo "Shell reload is required Alt+F2 r Enter"
#	git clone https://github.com/micheleg/dash-to-dock.git /tmp/dash-to-dock
#	cd /tmp/dash-to-dock && git checkout origin/tmp/gnome-3.36 && make && make install

gnome-unite-shell:
	rm -rf /tmp/gnome-unite-shell
	git clone https://github.com/hardpixel/unite-shell.git /tmp/gnome-unite-shell
	mv /tmp/gnome-unite-shell/unite@hardpixel.eu ~/.local/share/gnome-shell/extensions/unite@hardpixel.eu

# apt-cache show gnome-shell | grep Version
gnome-status-area-horizontal-spacing-prev:
	rm -rf /tmp/status-area-horizontal-spacing-gnome-shell-extension
	git clone git@gitlab.com:p91paul/status-area-horizontal-spacing-gnome-shell-extension.git /tmp/status-area-horizontal-spacing-gnome-shell-extension
	cd /tmp/status-area-horizontal-spacing-gnome-shell-extension && git checkout gnome3.2
	rm -rf ~/.local/share/gnome-shell/extensions/status-area-horizontal-spacing@mathematical.coffee.gmail.com
	mv /tmp/status-area-horizontal-spacing-gnome-shell-extension/status-area-horizontal-spacing@mathematical.coffee.gmail.com   ~/.local/share/gnome-shell/extensions/status-area-horizontal-spacing@mathematical.coffee.gmail.com

gnome-shell-system-monitor:
#	sudo $(APT_FRONTEND) apt install gir1.2-gtop-2.0 gir1.2-nm-1.0 gir1.2-clutter-1.0 gnome-system-monitor
	rm -rf /tmp/gnome-shell-system-monitor-applet
	git clone https://github.com/paradoxxxzero/gnome-shell-system-monitor-applet.git /tmp/gnome-shell-system-monitor-applet
	rm -rf ~/.local/share/gnome-shell/extensions/system-monitor@paradoxxx.zero.gmail.com
	mv /tmp/gnome-shell-system-monitor-applet/system-monitor@paradoxxx.zero.gmail.com ~/.local/share/gnome-shell/extensions/system-monitor@paradoxxx.zero.gmail.com

# Check issue  https://github.com/jwendell/gnome-shell-extension-timezone/issues/41
gnome-shell-extension-timezone:
	git clone https://github.com/jwendell/gnome-shell-extension-timezone.git ~/.local/share/gnome-shell/extensions/timezone@jwendell
	gnome-shell-extension-tool -e timezone@jwendell

gnome-shell-window-corner-preview:
	rm -rf /tmp/window-corner-preview
	git clone https://github.com/medenagan/window-corner-preview.git /tmp/window-corner-preview
	mv /tmp/window-corner-preview/window-corner-preview@fabiomereu.it ~/.local/share/gnome-shell/extensions/window-corner-preview@fabiomereu.it

gnome-shell-gnome-extension-quicktoggler:
	rm -rf /tmp/gnome-extension-quicktoggler
	git clone https://github.com/Shihira/gnome-extension-quicktoggler.git /tmp/gnome-extension-quicktoggler
	mv /tmp/gnome-extension-quicktoggler ~/.local/share/gnome-shell/extensions/quicktoggler@shihira.github.com

gnome-shell-put-windows:
	rm -rf /tmp/gnome-shell-extensions-negesti
	git clone git@github.com:negesti/gnome-shell-extensions-negesti.git /tmp/gnome-shell-extensions-negesti
	rm -rf ~/.local/share/gnome-shell/extensions/putWindow@clemens.lab21.org
	mv /tmp/gnome-shell-extensions-negesti  ~/.local/share/gnome-shell/extensions/putWindow@clemens.lab21.org
# /GNOME specific extensions

zsh-fzf:
	rm -rf ~/.oh-my-zsh/custom/plugins/fzf || true
	git clone https://github.com/junegunn/fzf.git ~/.oh-my-zsh/custom/plugins/fzf
	~/.oh-my-zsh/custom/plugins/fzf/install --bin
	mkdir -p ~/.oh-my-zsh/custom/plugins/fzf-zsh
	cp ~/dotfiles/helpers/fzf-zsh.plugin.zsh ~/.oh-my-zsh/custom/plugins/fzf-zsh

# +plugins=(... alias-tips)
zsh-alias-tips:
	rm -rf ~/.oh-my-zsh/custom/plugins/alias-tips || true
	git clone https://github.com/djui/alias-tips.git ~/.oh-my-zsh/custom/plugins/alias-tips

# +plugins=( ... git-extra-commands )
# https://github.com/unixorn/git-extra-commands
zsh-git-extra-commands:
	rm -rf ~/.oh-my-zsh/custom/plugins/git-extra-command || true
	git clone https://github.com/unixorn/git-extra-commands.git ~/.oh-my-zsh/custom/plugins/git-extra-command

# TERRAFORM

install-terraform-terraspace:
	gem-install terraspace

#https://github.com/GoogleCloudPlatform/terraformer
install-terraformer:
	curl -LO https://github.com/GoogleCloudPlatform/terraformer/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/GoogleCloudPlatform/terraformer/releases/latest | grep tag_name | cut -d '"' -f 4)/terraformer-all-linux-amd64
	chmod +x terraformer-all-linux-amd64
	mv terraformer-all-linux-amd64 ~/dotfiles/bin/terraformer
	chmod +x ~/dotfiles/bin/terraformer

	curl -LO https://github.com/GoogleCloudPlatform/terraformer/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/GoogleCloudPlatform/terraformer/releases/latest | grep tag_name | cut -d '"' -f 4)/terraformer-google-linux-amd64
	chmod +x terraformer-google-linux-amd64
	mv terraformer-google-linux-amd64 ~/dotfiles/bin/terraformer_google
	chmod +x ~/dotfiles/bin/terraformer_google

	curl -LO https://github.com/GoogleCloudPlatform/terraformer/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/GoogleCloudPlatform/terraformer/releases/latest | grep tag_name | cut -d '"' -f 4)/terraformer-aws-linux-amd64
	chmod +x terraformer-aws-linux-amd64
	mv terraformer-aws-linux-amd64 ~/dotfiles/bin/terraformer_aws
	chmod +x ~/dotfiles/bin/terraformer_aws

	curl -LO https://github.com/GoogleCloudPlatform/terraformer/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/GoogleCloudPlatform/terraformer/releases/latest | grep tag_name | cut -d '"' -f 4)/terraformer-kubernetes-linux-amd64
	chmod +x terraformer-kubernetes-linux-amd64
	mv terraformer-kubernetes-linux-amd64 ~/dotfiles/bin/terraformer_kubernetes
	chmod +x ~/dotfiles/bin/terraformer_kubernetes

install-terraform-docs:
	curl -sLo /tmp/terraform-docs.tar.gz https://github.com/terraform-docs/terraform-docs/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/terraform-docs/terraform-docs/releases/latest | grep tag_name | cut -d '"' -f 4)/terraform-docs-$(shell curl -s $(GH_CURL) https://api.github.com/repos/terraform-docs/terraform-docs/releases/latest | grep tag_name | cut -d '"' -f 4)-linux-amd64.tar.gz
	tar -xvzf /tmp/terraform-docs.tar.gz -C /tmp
	cp /tmp/terraform-docs ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/terraform-docs

install-terraform-tfschema:
	curl -sLo /tmp/tfschema.tar.gz https://github.com/minamijoyo/tfschema/releases/download/v0.3.0/tfschema_0.3.0_linux_amd64.tar.gz
	tar -xvzf /tmp/tfschema.tar.gz -C /tmp
	cp /tmp/tfschema ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/tfschema

install-terraform-infracost:
	curl -sLo /tmp/infracost.tar.gz https://github.com/infracost/infracost/releases/download/v0.10.35/infracost-linux-amd64.tar.gz
	tar -xvzf /tmp/infracost.tar.gz -C /tmp
	cp /tmp/infracost-linux-amd64 ~/dotfiles/bin/infracost
	chmod +x ~/dotfiles/bin/infracost

# interactive d3js-graphviz visualization for terraform graph (beta)
install-tflint:
	curl -sLo /tmp/tflint.zip https://github.com/terraform-linters/tflint/releases/download/$(shell curl -s $(GH_CURL) https://api.github.com/repos/terraform-linters/tflint/releases/latest | grep tag_name | cut -d '"' -f 4)/tflint_linux_amd64.zip
	cd /tmp && unzip -o tflint.zip
	mv /tmp/tflint ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/tflint
# /TERRAFORM


# HASHICORP
install-hashicorp-vault:
	curl -sLo ~/dotfiles/bin/vault.zip "https://releases.hashicorp.com/vault/1.0.1/vault_1.0.1_linux_amd64.zip"
	cd ~/dotfiles/bin/ && unzip -o vault.zip && chmod +x vault && rm vault.zip

install-hashicorp-terraform:
	curl -sLo /tmp/terraform.zip "https://releases.hashicorp.com/terraform/1.0.11/terraform_1.0.11_linux_amd64.zip"
	cd /tmp/ && unzip -o terraform.zip && chmod +x terraform && rm terraform.zip && mv terraform ~/dotfiles/bin/

install-hashicorp-packer:
	curl -sLo ~/dotfiles/bin/packer.zip "https://releases.hashicorp.com/packer/1.16.0/packer_1.16.0_linux_amd64.zip"
	cd ~/dotfiles/bin/ && unzip -o packer.zip && chmod +x packer && rm packer.zip

install-hashicorp-vagrant:
	curl -sLo ~/dotfiles/bin/vagrant.zip "https://releases.hashicorp.com/vagrant/2.4.9/vagrant_2.4.9_linux_amd64.zip"
	cd ~/dotfiles/bin/ && unzip -o -o vagrant.zip && chmod +x vagrant && rm vagrant.zip


#/HASHICORP

# GO

install-go-gimme:
	curl -sL -o ~/dotfiles/bin/gimme https://raw.githubusercontent.com/travis-ci/gimme/master/gimme
	chmod +x ~/dotfiles/bin/gimme

install-go-global:
	curl -sLo /tmp/go1.19.3.tar.gz  https://go.dev/dl/go1.19.3.linux-amd64.tar.gz
	sudo tar -C /usr/local -xzf /tmp/go1.19.3.tar.gz

go-rename:
	go get golang.org/x/tools/cmd/gorename

go-eg:
	go get golang.org/x/tools/cmd/eg

# /GO

# JAVA

install-jenv:
	rm -rf ~/.jenv || true
	git clone https://github.com/gcuisinier/jenv.git ~/.jenv
	echo "================================================="
	echo "Restart session, than once you have jenv"
	echo "jenv enable-plugins maven"
	echo "jenv enable-plugins export"
	echo "======== then discover java versions:"
	echo "update-alternatives --config java"
	echo "======== Add java versions as"
	echo "/usr/lib/jvm/java-11-openjdk-amd64/"
	echo "Validate install and checking both java -version and javac -version"
	echo "That should match"
	echo "run 'jenv doctor' in case of issues"

install-sdkman:
	curl -s https://get.sdkman.io | bash

# /JAVA

# CLOUDS

install-aws-key-importer:
	curl -sLo ~/dotfiles/bin/aws-key-importer https://github.com/Voronenko/aws-key-importer/releases/download/0.2.0/aws-key-importer-linux-amd64
	chmod +x ~/dotfiles/bin/aws-key-importer

install-aws-myaws:
	curl -sLo /tmp/myaws.tar.gz https://github.com/minamijoyo/myaws/releases/download/v0.3.10/myaws_v0.3.10_linux_amd64.tar.gz
	tar -xvzf /tmp/myaws.tar.gz -C ~/dotfiles/bin

install-aws-cw:
	curl -sLo /tmp/cw.tar.gz https://github.com/lucagrulla/cw/releases/download/v4.1.3/cw_4.1.3_Linux_x86_64.tar.gz
	tar -xvzf /tmp/cw.tar.gz -C /tmp
	mv /tmp/cw ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/cw

install-aws-vault:
	curl -L -o ~/dotfiles/bin/aws-vault https://github.com/99designs/aws-vault/releases/latest/download/aws-vault-linux-amd64
	chmod +x ~/dotfiles/bin/aws-vault
	aws-vault --version
	echo sudo apt install pinentry-tty -y  == or ===  sudo dnf install pinentry -y


# utility to speedup working with aws nodes via ssm
install-aws-ssm:
	curl -sLo /tmp/ssm.tar.gz https://github.com/disneystreaming/ssm-helpers/releases/download/v1.0.0/ssm-helpers_1.0.0_Linux_x86_64.tar.gz
	tar -xvzf /tmp/ssm.tar.gz -C /tmp
	mv /tmp/ssm ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/ssm

# https://github.com/peak/s5cmd/
install-aws-s5cmd:
	curl -sLo /tmp/s5cmd.tar.gz https://github.com/peak/s5cmd/releases/download/v1.1.0/s5cmd_1.1.0_Linux-64bit.tar.gz
	tar -xvzf /tmp/s5cmd.tar.gz -C /tmp
	cp /tmp/s5cmd ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/s5cmd

install-aws-cli:
	curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
	cd /tmp && unzip -o awscliv2.zip
	cd /tmp && sudo ./aws/install --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli --update

install-aws-sam:
	@echo "Installing AWS SAM CLI..."
	mkdir -p /tmp/sam-installation
	curl -L https://github.com/aws/aws-sam-cli/releases/latest/download/aws-sam-cli-linux-x86_64.zip -o /tmp/sam-installation/aws-sam-cli.zip
	unzip -o /tmp/sam-installation/aws-sam-cli.zip -d /tmp/sam-installation
	sudo /tmp/sam-installation/install --update
	rm -rf /tmp/sam-installation
	@echo "Verifying installation..."
	sam --version

install-ovh-nova:
	pipx install --force python-openstackclient

# https://console.aws.amazon.com/cloudformation/designer
# https://github.com/awslabs/aws-cfn-template-flip
install-aws-cfn-template-flip:
	pipx install --force cfn-flip

# https://github.com/salesforce/cloudsplaining
# eval "$(_CLOUDSPLAINING_COMPLETE=source_zsh cloudsplaining)"
install-aws-salesforce-cloudplaining:
	pipx install --force cloudsplaining

# https://github.com/salesforce/policy_sentry
# eval "$(_POLICY_SENTRY_COMPLETE=source_zsh policy_sentry)"
install-aws-salesforce-policy-sentry:
	pipx install --force policy_sentry
	echo "consider local initialization with 'policy_sentry initialize'"

install-digitalocean-cli:
	curl -sLo /tmp/doctl.tar.gz https://github.com/digitalocean/doctl/releases/download/v1.64.0/doctl-1.64.0-linux-amd64.tar.gz
	tar -xvzf /tmp/doctl.tar.gz -C ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/doctl
# / CLOUDS

# ESXI
# https://github.com/softasap/esxi-vm
install-esxi-govc:
	curl -L https://github.com/vmware/govmomi/releases/download/v0.21.0/govc_linux_amd64.gz | gunzip > ~/dotfiles/bin/govc
# /ESXI

fonts-swiss-knife: fonts-init fonts-awesome-terminal-fonts
	mkdir -p ~/.fonts

fonts-init:
	sudo $(APT_FRONTEND) apt install -y fontconfig

fonts-install-powerline:
	wget https://github.com/powerline/powerline/raw/develop/font/PowerlineSymbols.otf && \
	wget https://github.com/powerline/powerline/raw/develop/font/10-powerline-symbols.conf && \
	mkdir -p ~/.fonts/ && \
	mv PowerlineSymbols.otf ~/.fonts/ && \
	fc-cache -vf ~/.fonts

fonts-awesome-terminal-fonts:
	mkdir -p ~/.fonts
	curl -sLo ~/.fonts/devicons-regular.sh "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/devicons-regular.sh"
	curl -sLo ~/.fonts/devicons-regular.ttf "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/devicons-regular.ttf"
	curl -sLo ~/.fonts/fontawesome-regular.sh "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/fontawesome-regular.sh"
	curl -sLo ~/.fonts/fontawesome-regular.ttf "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/fontawesome-regular.ttf"
	curl -sLo ~/.fonts/octicons-regular.sh "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/octicons-regular.sh"
	curl -sLo ~/.fonts/octicons-regular.ttf "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/octicons-regular.ttf"
	curl -sLo ~/.fonts/pomicons-regular.sh "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/pomicons-regular.sh"
	curl -sLo ~/.fonts/pomicons-regular.ttf "https://raw.githubusercontent.com/gabrielelana/awesome-terminal-fonts/master/build/pomicons-regular.ttf"
	fc-cache -fv ~/.fonts
	fc-list | grep "FontAwesome"

fonts-source-code-pro:
	mkdir -p ~/.fonts
	curl -sLo ~/.fonts/SourceCodeVariable-Italic.otf "https://github.com/adobe-fonts/source-code-pro/releases/download/variable-fonts/SourceCodeVariable-Italic.otf"
	curl -sLo ~/.fonts/SourceCodeVariable-Italic.ttf "https://github.com/adobe-fonts/source-code-pro/releases/download/variable-fonts/SourceCodeVariable-Italic.ttf"
	curl -sLo ~/.fonts/SourceCodeVariable-Roman.otf "https://github.com/adobe-fonts/source-code-pro/releases/download/variable-fonts/SourceCodeVariable-Roman.otf"
	curl -sLo ~/.fonts/SourceCodeVariable-Roman.ttf "https://github.com/adobe-fonts/source-code-pro/releases/download/variable-fonts/SourceCodeVariable-Roman.ttf"
	fc-cache -fv ~/.fonts
	fc-list | grep "SourceCodeVariable"
fonts-sourcecodepro-patched-nerd:
	mkdir -p ~/.fonts
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-Black.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-Black.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-BlackItalic.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-BlackItalic.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-Bold.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-Bold.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-BoldItalic.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-BoldItalic.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-ExtraLight.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-ExtraLight.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-ExtraLightItalic.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-ExtraLightItalic.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-Italic.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-Italic.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-Light.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-Light.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-LightItalic.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-LightItalic.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-Medium.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-Medium.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-MediumItalic.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-MediumItalic.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-Regular.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-Regular.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-SemiBold.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-SemiBold.ttf
	curl -sLo ~/.fonts/SauceCodeProNerdFontMono-SemiBoldItalic.ttf https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/patched-fonts/SourceCodePro/SauceCodeProNerdFontMono-SemiBoldItalic.ttf
	fc-cache -fv ~/.fonts
	fc-list | grep "Source Code"

fonts-saucecodepro-patched-powerline:
	mkdir -p ~/.fonts && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Black\ Italic\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Black%20Italic%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Black\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Black%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Bold\ Italic\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Bold%20Italic%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Bold\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Bold%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ ExtraLight\ Italic\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20ExtraLight%20Italic%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ ExtraLight\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20ExtraLight%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Italic\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Italic%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Light\ Italic\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Light%20Italic%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Light\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Light%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Medium\ Italic\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Medium%20Italic%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Medium\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Medium%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Semibold\ Italic\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Semibold%20Italic%20Nerd%20Font%20Complete%20Mono.otf && \
	curl -sLo ~/.fonts/Sauce\ Code\ Pro\ Semibold\ Nerd\ Font\ Complete\ Mono.otf https://github.com/powerline/fonts/raw/master/SourceCodePro/Sauce%20Code%20Pro%20Semibold%20Nerd%20Font%20Complete%20Mono.otf && \
	fc-cache -vf ~/.fonts/

z-clean-downloads:
	rm ~/Downloads/*.rdp


# LAPTOP
# Free terminal based CPU monitoring tool for Linux
throttling-stui:
	pipx install --force s-tui

install-vmware-ovftool:
	curl -sLo /tmp/ovftool.bundle https://raw.githubusercontent.com/smarunich/avitoolbox/master/files/VMware-ovftool-4.3.0-7948156-lin.x86_64.bundle
	md5sum /tmp/ovftool.bundle
	@echo d0dd9006d720a26278b94591a4111457   ovftool.bundle
	chmod +x /tmp/ovftool.bundle
	echo sudo /tmp/ovftool.bundle --eulas-agreed --required --console

# interactive https proxy https://mitmproxy.org/
install-mitmproxy-org:
	curl -sLo /tmp/mitmproxy.tar.gz https://downloads.mitmproxy.org/12.2.0/mitmproxy-12.2.0-linux-x86_64.tar.gz
	tar -xvzf /tmp/mitmproxy.tar.gz -C ~/dotfiles/bin

install-screenshot-tool:
	curl -sLo /tmp/ksnip.deb https://github.com/ksnip/ksnip/releases/download/v1.8.0/ksnip-1.8.0.deb
	sudo $(APT_FRONTEND) apt install -y /tmp/ksnip.deb

# /LAPTOP


# AWS

#https://aws.amazon.com/serverless/sam/
install-aws-sam-cli:
	mkdir -p /tmp/aws-sam-cli
	curl -sLo /tmp/aws-sam-cli/aws-sam-cli.zip https://github.com/aws/aws-sam-cli/releases/latest/download/aws-sam-cli-linux-x86_64.zip
	mkdir -p ~/apps/aws-sam-cli
	unzip -o /tmp/aws-sam-cli/aws-sam-cli.zip -d ~/apps/aws-sam-cli/
	cd ~/apps/aws-sam-cli/ && sudo ./install --update

#https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html#install-plugin-linux
install-aws-session-manager-plugin:
	curl "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/ubuntu_64bit/session-manager-plugin.deb" -o "/tmp/session-manager-plugin.deb"
	sudo dpkg -i /tmp/session-manager-plugin.deb

# /AWS

# SECURITY

sec-nmap-sandmap:
	sudo $(APT_FRONTEND) apt-get install -y proxychains
	rm -rf /tmp/sandmap && cd /tmp && git clone --recursive https://github.com/trimstray/sandmap
	cd /tmp/sandmap && sudo ./setup.sh install
	echo use sandmap

sec-expoit-suggest:
	curl -sLo ~/dotfiles/bin/linux-exploit-suggester.sh https://raw.githubusercontent.com/mzet-/linux-exploit-suggester/master/linux-exploit-suggester.sh
	chmod +x ~/dotfiles/bin/linux-exploit-suggester.sh

sec-steampipe:
	curl -sLo /tmp/steampipe.deb https://github.com/turbot/steampipe/releases/download/v2.3.5/steampipe_linux_amd64.deb
	sudo dpkg -i /tmp/steampipe.deb
	steampipe plugin install hub.steampipe.io/plugins/turbot/aws@latest


# /SECURITY


# DOCUMENTATION

# https://www.mkdocs.org/
install-mkdocs:
	pipx install --force mkdocs

# Small markdown to confluence
install-confluence-mark:
	curl -sLo /tmp/confluencemark.tar.gz https://github.com/kovetskiy/mark/releases/download/4.1/mark_4.1_Linux_x86_64.tar.gz
	tar -xvzf /tmp/confluencemark.tar.gz -C /tmp
	cp /tmp/mark ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/mark

#/ DOCUMENTATION

# GARBAGE

install-phpmd:
	curl -sLo ~/dotfiles/bin/phpmd https://phpmd.org/static/latest/phpmd.phar
	chmod +x ~/dotfiles/bin/phpmd

install-php-symphony-cli:
	curl -sLo /tmp/symfony.gz https://github.com/symfony/cli/releases/download/v4.18.4/symfony_linux_amd64.gz
	gunzip /tmp/symfony.gz
	mv /tmp/symfony ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/symfony
# /PHP


# RUNS

run-octant-remote:
	octant --listener-addr 0.0.0.0:7777

# Database modelling tools

install-dbtools-terra-er:
	curl -sLo ~/dotfiles/bin/terra.jar https://github.com/rterrabh/TerraER/releases/download/TerraER3.11/TerraER3.11.jar

install-dbtools-schemaspy:
	curl -sLo ~/dotfiles/bin/schemaspy.jar https://github.com/schemaspy/schemaspy/releases/download/v6.1.0/schemaspy-6.1.0.jar

install-dbtools-dbml-cli-npm:
	which npm
	sudo npm install -g @dbml/cli
	@echo dbml2sql schema.dbml
	@echo dbml2sql schema.dbml --mysql
	@echo "dbml2sql <path-to-dbml-file> [--mysql|--postgres] [-o|--out-file <output-filepath>]"
	@echo sql2dbml dump.sql --postgres
	@echo sql2dbml --mysql dump.sql -o mydatabase.dbml
	@echo "sql2dbml <path-to-sql-file> [--mysql|--postgres] [-o|--out-file <output-filepath>]"

# Backup tools
# https://github.com/borgbackup/borg — latest stable 1.x (asset name is 1.4.x-series naming)
install-borg:
	@set -euo pipefail; \
	TAG=$$(curl -fsSL "https://api.github.com/repos/borgbackup/borg/releases?per_page=100" | grep '"tag_name"' | grep -oE '"1\.[0-9]+\.[0-9]+"' | cut -d'"' -f2 | sort -V | tail -1); \
	if [ -z "$$TAG" ]; then echo "Failed to fetch borg 1.x tag from GitHub API"; exit 1; fi; \
	echo "Installing borg $$TAG (linux x86_64)"; \
	curl -fsSL -o $(HOME)/dotfiles/bin/borg "https://github.com/borgbackup/borg/releases/download/$$TAG/borg-linux-glibc231-x86_64"; \
	chmod +x $(HOME)/dotfiles/bin/borg; \
	$(HOME)/dotfiles/bin/borg --version; \
	echo "To link globally,"; \
	echo "sudo ln -s $(HOME)/dotfiles/bin/borg /usr/local/bin/borg"

# https://github.com/witten/borgmatic
install-borg-borgmatic:
	pipx install borgmatic

# https://vorta.borgbase.com/
install-borg-ui-vorta:
	pipx install --force vorta

# security

install-rengine:
	mkdir -p ~/apps
	git clone git@github.com:yogeshojha/rengine.git ~/apps/rengine
	cd ~/apps/rengine && make build

# https://ostechnix.com/debian-goodies-a-set-of-useful-utilities-for-debian-and-ubuntu-users/
# https://blog.sleeplessbeastie.eu/2015/03/02/how-to-verify-installed-packages/
# https://www.tecmint.com/install-rootkit-hunter-scan-for-rootkits-backdoors-in-linux/
install-base-security:
	sudo $(APT_FRONTEND) apt-get install -y lynis debian-goodies needrestart debsums debsecan rkhunter

# /security

# swagger

install-misc-swagen:
	rm -rf /tmp/swagen || true
	mkdir -p /tmp/swagen
	git clone https://github.com/minitauros/swagen.git /tmp/swagen
	cd /tmp/swagen && go build -o ~/dotfiles/bin/swagen main.go

install-misc-albert-source:
	# build deps per upstream (Qt6 >= 6.4, QCoro6, cmake >= 3.26); parallel
	# build so the compile fits the suite's per-target timeout
	# build deps verbatim from upstream .docker/ubuntu.Dockerfile (24.04)
	sudo $(APT_FRONTEND) apt-get install --no-install-recommends -y ccache cmake g++ libarchive-dev libgl1-mesa-dev libglvnd-dev libqalculate-dev libqt6opengl6-dev libqt6sql6-sqlite libqt6svg6-dev libxml2-utils make pkg-config python3-dev qcoro-qt6-dev qt6-base-dev qt6-l10n-tools qt6-scxml-dev qt6-tools-dev qt6-tools-dev-tools qtkeychain-qt6-dev ninja-build
	rm -rf $(HOME)/albert
	git clone --depth 1 --recursive https://github.com/albertlauncher/albert.git $(HOME)/albert
	cmake -B $(HOME)/albert/build -S $(HOME)/albert -DCMAKE_BUILD_TYPE=Release -GNinja
	cmake --build $(HOME)/albert/build --parallel $$(nproc)
	echo "Binary at $(HOME)/albert/build — plugins: https://github.com/bergercookie/awesome-albert-plugins"

install-misc-albert-plugins:
	rm -rf ~/.local/share/albert/org.albert.extension.python/modules || true
	git clone https://github.com/bergercookie/awesome-albert-plugins.git ~/.local/share/albert/org.albert.extension.python/modules

# https://software.opensuse.org/download.html?project=home:manuelschneid3r&package=albert
# copy blocks from ^^
# known hack curl -fsSL https://build.opensuse.org/projects/home:manuelschneid3r/signing_keys/download?kind=gpg | gpg --dearmor > /etc/apt/trusted.gpg.d/home_manuelschneid3r.gpg
install-misc-albert-deb:
	echo 'deb http://download.opensuse.org/repositories/home:/manuelschneid3r/xUbuntu_24.04/ /' | sudo tee /etc/apt/sources.list.d/home:manuelschneid3r.list
	curl -fsSL https://download.opensuse.org/repositories/home:manuelschneid3r/xUbuntu_24.04/Release.key | gpg --dearmor | sudo tee /etc/apt/trusted.gpg.d/home_manuelschneid3r.gpg > /dev/null
	sudo apt update
	sudo $(APT_FRONTEND) apt install -y albert
	echo "Consider installing plugins from  https://github.com/bergercookie/awesome-albert-plugins"

install-misc-youtube-dl:
	curl -sLo ~/dotfiles/bin/youtube-dl https://github.com/ytdl-org/youtube-dl/releases/download/2021.01.16/youtube-dl
	chmod +x ~/dotfiles/bin/youtube-dl
	echo youtube-dl -i ..playlist..

install-misc-cadvisor:
	curl -sLo ~/dotfiles/bin/cadvisor https://github.com/google/cadvisor/releases/download/v0.38.7/cadvisor
	chmod +x ~/dotfiles/bin/cadvisor


# replace system python with custom
#add-apt-repository ppa:deadsnakes/ppa
#apt install python3.8
# update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.8 1


# https://github.com/CoatiSoftware/Sourcetrail
install-db-postgres-pgcli:
	pipx install --force pgcli
	# Ubuntu 24.04: pgcli's psycopg gets no usable libpq — inject the
	# binary wheel or pgcli dies with "no pq wrapper available".
	pipx inject pgcli psycopg-binary
	echo "Usage: pgcli DBURI"

install-db-mysql-mycli:
	pipx install --force mycli

# https://github.com/hatarist/clickhouse-cli
install-db-cli-clickhouse:
	pipx install --force clickhouse-cli

CHTAG = $(shell curl -s $(GH_CURL) https://api.github.com/repos/ClickHouse/ClickHouse/releases/latest | sed -n 's/.*"tag_name": *"\(v[^"]*\)".*/\1/p')
CHVER = $(subst -stable,,$(subst v,,$(CHTAG)))
install-db-cli-clickhouse-native:
	# packages.clickhouse.com 403s from some networks and the legacy apt-key
	# repo is dead; install the official debs from GitHub releases instead.
	sudo $(APT_FRONTEND) apt-get install -y curl
	curl -fsSL -o /tmp/clickhouse-common-static.deb "https://github.com/ClickHouse/ClickHouse/releases/download/$(CHTAG)/clickhouse-common-static_$(CHVER)_amd64.deb"
	curl -fsSL -o /tmp/clickhouse-client.deb "https://github.com/ClickHouse/ClickHouse/releases/download/$(CHTAG)/clickhouse-client_$(CHVER)_amd64.deb"
	sudo $(APT_FRONTEND) apt-get install -y /tmp/clickhouse-common-static.deb /tmp/clickhouse-client.deb
	clickhouse-client --version

testssl:
	git clone --depth 1 git@github.com:drwetter/testssl.sh.git $(HOME)/dotfiles/bin/testssl

# for mqtt consider http://mqtt-explorer.com/
install-queue-plumber:
	curl -sLo ~/dotfiles/bin/plumber https://github.com/batchcorp/plumber/releases/download/v1.0.4/plumber-linux
	chmod +x ~/dotfiles/bin/plumber

install-bitwarden-cli:
	curl -sLo /tmp/bw.zip "https://vault.bitwarden.com/download/?app=cli&platform=linux"
	unzip -o /tmp/bw.zip -d ~/dotfiles/bin
	chmod +x ~/dotfiles/bin/bw

# http://www.ddcutil.com/
# ddcutil capabilities | grep Brightness
# get bright
# sudo ddcutil getvcp 10
# set bright
# sudo ddcutil setvcp 10 70
install-ddcutil:
	sudo $(APT_FRONTEND) apt install -y ddcutil

install-asdf:
	git clone https://github.com/asdf-vm/asdf.git ~/.asdf --branch v0.10.2

# https://github.com/johannesjo/linux-window-session-manager
install-lwsm:
	sudo npm install -g linux-window-session-manager
#

install-docker-compose:
	curl -sLo ~/dotfiles/bin/docker-compose  "https://github.com/docker/compose/releases/download/v2.33.0/docker-compose-$(shell uname -s)-$(shell uname -m)"
	chmod +x ~/dotfiles/bin/docker-compose
	echo to make it available globally, use
	echo sudo cp ~/dotfiles/bin/docker-compose /usr/bin/

update-open-ssl:
	mkdir /tmp/openssl
	cd /tmp/openssl && \
	wget https://www.openssl.org/source/openssl-1.1.1q.tar.gz && \
	wget https://www.openssl.org/source/openssl-1.1.1q.tar.gz.sha256 && \
	echo "$(cat openssl-1.1.1q.tar.gz.sha256) openssl-1.1.1q.tar.gz" | sha256sum --check && \
	tar -zxf openssl-1.1.1q.tar.gz && \
	cd openssl-1.1.1q && \
	./config && \
	make && \
	make test && \
	sudo make install

install-komiser:
	curl -sLo ~/dotfiles/bin/komiser https://github.com/mlabouardy/komiser/releases/latest/download/komiser_Linux_x86_64
	chmod +x ~/dotfiles/bin/komiser

# https://code.visualstudio.com/docs/setup/linux
install-vscode:
	curl -fsSL "https://packages.microsoft.com/keys/microsoft.asc" | sudo gpg --dearmor --yes -o /usr/share/keyrings/microsoft.gpg
	echo "deb [signed-by=/usr/share/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/code stable main" | sudo tee /etc/apt/sources.list.d/vscode.list
	sudo $(APT_FRONTEND) apt-get update
	sudo $(APT_FRONTEND) apt-get install -y code

# https://github.com/prometheus-community/vscode-promql
install-vscode-promql:
	curl -sLo /tmp/vscode-promql-0.3.1.vsix https://github.com/prometheus-community/vscode-promql/releases/download/v0.3.1/vscode-promql-0.3.1.vsix
	code --install-extension /tmp/vscode-promql-0.3.1.vsix

install-pyenv:
	git clone https://github.com/pyenv/pyenv.git ~/.pyenv
	echo "Installing virtualenv plugin"
	git clone https://github.com/pyenv/pyenv-virtualenv.git ~/.pyenv/plugins/pyenv-virtualenv
	echo "Usage: pyenv virtualenv 3.9.15 name-of-virtual-env"

gpg-import-my-keys:
	curl https://keybase.io/voronenko/pgp_keys.asc | gpg --import
        # test using
	# export GPG_TTY=$(tty)
        # followed by
        # echo "foobar" | gpg --sign --armor

restart-gpg:
	echo "Clearing memory about key"
	gpg-connect-agent 'scd serialno' 'learn --force' /bye
	gpgconf --kill gpg-agent || true
	pkill gpg-agent || true
	gpg2 -K
	@echo "-----------------------------------------"
	gpg2 --card-status || true
	@echo "-----------------------------------------"
	gpg2 --list-secret-keys --keyid-format LONG
	@echo "-----------------------------------------"
	@echo Test signing with:
	@echo "echo \"test\" | gpg2 --clearsign"
	@echo Test encrypting with:
	@echo gpg --output test.txt.gpg --encrypt --recipient F262FB038EFB3A88 ~/.zshrc
	@echo Test decrypting with:
	@echo gpg --decrypt ./test.txt.gpg
	@echo Test signing with:
	@echo "echo 'TEST' | gpg --debug 1024 --armor --local-user F262FB038EFB3A88 --sign"

install-gitcrypt:
	curl -sLo ~/dotfiles/bin/git-crypt https://github.com/AGWA/git-crypt/releases/download/0.7.0/git-crypt-0.7.0-linux-x86_64
	chmod +x ~/dotfiles/bin/git-crypt
	@echo statically linked, if you see error on referring to this library
	@echo sudo cp ~/dotfiles/bin/libcrypto.so.1.1 /usr/lib/x86_64-linux-gnu

install-hetzner-cli:
	curl -sLo /tmp/hetzner.tar.gz https://github.com/hetznercloud/cli/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/hetznercloud/cli/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/hcloud-linux-amd64.tar.gz
	tar -xvzf /tmp/hetzner.tar.gz -C /tmp
	mv /tmp/hcloud ~/dotfiles/bin/
	chmod +x ~/dotfiles/bin/hcloud

install-local-webhook:
	curl -sLo /tmp/webhook.tar.gz  https://github.com/adnanh/webhook/releases/download/2.8.2/webhook-linux-amd64.tar.gz
	tar -xzvf /tmp/webhook.tar.gz -C /tmp
	mv /tmp/webhook-linux-amd64/webhook ~/dotfiles/bin/webhook
	chmod +x ~/dotfiles/bin/webhook

install-gilt:
	curl -sLo ~/dotfiles/bin/gilt https://github.com/retr0h/gilt/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/retr0h/gilt/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/gilt_2.2.4_linux_amd64
	chmod +x ~/dotfiles/bin/gilt

install-pipx:
	sudo $(APT_FRONTEND) apt install -y pipx
	pipx ensurepath

install-pipx-pgcli:
	pipx install --force pgcli

install-pipx-poetry:
	pipx install --force poetry
	pipx inject poetry "poetry-plugin-export"
	pipx inject poetry "poetry-plugin-shell"

install-pipx-papermill:
	pipx install --force papermill

install-pipx-autorandr:
	pipx install --force autorandr

install-pipx-glances:
	pipx install --force glances

# https://pre-commit.com/
install-pipx-pre-commit:
	pipx install --force pre-commit
	git config --global init.templateDir ~/.git-template
	pre-commit init-templatedir ~/.git-template

install-pipx-nbdime:
	pipx install --force nbdime

install-pipx-nbstripout:
	pipx install --force nbstripout

install-pipx-nitrokeyapp:
	pipx install --force nitrokeyapp

install-pipx-open-webui:
	pipx install --force open-webui

install-pipx-pynitrokey:
	pipx install --force pynitrokey

install-pipx-uv:
	pipx install --force uv

install-pipx-adr:
	pipx install --force adr-tools-python

install-pipx-pandoc-mermaid-filter:
	pipx install pandoc-mermaid-filter

install-pipx-pandoc-plantuml-filter:
	pipx install pandoc-plantuml-filter

install-pipx-pipenv:
	pipx install pipenv

install-pipx-detect-secrets:
	pipx install detect-secrets

install-pipx-yamllint:
	pipx install yamllint

install-pipx-ansible-lint:
	pipx install ansible-lint

install-pipx-virtualenv:
	pipx install virtualenv

install-pipx-toggl:
	pipx install toggl

# shortcut: "dotenv" on PyPI is a different, untrusted package; the script comes from python-dotenv
install-pipx-dotenv:
	pipx install "python-dotenv[cli]"

install-pipx-s-tui:
	pipx install s-tui

install-pipx-cfn-flip:
	pipx install cfn-flip

# used by helpers/ipython_nb_shell.sh
install-pipx-pygments:
	pipx install pygments

dotfiles-set-git-remote:
	git remote set-url origin git@github.com:Voronenko/dotfiles.git

install-solidtime-client:
	@LATEST_TAG=$$(curl -s $(GH_CURL) https://api.github.com/repos/solidtime-io/solidtime-desktop/releases/latest \
		| grep tag_name | cut -d '"' -f 4); \
	URL="https://github.com/solidtime-io/solidtime-desktop/releases/download/$${LATEST_TAG}/solidtime-amd64.deb"; \
	echo "Latest Solidtime Desktop version: $${LATEST_TAG}"; \
	echo "Download URL: $${URL}"; \
	if [ "$${SOLIDTIME_AUTOINSTALL:-0}" = "1" ]; then ans=y; else read -p "Install Solidtime Desktop $${LATEST_TAG}? [y/N] " ans; fi; \
	if [ "$$ans" = "y" ] || [ "$$ans" = "Y" ]; then \
		echo "Downloading…"; \
		curl -sLo /tmp/solidtime.deb "$${URL}"; \
		echo "Installing…"; \
		sudo apt install -y /tmp/solidtime.deb; \
	else \
		echo "Canceled."; \
	fi

install-kitty-terminal:
	./config/kitty/get_kitty_terminal.sh
	ln -sf ~/.local/kitty.app/bin/kitty ~/.local/kitty.app/bin/kitten ~/.local/bin/ || echo "Link exists?"
	rm -f ~/.local/share/applications && mkdir -p ~/.local/share/applications && cp ~/.local/kitty.app/share/applications/kitty.desktop ~/.local/share/applications/
	sed -i "s|Icon=kitty|Icon=$(shell readlink -f ~)/.local/kitty.app/share/icons/hicolor/256x256/apps/kitty.png|g" ~/.local/share/applications/kitty*.desktop
	sed -i "s|Exec=kitty|Exec=$(shell readlink -f ~)/.local/kitty.app/bin/kitty|g" ~/.local/share/applications/kitty*.desktop
upgrade-kitty-terminal:
	./config/kitty/get_kitty_terminal.sh

# AI

install-ai-goose:
	@set -e; \
	LATEST_TAG="$$(curl -fsSL $(GH_CURL) https://api.github.com/repos/block/goose/releases/latest \
		| sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p')"; \
	echo "Latest goose release: $$LATEST_TAG"; \
	echo "Downloading installer..."; \
	curl -fsSL \
		"https://github.com/block/goose/releases/download/$$LATEST_TAG/download_cli.sh" \
		-o /tmp/download_goose_cli.sh; \
	chmod +x /tmp/download_goose_cli.sh; \
	echo "Installing goose to $$HOME/dotfiles/bin"; \
	GOOSE_BIN_DIR="$$HOME/dotfiles/bin" \
		bash /tmp/download_goose_cli.sh

install-desktop-ai-goose:
	@set -e; \
	echo "Detecting latest goose desktop release..."; \
	RELEASE_JSON="$$(curl -fsSL $(GH_CURL) https://api.github.com/repos/block/goose/releases/latest)"; \
	TAG="$$(echo "$$RELEASE_JSON" | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p')"; \
	DEB_URL="$$(echo "$$RELEASE_JSON" \
		| sed -n 's/.*"browser_download_url":[[:space:]]*"\([^"]*goose_[^"]*_amd64\.deb\)".*/\1/p')"; \
	if [ -z "$$DEB_URL" ]; then \
		echo "ERROR: amd64 .deb not found for $$TAG"; \
		exit 1; \
	fi; \
	DEB_FILE="/tmp/$$(basename $$DEB_URL)"; \
	echo "Latest version: $$TAG"; \
	echo "Downloading $$DEB_FILE"; \
	curl -fsSL "$$DEB_URL" -o "$$DEB_FILE"; \
	echo "Installing goose desktop (requires sudo)..."; \
	sudo apt install -y "$$DEB_FILE"; \
	echo "goose desktop installed successfully"

install-ai-hf:
	pipx install --force huggingface_hub

install-cypher-shell:
	curl -L -o /tmp/cypher-shell.deb https://dist.neo4j.org/cypher-shell/cypher-shell_5.26.20_all.deb
	sudo dpkg -i /tmp/cypher-shell.deb || sudo apt-get -f install -y
	rm -f /tmp/cypher-shell.deb
	echo "The /usr/]bin/cypher-shell bash script should call org.neo4j.shell.Main instead of org.neo4j.shell.startup.CypherShellBoot."
	echo "These classes are in cypher-shell-5.26.20.jar. The directory containing the jar should be in the CLASSPATH variable in [/usr/]bin/cypher-shell."

install-md-generation: install-pipx-pandoc-mermaid-filter install-pipx-pandoc-plantuml-filter
	sudo $(APT_FRONTEND) apt install -y pandoc
	# puppeteer's chromium needs these shared libs on a bare 24.04 box
	sudo $(APT_FRONTEND) apt install -y libnss3 libnspr4 libatk1.0-0t64 libatk-bridge2.0-0t64 libcups2t64 libdrm2 libxkbcommon0 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 libgbm1 libasound2t64 libpango-1.0-0 libcairo2
	sudo npm install -g @mermaid-js/mermaid-cli
	sudo $(APT_FRONTEND) apt install -y texlive-xetex

install-node-bun:
	@set -e; \
	tmp_dir=$$(mktemp -d); \
	curl -L https://github.com/oven-sh/bun/releases/latest/download/bun-linux-x64.zip -o $$tmp_dir/bun.zip; \
	unzip -o -q $$tmp_dir/bun.zip -d $$tmp_dir; \
	mv $$tmp_dir/bun-linux-x64/bun $$HOME/dotfiles/bin/bun; \
	chmod +x $$HOME/dotfiles/bin/bun; \
	rm -rf $$tmp_dir; \
	echo "bun installed to $$HOME/dotfiles/bin/bun"
	ln -s $(HOME)/dotfiles/bin/bun $(HOME)/dotfiles/bin/bunx

install-ai-opencode:
	@set -euo pipefail; \
	mkdir -p "$(CURDIR)/bin"; \
	os="$$(uname -s | tr '[:upper:]' '[:lower:]')"; \
	case "$$os" in \
		darwin*) archive="opencode-darwin-x64.zip" ;; \
		linux*)  archive="opencode-linux-x64.tar.gz" ;; \
		*) echo "unsupported os: $$os"; exit 1 ;; \
	esac; \
	url="https://github.com/anomalyco/opencode/releases/latest/download/$$archive"; \
	tmp="$$(mktemp -d)"; \
	echo "Downloading $$url"; \
	curl -fsSL "$$url" -o "$$tmp/$$archive"; \
	case "$$archive" in \
		*.tar.gz) tar -xzf "$$tmp/$$archive" -C "$$tmp" ;; \
		*.zip) unzip -o -q "$$tmp/$$archive" -d "$$tmp" ;; \
	esac; \
	mv "$$tmp/opencode" "$(CURDIR)/bin/opencode"; \
	chmod +x "$(CURDIR)/bin/opencode"; \
	rm -rf "$$tmp"; \
	echo "Installed to $(CURDIR)/bin/opencode"

# https://github.com/netblue30/firejail/releases/download/0.9.64.2/firejail_0.9.64.2_1_amd64.deb
# https://github.com/iann0036/iamlive

# https://gitlab.com/nowayout/prochunter
# https://github.com/fatedier/frp

# https://github.com/grafana/grizzly
# https://github.com/cznewt/jsonnet-utils
# python -m pip install git+https://github.com/cznewt/jsonnet-utils.git

# https://github.com/satyanash/promql-jsonnet

#https://github.com/gruntwork-io/git-xargs/releases

#https://github.com/DominicBreuker/pspy

#https://github.com/go-acme/lego

# https://github.com/quarkslab/kdigger

# Generic command-line automation tool (no X!)
# https://github.com/ReimuNotMoe/ydotool


# Logi

# sudo add-apt-repository ppa:solaar-unifying/stable
# sudo apt update
#  sudo apt install solaar

# https://github.com/norwoodj/helm-docs

# https://blog.jetbrains.com/idea/2022/12/http-client-cli-run-requests-and-tests-on-ci/

# csv processing
# sudo pip install csvkit

# terminal command in browser
# https://github.com/sorenisanerd/gotty


# Mermaid cli
#	npm install -g @mermaid-js/mermaid-cli


# TESTING — molecule suite (tests/molecule/dotfiles): installs the selected
# make targets on a VM (libvirt, cloud-image/ubuntu-24.04) and verifies each
# produced binary. First run: cd tests && poetry install. No `molecule test`
# idempotence phase (make targets re-download, they are not idempotent).
# Flock serializes runs: two molecules against one VM interleave their
# make loops (libvirt domain + ~/.cache/molecule state are not locked).
MOL_LOCK = flock ~/.cache/molecule/dotfiles.lock

molecule-dotfiles:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule converge -s dotfiles && poetry run molecule verify -s dotfiles'

molecule-dotfiles-converge:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule converge -s dotfiles'

molecule-dotfiles-verify:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule verify -s dotfiles'

molecule-dotfiles-destroy:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule destroy -s dotfiles'

molecule-dotfiles-login:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule login -s dotfiles'

# All-installs mode: static list first (installs helm/krew/pipx deps),
# then every install-* target enumerated from this Makefile. Long run.
molecule-dotfiles-all:
	$(MOL_LOCK) bash -c 'cd tests && DOTFILES_ALL_INSTALLS=1 poetry run molecule converge -s dotfiles && poetry run molecule verify -s dotfiles'

# bootstrap.sh full end-to-end: fresh-box flow via real GitHub clone,
# config linking, rm -rf ~/dotfiles, re-entry, symlink validation.
molecule-bootstrapfull:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule converge -s bootstrapfull && poetry run molecule verify -s bootstrapfull'

molecule-bootstrapfull-converge:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule converge -s bootstrapfull'

molecule-bootstrapfull-verify:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule verify -s bootstrapfull'

molecule-bootstrapfull-destroy:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule destroy -s bootstrapfull'

molecule-bootstrapfull-login:
	$(MOL_LOCK) bash -c 'cd tests && poetry run molecule login -s bootstrapfull'

# Release tooling: git-chglog (.chglog/) renders CHANGELOG.md from the
# conventional commit history; tags follow the repo's vYYYYMMDD convention.
install-chglog:
	@set -euo pipefail; \
	CHGLOG_VERSION=$$(curl -sf $(GH_CURL) https://api.github.com/repos/git-chglog/git-chglog/releases/latest | grep '"tag_name":' | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/'); \
	[ -n "$$CHGLOG_VERSION" ] || { echo "Empty version (GitHub API rate limit?)"; exit 1; }; \
	echo "Downloading git-chglog version $$CHGLOG_VERSION..."; \
	curl -sfLo /tmp/git-chglog.tar.gz "https://github.com/git-chglog/git-chglog/releases/download/$$CHGLOG_VERSION/git-chglog_$${CHGLOG_VERSION#v}_linux_amd64.tar.gz"; \
	mkdir -p /tmp/chglog && tar -xzf /tmp/git-chglog.tar.gz -C /tmp/chglog; \
	cp /tmp/chglog/git-chglog ~/dotfiles/bin; \
	chmod +x ~/dotfiles/bin/git-chglog; \
	rm -rf /tmp/chglog /tmp/git-chglog.tar.gz; \
	echo "Installed ~/dotfiles/bin/git-chglog"

# Release: regen CHANGELOG, commit it, tag vYYYYMMDD, push. Refuses on a
# dirty tree; one release per day (existing same-day tag aborts loudly).
release: install-chglog
	@test -z "$$(git status --porcelain)" || { echo "REFUSING: working tree not clean — commit first"; git status --short; exit 1; }
	@~/dotfiles/bin/git-chglog -o CHANGELOG.md
	@if git diff --quiet -- CHANGELOG.md; then echo "CHANGELOG.md unchanged"; else git add CHANGELOG.md && git commit -m "docs(release) regenerate CHANGELOG"; fi
	@TAG="v$$(date +%Y%m%d)"; \
	if git rev-parse -q --verify "refs/tags/$$TAG" >/dev/null; then \
		echo "REFUSING: tag $$TAG already exists — one release per day"; exit 1; \
	fi; \
	git tag "$$TAG" && git push origin master && git push origin "$$TAG" && echo "Released $$TAG"

### RETIRING

#install-bito:
#       curl -sLo /tmp/bito.tar.gz https://github.com/gitbito/CLI/releases/download/v$(shell curl -s $(GH_CURL) https://api.github.com/repos/gitbito/CLI/releases/latest | grep tag_name | cut -d '"' -f 4 | cut -c 2-)/bito-linux-x86.tar.gz
#       tar -xvzf /tmp/bito.tar.gz -C /tmp
#       mv /tmp/bito-linux-x86 ~/dotfiles/bin/bito
#       chmod +x ~/dotfiles/bin/bito
