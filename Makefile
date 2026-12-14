#!/usr/bin/env make -S -f

# helper scripts to install dotfiles
# __file__ Makefile
#
# NB using phony recipes (not creating files) is an anti-pattern for Make
# but is used b/c it's cleaner than adding switches to a bash script


# FUTURE add dependency checker:  golang-go xsel git make cargo node

# TODO: move from using `which <program>` to using `command -v <program>` to test
#      if a binary exists


SHELL := /bin/bash
ROOT_DIR := $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))
#MAKEFLAGS += --no-print-directory
PREFIX ?= $(HOME)/.local
# include call changes MAKEFILE_LIST, so capture this before include
MY_TARGETS := $(MAKEFILE_LIST)
SUB_PROJECTS := $(dir $(wildcard */Makefile))
# FUTURE gradually reducing required dependencies
# gcc: for compiling
# perl: for compiling
# curl: for downloading releases
# gpg: for verifying releases
# make: invoking the rules
DEPENDENCIES := ca-certificates gcc g++ gpg curl wget perl make git git-lfs screen lm-sensors dconf-editor dconf-cli gir1.2-gtop-2.0 libx11-dev libxmu-dev python3 mold libedit-dev
DEPENDENCIES_ZEPHYR := git ninja-build gperf ccache dfu-util device-tree-compiler wget python3-dev python3-pip python3-setuptools python3-tk python3-wheel xz-utils file make gcc gcc-multilib g++-multilib libsdl2-dev libmagic1
# these packages will build but take a while
DEPENDENCIES_LONGRUN := clang cmake clangd clang-format clang-tidy

# NG this 'imports' many of the Make functions used below
include ./helpers.mk

# OPTIONS \\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\

# install configuration files for a target (e.g. bashrc, etc) if ON, else uninstall target
INSTALL_RC ?= ON
# set the host's nickname for bash prompt and tmux
HOST_ALIAS ?= $(HOSTNAME)
# if defined, copy configuration files to destination instead of linking to this repo's copies
NO_SYMLINKS ?=
export NO_SYMLINKS
# use this branch when compiling cpython
CPYTHON ?= 3.14


# FILEPATHS \\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\

# TODO take user input for install dir, e.g. install to /data/.local/bin
# TODO add recipe to make install dir
# TODO use PREFIX instead of BIN_DIR and pass PREFIX to subsequent installers

BIN_DIR := $(PREFIX)/bin
BASHRC := $(HOME)/.bashrc
BASHPROFILE := $(HOME)/.bash_profile
GIT_CFG := $(HOME)/.gitconfig
HOST_ALIAS_NAME := $(HOME)/.config/host_alias
PS1_RC := $(HOME)/.config/ps1.bash
INPUTRC := $(HOME)/.inputrc
TMUX_CONF := $(HOME)/.tmux.conf
VIMRC := $(HOME)/.vimrc
VUNDLE := $(HOME)/.vim/bundle/Vundle.vim
VUNDLE_URL=https://github.com/VundleVim/Vundle.vim.git
TPM := $(HOME)/.tmux/plugins/tpm
TPM_URL=https://github.com/tmux-plugins/tpm
ALACRITTY_CFG_DIR := $(HOME)/.config/alacritty
ALACRITTY_YML := $(ALACRITTY_CFG_DIR)/alacritty.yml
RXVT_CONF := $(HOME)/.Xresources
RXVT_CONF_D := $(HOME)/.Xresources.d
GOGH_THEMES_URL := https://github.com/Gogh-Co/Gogh.git
GOGH_THEMES := $(HOME)/Gogh
NVM := $(shell test -f "$(HOME)/.nvm/nvm.sh"; echo $$?)

CARGO_HOME := $(HOME)/.cargo
CARGO := $(CARGO_HOME)/bin/cargo
CARGO_CFG := $(HOME)/.cargo/config.toml

# export our bin dir so rules that require a target from a predecessor can execute it
export PATH := $(BIN_DIR):$(PATH)
export PREFIX := $(PREFIX)

# FUNCTONS \\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\


# RECIPES \\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\

