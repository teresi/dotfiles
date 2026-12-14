#!/usr/bin/make -f

# sundry functions


ROOT_DIR := $(shell dirname $(realpath $(lastword $(MAKEFILE_LIST))))

# NB use bash (not sh) for the if/echo statements
SHELL := /bin/bash


# print in green w/ INFO\t prefix
define log_info
	@echo -e "\e[32mINFO\t$1\e[39m"
endef


# print in yellow w/ WARN\t prefix
define log_warn
	@echo -e "\e[33mWARN\t$1\e[39m"
endef


# print in red w/ ERROR\t prefix
define log_error
	@echo -e "\e[91mERROR\t$1\e[39m"
endef


# download a tarball given it's url
#
# %.tar.gz.url is file (by our convention) with the url stored in it
%.tar.gz: %.tar.gz.url
	curl -fL -C - -o $@ $(shell cat $<)


# download a signature file given it's url
#
# %.tar.gz.sig.url is file (by our convention) with the url stored in it
%.tar.gz.sig: %.tar.gz.sig.url
	curl -fL -C - -o $@ $(shell cat $<)


# download a signature file given it's url
#
# %.tar.gz.sig.url is file (by our convention) with the url stored in it
%.tar.gz.asc: %.tar.gz.asc.url
	curl -fL -C - -o $@ $(shell cat $<)


# verify and unpack a tarball, exit if unsuccessful
#
# %            is the destination directory
# %.tar.gz     is the tarball
# %.tar.gz.sig is the signature
# %.tar.gz.id  is an empty target for whether the key has been downloaded
#
# see `gpg --recv-keys <ID>` to download the key given the ID
# see also `gpg -d <SIG>` to find the key ID from the signature file
#
%: %.tar.gz %.tar.gz.sig %.tar.gz.id
	$(call log_info,verify $< using signature $(word 2, $^)...)
	gpg --verify $(word 2, $^) $< || (echo -e "\e[91mERROR\tcouldn't verify tarball $< using $(word 2, $^), check the key ID stored here: $(word 3, $^)\e[39m"; exit 1)
	$(call log_info,verify $< using signature $(word 2, $^)... successful)
	$(call log_info,unpacking contents of $< to $@/...)
	mkdir -p $@ && tar -xzvf $< -C $@/ --strip-components=1
	@# update timestamp b/c it's originally based on the packed time
	touch $@


# verify and unpack a tarball, exit if unsuccessful
#
# %            is the destination directory
# %.tar.gz     is the tarball
# %.tar.gz.asc is the signature
# %.tar.gz.id  is an empty target for whether the key has been downloaded
#
# see `gpg --recv-keys <ID>` to download the key given the ID
# see also `gpg -d <SIG>` to find the key ID from the signature file
#
%: %.tar.gz %.tar.gz.asc %.tar.gz.id
	$(call log_info,verify $< using signature $(word 2, $^)...)
	gpg --verify $(word 2, $^) $< || (echo -e "\e[91mERROR\tcouldn't verify tarball $< using $(word 2, $^), check the key ID stored here: $(word 3, $^)\e[39m"; exit 1)
	$(call log_info,verify $< using signature $(word 2, $^)... successful)
	$(call log_info,unpacking contents of $< to $@/...)
	mkdir -p $@ && tar -xzvf $< -C $@/ --strip-components=1
	@# update timestamp b/c it's originally based on the packed time
	touch $@


# update the git-hash file to the current commit hash
#
#	1 is the git repository directory
#
# git-hash is an empty target containing the last hash of the repo
# used to determine whether the commit of a repo has changed
#
define check_commit
	@if [ "$(shell git -C $(1) rev-parse HEAD)" != "$(shell cat git-hash 2>/dev/null)" ]; then \
		git -C $(1) rev-parse HEAD > git-hash; \
	fi
endef


# safe git clone, clone repo 1 to dir 2
#	clone if dir DNE
#	clone if dir exists and is not a repo
#	1    git url
#	2    directory
define git_clone
	@echo "\e[32mINFO\tupdating $(1) -> $(2)\e[39m"
	if [ ! -d $(2) ]; then git clone $(1) $(2); fi;
	(git -C $(2) status 2>/dev/null) || git clone $(1) $(2) || true
endef