.PHONY: help
help:                 ## usage
	@echo Usage:  make [RECIPE] [OPTIONS]
	@echo ""
	@echo "    recipes to configure dotfiles, tools, etc."
	@echo ""
	@echo "    OPTIONS:"
	@echo "        INSTALL_RC  (ON|OFF): un/install configuration/rc file (ON)"
	@echo "        NO_SYMLINKS     (ON): copy configuration files instead of linking to this project"
	@echo "        CPYTHON       ($(CPYTHON)): version of cpython to use"
	@echo ""
	@echo "    NOTE:"
	@echo "        configurations are installed using symlinks"
	@echo "        so the configurations will be removed if this repo is deleted;"
	@echo "        to opt out of this use NO_SYMLINMKS:=ON flag"
	@echo ""
	@grep -E '^[a-z_A-Z0-9^.(]+:.*?## .*$$' $(MY_TARGETS) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'


.PHONY: all
all:                  ## install programs and configs
	$(MAKE) -ik check_packages
	$(MAKE) m4
	$(MAKE) autoconf
	$(MAKE) automake
	$(MAKE) libtool
	$(MAKE) gettext
	$(MAKE) make
	$(MAKE) ctags
	$(MAKE) cmatrix
	$(MAKE) tree
	$(MAKE) vim
	$(MAKE) neovim
	$(MAKE) tmux
	$(MAKE) bash
	$(MAKE) pv
	$(MAKE) fio
	$(MAKE) git_config
	$(MAKE) tig
	$(MAKE) fzf
	$(MAKE) lf
	$(MAKE) rust-analyzer
	$(MAKE) rust-tools
	$(MAKE) alacritty
	$(MAKE) docker  # checks group membership, needs sudo
	$(MAKE) pbzip2
	$(MAKE) gnome
	$(MAKE) cinnamon
	$(MAKE) check_packages


.PHONY: clean
clean:                ## clean all sub-projects
	$(call log_info,cleaning all sub projects...)
	@$(foreach sub,$(SUB_PROJECTS),echo -e "\e[32mINFO\tcleaning all sub projects... $(sub)\e[39m"; $(MAKE) -C $(sub) clean;)


.PHONY: download
download:             ## fetch | download all sub-project sources
	$(call log_info,downloading all sub projects...)
	@$(foreach sub,$(SUB_PROJECTS),echo -e "\e[32mINFO\tfetching all sub projects... $(sub)\e[39m"; $(MAKE) -C $(sub) download;)