# safe git fetch/merge
#	fetch repo and reset to the target branch, discarding changes
#	1    directory
#	2    branch (master)
define git_reset
	@echo "\e[32mINFO\tupdating $(1) to $(if $(2),$(2),master)\e[39m"
	git -C $(1) fetch \
		&& git -C $(1) checkout $(if $(2),$(2),master) \
		&& git -C $(1) reset --hard origin/$(if $(2),$(2),master)
endef


# safe git fetch/reset, no changes if up to date
#	1	repo url
#	2	target directory
#	3	branch or tag (master)
define git_clone_fetch_reset
	@$(ROOT_DIR)/git_clone_fetch_reset.bash $(1) $(2) $(3)
endef


# safe git fetch/reset, no changes if up to date
#	1	repo url
#	2	target directory
#	3	branch or tag (master)
define update_repo_to_master
	@$(ROOT_DIR)/git_clone_fetch_reset.bash $(1) $(2) $(3)
endef


#	Fetch and reset to origin/master
#	1    directory
define git_master
	@git -C $(1) fetch && git -C $(1) checkout master && git -C $(1) reset --hard origin/master
endef


# update a file at $2 with contents of $1
#	Copy if source is newer or the files differ, so repeated backup calls don't create duplicates
#	1    source
#	2    destination
define update_file
	@if [ $(1) -nt $(2) ]; then cp $(1) $(2); else cmp --silent $(1) $(2) || cp $(1) $(2); fi
endef


# uncomment a line in a file given a pattern if flag is ON, comment out else
#	1   filepath
#	2   pattern
#	3   flag (ON|OFF)
define comment_line
	@if [ "$3" == "ON" ]; then sed -i '/$(2)/s/^#*\s*//g' $(1); else sed -i '/$(2)/s/^#*/#/g' $(1); fi
endef

# append a 'source $3' call to a file $1
#      Appends the line if it does *not* exist
#      Uses the magic keyword as a comment (# delimited) to test if the call exists
#      1    filepath to append to
#      2    magic keyword
#      3    filepath to source
define source_file
	grep -q $(2) $(1) || echo "[ -r $(3) ] && source $(3)  # $(2)" >> $(1)
endef

# append a git config include to a file $1
#      Appends the section if it does *not* exist
#      1    filepath to append to
#      2    filepath to include
define git_include
	grep -Fq '$(2)' $(1) || printf '\n[include]\n\tpath = $(2)\n' >> $(1)
endef

# check if any deb packages are not installed using dpkg
#	print error if any aren't installed, wait 4 sec
#	1	list of deb packages
define check_pkgs
	@for pkg in $(1); do \
		dpkg -s $$pkg 2>/dev/null | grep -q "install ok installed" || (echo -e "\033[;91mERROR  missing package! please install:  $$pkg\033[0m"; sleep 4;) \
	done
endef

# check if the program exists in the PATH
#	print error if it's not installed, wait 4 sec
#	1	program name
define check_binary
	@if [[ "" != "$(shell which $(1))" ]]; then\
		echo -e "\e[32mINFO    checking binary $(1)... FOUND\e[39m";\
	else \
		echo -e "\033[;91mERROR  could NOT find binary! please add to your path:  $(1)\033[0m"; sleep 4; \
	fi
endef


# FUTURE add version of this that allows for different names between directory / binary
# call `make all install` on $1 for a specific executable
#	if the host system doesn't have a program named $1, compile
#	if the program exists, but it's at PREFIX/.local, compile
#	else, don't compile
#
#	1 the program name / makefile directory
define make_all_install_if_not_on_host
	@if [[ "" == "$(shell which $(1))" || "$(PREFIX)/bin/$(1)" == "$(shell which $(1))" ]]; then\
		echo -e "\e[32m"\
				"\t$(1) not found in your PATH or $(PREFIX),\n"\
				"\tcompiling $(1) locally..."\
				"\e[39m";\
		$(MAKE) -C $(1) all install;\
	else \
		echo -e "\e[32m"\
				"\t$(1) is already installed to $(shell which $(1))\n"\
				"\tto compile locally anyways:  cd $(1) && make all install"\
				"\e[39m";\
	fi
endef

#@ FUTURE add make_all_install_lib_if_not_on_host