.PHONY: gawk
gawk:                 ## GNU awk
	$(call log_info,updating $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: m4
m4: gawk              ## GNU M4 macro processor
	$(call log_info,updating $@...)
	$(MAKE) -C $@ all install


.PHONY: autoconf
autoconf: m4          ## M4 macros to configure sources (part of autotools-dev)
	$(call log_info,updating $@...)
	$(MAKE) -C $@ all install


.PHONY: automake
automake: gawk autoconf  ## generates Makefiles for use with autoconf (aclocal, automake) (part of autotools-dev)
	$(call log_info,updating $@...)
	$(MAKE) -C $@ all install


.PHONY: gettext
gettext:              ## tools to translate human languages (part of autotools-dev)
	$(call log_info,updating $@...)
	@# NB installing even if installed to /usr/bin b/c we need it for libpsl
	@# and `autopoint` is not installed w/ gettext
	$(MAKE) -C $@ all install


.PHONY: libtool
libtool: gawk m4      ## makefile commands for handling shared libraries (part of autotools-dev)
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: pkgconf
pkgconf: automake autoconf libtool  ## handle include/lib paths for configure (replaces pgkf-config)
	$(call log_info,updating $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: pkg-config
pkg-config: libtool autoconf automake  ## handle include/lib paths for configure
	$(call log_info,updating $@...)
	@# NB installing even if installed to /usr/bin b/c we need it for libpsl
	$(MAKE) -k -C $@ all install


.PHONY: libevent
libevent: cmake       ## callback library
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: libncursesw
libncursesw: pkgconf   ## ncurses6 with wide character support
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: libncurses
libncurses: pkgconf   ## ncurses5 *without* wide character support
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: libunistring
libunistring:         ##  unicode strings in C (for psl)
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: libidn2
libidn2: makeinfo      ##  internationalized strings in C (for psl)
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: libpsl
libpsl: gettext autoconf automake libtool pkg-config libunistring libidn2 python3 ## libpsl, handling Public Suffix List (for curl)
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: xz
xz:                   ## xz utils, e.g. xz and liblzma
	$(call make_all_install_if_not_on_host,$@)


.PHONY: curl
curl: autoconf automake libtool libpsl zstd  ## install curl
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: ctags
ctags: pkg-config     ## indexes source files
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: fio
fio: libaio           ## flexible I/O benchmark utility
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: libaio
libaio:               ## linux async I/O library
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: sysbench
sysbench: make automake pkg-config libaio ## benchmarking utility
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: vim
vim:                  ## vim config and plugins
	$(call check_pkgs,"vim git")
	$(MAKE) -k vimrc
	$(MAKE) -k vim_plugins


.PHONY: vimrc
vimrc:                ## vim config
	$(call log_info,updating $@...)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/vimrc $(VIMRC)


.PHONY: vundle
vundle:               ## vim package manager
	$(call log_info,updating $@...)
	@#cloning vundle requires ca-certificates (apt) or manually adding the cert
	@#adding GIT_SSL_NO_VERIFY=1 doesn't seem to be a workaround
	$(call check_pkgs,ca-certificates)
	$(call git_clone_fetch_reset,$(VUNDLE_URL),$(VUNDLE))


# FUTURE consider parallel vundle installer?
# https://github.com/jdevera/parallel-vundle-installer
.PHONY: vim_plugins
vim_plugins: | vundle ## download vim plugins
	$(call log_info,updating $@...)
	curl -kfLo $(HOME)/.vim/autoload/plug.vim --create-dirs \
		https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
	$(call log_info,updating $@... please wait while plugins are downloaded...)
	vim +'VundleUpdate' +qall +'--sync' &>/dev/null
	vim +'PluginInstall' +qall +'--sync' &>/dev/null


.PHONY: tmux
tmux:  gettext m4 autoconf automake autoconf pkgconf libtool bison cmake libevent xsel xclip  ## add tmux config and plugins
	$(call log_info,updating $@...)
	$(call check_pkgs,screen)
	$(MAKE) -ik -C ./tmux
	$(call log_info,updating tmux plugins...)
	$(MAKE) -ik tpm
	$(MAKE) -ik tmux.conf
	@# TODO you have to have tmux in the path to call tmux plugins
	$(MAKE) -ik tmux_plugins


.PHONY: tmux.conf
tmux.conf:            ## add tmux config file
	$(call log_info,updating $@...)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/tmux.conf $(TMUX_CONF)


.PHONY: tmux_plugins
tmux_plugins:         ## download tmux plugins
	$(call log_info,updating $@...)
	-@LD_LIBRARY_PATH+=:$(PREFIX)/lib $(HOME)/.tmux/plugins/tpm/scripts/install_plugins.sh
	-@LD_LIBRARY_PATH+=:$(PREFIX)/lib $(HOME)/.tmux/plugins/tpm/scripts/update_plugin.sh


.PHONY: tpm
tpm:                  ## tmux plugin manager
	$(call log_info,updating $@...)
	$(call git_clone_fetch_reset,$(TPM_URL),$(TPM))


.PHONY: bash
bash:                 ## bash: bashrc, inputrc, bashrprofile, functions, aliases
	$(MAKE) -ik inputrc
	$(MAKE) -ik bashrc
	$(MAKE) -ik ps1
	$(MAKE) -ik bashprofile
	$(MAKE) -ik functions
	$(MAKE) -ik aliases


.PHONY: inputrc
inputrc:              ## add command line config
	$(call log_info,updating $@...)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/inputrc $(INPUTRC)


$(BASHRC):
	touch $(BASHRC)


.PHONY: bashrc
bashrc: | $(BASHRC)   ## login shell config
	$(call log_info,updating $@...)
	@sed -i 's/#force_color_prompt=yes/force_color_prompt=yes/' $(BASHRC)
	@mkdir -p ~/.config
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/bashrc ~/.config/bashrc
	$(call source_file,$(BASHRC),CUSTOM_BASHRC,~/.config/bashrc)
	$(call comment_line,$(BASHRC),CUSTOM_BASHRC,$(INSTALL_RC))


.PHONY: bashprofile
bashprofile:          ## non-login shell config
	$(call log_info,updating $@...)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/bash_profile ~/.config/bash_profile
	$(call source_file,$(BASHPROFILE),CUSTOM_BASHPROFILE,~/.config/bash_profile)
	$(call comment_line,$(BASHPROFILE),CUSTOM_BASHPROFILE,$(INSTALL_RC))


.PHONY: pv
pv: make
	$(call log_info,updating $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: alacritty.yml
alacritty.yml:        ## configuration for alacritty terminal
	$(call log_info,updating $@...)
	@mkdir -p $(ALACRITTY_CFG_DIR)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/assets/alacritty $(ALACRITTY_CFG_DIR)
	@mkdir -p $(BIN_DIR)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/fullscreen $(BIN_DIR)/fullscreen


.PHONY: alacritty
alacritty: rust fonts      ## compile alacritty terminal
	$(call log_info,updating $@...)
	$(MAKE) -k -C alacritty all install
	$(MAKE) -k alacritty.yml
	$(call check_pkgs,wmctrl xdotool)


.PHONY: conda
conda:                ## miniconda python distribution & package manager
	@$(ROOT_DIR)/install_miniconda.sh


.PHONY: go
go:                   ## go language
	$(MAKE) -k -C $@ all install


.PHONY: lf
lf: go                ## terminal file explorer in go
	@# MAGIC: go is typically installed to ~/.local/go/bin or ~/go/bin
	@# other variables/locations are available
	which go || export PATH+=:$(HOME)/.local/go/bin && \
		env CGO_ENABLED=0 go install -ldflags="-s -w" github.com/gokcehan/lf@latest


.PHONY: rxvt.conf
rxvt.conf: xsel            ## rxvt configuration
	$(call log_info,updating $@...)
	$(call check_pkgs,rxvt-unicode,libxext-dev,xsel,libx11-dev)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/assets/Xresources $(RXVT_CONF)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/assets/Xresources.d $(RXVT_CONF_D)
	xrdb -merge $(RXVT_CONF)


# TODO remove in favor of backing up on a per target basis, and using update_symlink.bash to backup
# NB -u: update if newer, --backup=t: number the backups
.PHONY: backup
backup:               ## backup dotfiles
	-cp -u --backup=t $(VIMRC){,~}
	-cp -u --backup=t $(BASHRC){,~}
	-cp -u --backup=t $(INPUTRC){,~}
	-cp -u --backup=t $(TMUX_CONF){,~}
	-cp -u --backup=t $(ALACRITTY_YML){,~}
	-cp -u --backup=t $(RC_CONF){,~}
	-cp -u --backup=t $(RXVT_CONF){,~}


.PHONY: functions
functions:            ## bash helper functions
	$(call log_info,updating $@...)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/bash-functions ~/.config/functions
	@$(call source_file,$(BASHRC),CUSTOM_FUNCTIONS,~/.config/functions)
	@$(call comment_line,$(BASHRC),CUSTOM_FUNCTIONS,$(INSTALL_RC))


.PHONY: aliases
aliases:              ## bash aliases
	$(call log_info,updating $@...)
	@# Ubuntu sourcs ~/.bash_aliases by default
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/bash_aliases ~/.bash_aliases


.PHONY: fzf
fzf:                  ## command-line fuzzy finder
	$(call log_info,updating $@...)
	$(MAKE) -k -C $@ all install


.PHONY: cinnamon
cinnamon:             ## cinnamon desktop
	$(call log_info,updating $@...)

	@# default file explorer as nautilus, not nemo
	sed -i "s%/inode/directory=.*%/inode/directory=org.gnome.Nautilus.desktop%" ~/.config/mimeapps.list

	@# wallpapers
	gsettings set org.cinnamon.desktop.background.slideshow image-source "directory://$(ROOT_DIR)/assets/wallpapers"
	gsettings set org.cinnamon.desktop.background.slideshow slideshow-enabled true

	@# theme
	gsettings set org.cinnamon.desktop.interface icon-theme "Yaru"
	gsettings set org.cinnamon.desktop.interface gtk-theme "Adwaita-dark"

	@# panel
	gsettings set org.cinnamon enabled-applets "['panel1:left:0:menu@cinnamon.org:0', 'panel1:right:5:systray@cinnamon.org:3', 'panel1:right:6:xapp-status@cinnamon.org:4', 'panel1:right:7:notifications@cinnamon.org:5', 'panel1:right:8:network@cinnamon.org:10', 'panel1:right:9:sound@cinnamon.org:11', 'panel1:right:10:calendar@cinnamon.org:13', 'panel1:left:3:window-list@cinnamon.org:14', 'panel1:right:0:temperature@fevimu:15', 'panel1:right:2:multicore-sys-monitor@ccadeptic23:16', 'panel1:right:3:sysmonitor@orcus:17', 'panel1:right:1:workspace-grid@hernejj:18']"
	gsettings set org.cinnamon panels-height "['1:32']"

	@# improve performance for full screen GUIs
	gsettings set org.cinnamon.muffin unredirect-fullscreen-windows true
	gsettings set org.cinnamon.muffin desktop-effects false

	@# don't create clicks that aren't actually pressed!
	gsettings set org.cinnamon.settings-daemon.peripherals.mouse middle-button-enabled false


.PHONY: gnome
gnome:                ## gnome desktop
	$(call log_info,updating $@...)

	@# gsettings or similar appear to call nvm, so unset prefix
	bash -l -c 'unset PREFIX; ./kb_shortcuts_gnome.bash'

	gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'

	gsettings set org.gnome.gitg.preferences.interface style-scheme 'cobalt'

	# switch windows instead of applications w/ alt-tab
	gsettings set org.gnome.desktop.wm.keybindings switch-applications "[]"
	gsettings set org.gnome.desktop.wm.keybindings switch-applications-backward "[]"
	gsettings set org.gnome.desktop.wm.keybindings switch-windows "['<Alt>Tab', '<Super>Tab']"
	gsettings set org.gnome.desktop.wm.keybindings switch-windows-backward "['<Alt><Shift>Tab', '<Super><Shift>Tab']"
	# change windows aross all workspaces
	#gsettings set org.gnome.shell.window-switcher current-workspace-only true
	gsettings set org.gnome.Terminal.Legacy.Settings theme-variant 'dark'
	gsettings set org.gnome.Terminal.Legacy.Settings default-show-menubar false
	# scrolling direction (false = drag up to view content above)
	gsettings set org.gnome.desktop.peripherals.touchpad natural-scroll false
	# gedit
	# TODO: gedit needs updates for 24.04
	#gsettings set org.gnome.gedit.preferences.editor display-line-numbers true
	#gsettings set org.gnome.gedit.preferences.editor display-right-margin true
	#gsettings set org.gnome.gedit.preferences.editor tabs-size 4
	#gsettings set org.gnome.gedit.preferences.editor scheme 'oblivion'

	# don't create clicks that aren't actually pressed
	gsettings set org.gnome.desktop.peripherals.mouse middle-click-emulation false

	# FUTURE: gogh themes will need a profile for gnome-terminal to function
	#$(call git_clone_fetch_reset,$(GOGH_THEMES_URL),$(GOGH_THEMES))
	#TERMINAL=gnome-terminal $(GOGH_THEMES)/installs/dark-pastel.sh

	# FUTURE: move wintil to it's own folder
	#@$(ROOT_DIR)/install_wintile.bash


.PHONY: git_config
git_config: rust      ## sensible git (install LFS, add credential helper)
	$(call log_info,updating $@...)
	$(call check_pkgs,git)
	@# just need to call once after installing `git-lfs` from apt
	git lfs install || echo -e "\e[91mERROR\t git lfs init failed, git LFS is not installed! \e[39m"
	git config --global credential.helper store  # we use oath tokens, so it needs to persist
	$(call git_include,$(GIT_CFG),$(ROOT_DIR)/gitconfig)
	$(CARGO) install git-delta

.PHONY: host_alias
host_alias:           ## set the nickname for this machine
	$(call log_info,updating $@...)
	@mkdir -p `dirname $(HOST_ALIAS_NAME)`
	@echo $(HOST_ALIAS) > $(HOST_ALIAS_NAME)


:PHONY: ps1
ps1: $(PS1_RC)  # update your PS1
	$(call source_file,$(BASHRC),CUSTOM_PS1,$(PS1_RC))
	$(call comment_line,$(BASHRC),CUSTOM_PS1,$(INSTALL_RC))


$(PS1_RC): ps1.bash
	cp $< $@


.PHONY: zathura
zathura:             ## zathura pdf reader config
	$(call log_info,updating $@...)
	$(call check_pkgs,zathura)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/assets/zathura ~/.config/zathura


.PHONY: luajit
luajit:              ## install LuaJIT
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: luarocks
luarocks: luajit unzip libreadline  ## install luarocks package manager
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: unzip
unzip:                  ## install unzip
	$(call make_all_install_if_not_on_host,$@)


.PHONY: nvim
nvim: luajit luarocks  ## neovim binary
	@# we don't need a specific version of cmake or ninja
	@# so check here instead of pre-req
	$(call log_info,checking for cmake...)
	$(call make_all_install_if_not_on_host,cmake)

	$(call log_info,checking for ninja...)
	$(call make_all_install_if_not_on_host,ninja)

	$(call log_info,compile neovim...)
	$(MAKE) -k -C neovim all install


# TODO: need to add tree-sitter-cli into the neovim compilation,
# need to clean nvim if tree-sitter changes
.PHONY: tree-sitter-cli
tree-sitter-cli: rust ## tree-sitter cli (for code navigation)
	@# check for clang here and not pre-reqs b/c we don't need a custom clang
	@# and all it's dependencies if it's on the host (cmake, libedit, ninja)
	$(call log_info,checking for clang...)
	$(call make_all_install_if_not_on_host,clang)

	$(call log_info,updating $@...)
	@# cargo install tree-sitter-cli, for the lsp's, b/c it's more reliable than npm
	@# TODO: just need libclang, not the whole thing, add a libclang target/option?
	@# needed for nvim-treesitter: `:checkhealth nvim-treesitter`
	$(CARGO) install tree-sitter-cli


.PHONY: basedpyright
basedpyright: uv    ## python LSP
	uv tool install basedpyright


.PHONY: black
black: uv           ## python formatter
	uv tool install black


.PHONY: quickmark
quickmark:          ## markdown LSP
	$(CARGO) install quickmark-server


.PHONY: bashls
bashls:             ## bash LSP
	@# bashls requires shellcheck and shfmt (installed in the lsp-config using mason)
	$(CARGO) install bashls


.PHONY: git-delta
git-delta:          ## syntax highlighting pager for git / diff / grep
	$(CARGO) install git-delta


.PHONY: luacheck
luacheck: luarocks  ## Lua linter
	$(call log_info,installing $@...)
	luarocks install --local luacheck


.PHONY: taplo-cli
taplo-cli: rust  ## toml formatter
	$(CARGO) install taplo-cli


.PHONY: neovim
neovim: nvim tree-sitter-cli   ## neovim binary, config, and plugins
	$(call log_info,updating $@...)
	@# neovim requires lua 5.1 (preferably luajit)
	@# lsp's require node
	@# telescope require ripgrep
	$(call log_info,compiling neovim...)
	$(MAKE) -k -C neovim all install
	$(MAKE) -k nvimrc


.PHONY: nvimrc
nvimrc: rg basedpyright black quickmark bashls luacheck taplo-cli  ## neovim config and plugins
	$(call log_info,updating $@...)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/assets/nvim $(HOME)/.config/nvim

	$(call log_info,updating lazy...)
	nvim --headless "+Lazy! sync" +qa

	$(call log_info,updating mason...)
	nvim --headless -c 'autocmd User MasonUpdateAllComplete quitall' -c 'MasonUpdateAll'

	$(call log_info,updating parsers...)
	nvim --headless +TSUpdate +qa


.PHONY: fonts
fonts:               ## install fonts
	$(MAKE) -k -C $@ all install


.PHONY: check_packages
check_packages:         ## warn if missing packages
	$(call log_info,$@...)
	@bash -l -c 'source $(ROOT_DIR)/helpers.bash && are_packages_missing $(DEPENDENCIES)'
	@bash -l -c 'source $(ROOT_DIR)/helpers.bash && are_packages_missing $(DEPENDENCIES_NVIM)'
	@bash -l -c 'source $(ROOT_DIR)/helpers.bash && are_packages_missing_warn $(DEPENDENCIES_LONGRUN)'


# TODO: change to python3, install if not on host to simplify
.PHONY: cpython
cpython:  pkgconf zstd xz openssl libncursesw      ## compile cpython
	$(call log_info,compiling $@...)
	$(MAKE) _branch=$(CPYTHON) -k -C $@ all install


.PHONY: python3
python3:                     ## python3
	$(call log_info,installing $@...)
	@# systems usually have python3 on the host, compile if not available
	@which python3 || $(MAKE) cpython


.PHONY: rust
rust: $(CARGO_CFG)           ## install rust compiler
	$(call log_info,installing $@...)
	@# we just need the curl binary, so call here instead of a pre-req
	@# to avoid compiling extra stuff like libpsl (which needs python)
	$(call make_all_install_if_not_on_host,curl)
	$(MAKE) -k -C $@ all install
	@# NB: don't install rust-analyzer via Mason or npm as it conflicts w/ rustaceanvim
	@# NB: call :MasonUninstall rust-analyzer if necessary
	@# NB: source rust in case user hasn't done it yet
	which rustc || . $(CARGO_HOME)/env && rustup update
	which rustc || . $(CARGO_HOME)/env && rustup component add rust-src clippy --toolchain stable
	which rustc || . $(CARGO_HOME)/env && rustup component add rust-src clippy --toolchain nightly


.PHONY: rust-tools
rust-tools:  $(CARGO_CFG)  ## cargo config.toml and sundry tools
	@# sccache caches compilation artifacts
	$(CARGO) install sccache
	@# cargo machete detects unused dependencies
	$(CARGO) install cargo-machete
	@# git-delta is a pager for git diff
	$(CARGO) install git-delta


$(CARGO_CFG): ./assets/cargo/config.toml
	mkdir -p $(CARGO_HOME)
	cp $^ $@


.PHONY: rust-analyzer
rust-analyzer: rust
	$(call log_info,installing $@...)
	@# could call with cargo install --git, *but* it always rebuilds each time from scratch
	@# which rustc || . $(CARGO_HOME)/env && cargo install --force --git https://github.com/rust-lang/rust-analyzer.git rust-analyzer
	$(MAKE) -k -C $@ all install


.PHONY: rg
rg: rust                     ## search a directory for a regex
	$(call log_info,installing $@...)
	which rustc || . $(CARGO_HOME)/env && cargo install ripgrep


.PHONY: node_version_manager
node_version_manager:   ## install Node Version Manager
	$(call log_info,installing $@...)
ifneq ($(shell test -f "$(HOME)/.nvm/nvm.sh"; echo $$?),0)
	@# (see https://github.com/nvm-sh/nvm)
	@# uninstall via `rm -rf ~/.nvm`
	@bash -l -c 'source ~/.bashrc && type -t nvm || \
		{ wget -qO- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.4/install.sh | bash; exit 0; }'
else
	@echo "nvm is already installed"
endif


.PHONY: npm
npm: node_version_manager ## install nvm and Node
	$(call log_info,installing $@...)
	@# uninstall via `rm -rf ~/.nvm`
	@# MAGIC 24, specifying `nvm install 24` b/c some treesitter parsers need a recent version of node (e.g. latex)
	@# you may need to uninstall old versions, e.g. `nvm uninstall 20`
	@bash -l -c 'unset PREFIX; source ~/.bashrc && type -t npm 2>&1 >/dev/null && \
		{ echo "node is already installed"; } || \
		{ source ~/.nvm/nvm.sh && nvm install 24; exit 0; }'


# TODO: move mdpdf to markdown2pdf, ironpress, pdfrs, or etc to remove npm dependency
.PHONY: mdpdf
mdpdf: npm               ## install Markdown to PDF converter
	$(call log_info,installing $@...)
	@# see https://github.com/BlueHatbRit/mdpdf
	@bash -l -c 'unset PREFIX; source ~/.bashrc && type -t mdpdf 2>&1 >/dev/null && \
		{ echo "mdpdf is already installed"; } || \
		{ source ~/.nvm/nvm.sh && npm install mdpdf -g; exit 0; }'


.PHONY: make
make:                    ## install make
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: uv
uv:                      ## uv python manager
	$(call log_info,installing $@...)
	@# just need the binary, not the libraries, so prefer the host curl
	$(call make_all_install_if_not_on_host,curl)
	# NOTE: one could compile but it takes 7..10 minutes:  cargo install --git https://github.com/astral-sh/uv uv
	# TODO: move this to it's own folder and check install target (PREFIX/.local/bin/{uv,uvx}
	# TODO: add uninstall rule (just rm -rf the two binaries
	curl -LsSf https://astral.sh/uv/install.sh | sh


.PHONY: meson
meson: uv                ## meson build system
	$(call log_info,updating $@...)
	uv tool install meson


.PHONY: zephyr
zephyr: | ninja          ## zephyr RTOS SDK
	$(call log_info,installing $@...)
	@$(ROOT_DIR)/install_zephyr.bash


.PHONY: docker
docker:                  ## enable docker w/o sudo
	$(call log_info,setup $@...)
	./setup_docker.bash


.PHONY: image
image:                   ## docker image for testing
	$(call log_info,testing dotfiles with docker image...)
	docker build \
		-f Dockerfile \
		--progress=plain \
		--target test \
		--tag dotfiles \
		.


.PHONY: container
container:               ## run docker image for testing interactively
	$(call log_info,building intermediate image w/ apt dependencies...)
	docker build \
		-f Dockerfile \
		--progress=plain \
		--target base \
		--tag dotfiles-test \
		.
	$(call log_info,running container interactively for testing...)
	docker run -it --rm \
		-e TZ=$(cat /etc/timezone) \
		dotfiles-test


# FUTURE: reconsider if we need to compile curl before cmake
# curl needs libpsl, and libpsl needs python, so it can take a while
.PHONY: cmake
cmake: pkg-config openssl libz  ## compile CMake
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: libz
libz:                 ## zlib de/compression
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: ninja
ninja: cmake          ## compile ninja-build
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: bison
bison: gawk gettext   ## compile bison
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: makeinfo
makeinfo: autoconf libtool  ## compile texinfo (texindex, makeinfo, etc.)
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: htop
htop: autoconf automake gettext libtool libncursesw  ## compile htop
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: tig
tig: libreadline git-delta           ## compile tig
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)
	@$(ROOT_DIR)/update_symlink.bash $(ROOT_DIR)/tigrc $(HOME)/.tigrc


.PHONY: xsel
xsel: pkgconf autoconf automake libtool m4  ## compile xsel
	$(call log_info,installing $@...)
	@# TODO xsel requires x11 library
	@# see https://www.linuxfromscratch.org/blfs/view/svn/x/x7lib.html
	$(call make_all_install_if_not_on_host,$@)


.PHONY: xclip
xclip: pkgconf autoconf automake libtool m4  ## compile xclip
	$(call log_info,installing $@...)
	@# TODO xclip requires x11 library
	@# see https://www.linuxfromscratch.org/blfs/view/svn/x/x7lib.html
	$(call make_all_install_if_not_on_host,$@)


.PHONY: tree
tree:                          ## compile tree
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: libedit
libedit: automake libncurses    ## compile libedit
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


# TODO: clang requires python3.6+
# TODO: clang uses ncurses for some functionality, but doesn't require it
.PHONY: clang
clang: libedit cmake ninja  ## compile clang via LLVM
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: odin
odin: cmake ninja    ## compile ODIN lang
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: latex
latex:               ## install LaTeX
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: git
git:                 ## git
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: zig
zig: export _branch=release/19.x
zig: clang           ## zig lang
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: libreadline
libreadline: m4 libncursesw  ## libreadline
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: bzip2
bzip2: cmake pkg-config  ## bzip2, libbz2
	$(call log_info,installing $@...)
	@# install even if bzip2 is on the host b/c we need the library for pbzip2
	@# TODO: needs zlib (zlib1g-dev)
	$(MAKE) -k -C $@ all install


.PHONY: pbzip2
pbzip2: bzip2       ## parallel bzip
	$(call log_info,installing $@...)
	@# requires bzip2 library (libbz2-dev on Ubuntu), installed by bzip2 rule
	$(MAKE) -k -C $@ all install


.PHONY: cmatrix
cmatrix: autoconf libncursesw  ## displays the matrix
	$(call log_info,installing $@...)
	$(MAKE) -k -C $@ all install


.PHONY: diffutils
diffutils: m4       ## diffutils (diff, diff3, sdiff, cmp)
	$(call log_info,installing $@...)
	@if [[ "" == "$(shell which diff)" || "$(PREFIX)/bin/diff" == "$(shell which diff)" ]]; then\
		$(MAKE) -k -C diffutils all install;\
	else \
		echo -e "\e[32m"\
				"\tdiffutils is already installed to $(shell which diff)\n"\
				"\tto compile locally anyways:  cd diffutils && make all install"\
				"\e[39m";\
	fi


.PHONY: zstd
zstd: make libz         ## zstd, libzstd (compression bin/lib)
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)


.PHONY: openssl
openssl: make zstd  ## openssl, libssl
	$(call log_info,installing $@...)
	@# compile even if on host b/c we also need libssl
	$(MAKE) -k -C $@ all install


.PHONY: image_magick
image_magick:
	$(call log_info,installing $@...)
	$(call make_all_install_if_not_on_host,$@)
