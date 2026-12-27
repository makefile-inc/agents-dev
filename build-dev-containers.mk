# Copyright 2026
# license that can be found in the LICENSE file.

__BASE_TAG_DEV_CONTAINER = nmit212/dev-container

__BASE_DEV_CONTAINERS_DIR = $(CURDIR)/dev-containers
__BASE_DEV_CONTAINERS_SCRIPTS_DIR = $(__BASE_DEV_CONTAINERS_DIR)/.scripts
__BASE_IMAGES_DIR = $(__BASE_DEV_CONTAINERS_DIR)/base
__BASE_IMAGES_FINAL_DIR = $(__BASE_DEV_CONTAINERS_DIR)/final

__BASE_IMAGES_TAGS_BASENAME = tags.yaml
__BASE_IMAGES_TAGS_FILE = $(__BASE_IMAGES_DIR)/$(__BASE_IMAGES_TAGS_BASENAME)

__BUILD_ARGS_BASENAME = build-args.yaml
__LABELS_BASENAME = labels.yaml
__BASE_IMAGES_BASE_IMAGE_BASENAME = .base_image_name

__BUILD_ARG_LABEL_PREFIX = github.com/makefile-inc/agents-dev/build-arg/

# INCLUDE_BUILD_BASE - add next sh functions:
#   get_dir_path_from_dockerfile - resolve real directory path containing Dockerfile
#     Prints resolved directory path to stdout.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to Dockerfile
#            Required.
#   get_dir_name_from_dockerfile - extract directory name containing Dockerfile
#     Prints base directory name to stdout.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to Dockerfile
#            Required.
#   get_tag_for_dockerfile - compute slugified Docker image tag from directory structure and VERSION file
#     Reads VERSION file from Dockerfile directory and prints full image tag to stdout.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to Dockerfile
#            Required.
#   get_version_for_dockerfile - read and trim version from VERSION file next to Dockerfile
#     Prints trimmed version string to stdout.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to Dockerfile
#            Required.
#   get_build_args_for_dockerfile - load Docker build arguments from build-args.yaml into associative array
#     WARNING! Second argument must be the name of an associative Bash array (passed by nameref); 
#     do not call inside a subshell if expecting parent scope side effects.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to Dockerfile
#            Required.
#       $2 - name of destination associative array (declare -A) variable
#            Required.
#   build_dev_image - build and optionally push a dev-container image
#     Loads optional build-args.yaml and labels.yaml, attaches base and extra OCI labels,
#     runs docker_build, and updates tags.yaml and settings/description.yam
#     Copies helper scripts into build context, resolves build args and optional BASE_IMAGE tag, 
#     populates OCI/custom labels, builds image via docker_build, and writes tag to tags.yaml 
#     and metadata to settings/description.yaml when WRITE_TAGS is set.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 254 if directory does not exist, 1 on error.
#     Arguments:
#       $1 - path to image directory
#            Required.
#       $2 - image type label (e.g. "base" or "final")
#            Required.
#       $3 - base image key name from base tags.yaml
#            Optional.
#   get_base_image_for_final_image - read base image name from .base_image_name file
#     Prints trimmed base image name to stdout (empty string if file is missing or empty).
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to final image directory
#            Required.
define INCLUDE_BUILD_BASE
${INCLUDE_ECHO} \
${INCLUDE_FS_CONSUME} \
${INCLUDE_STRINGS} \
${INCLUDE_DOCKER_UTILS} \
${INCLUDE_YAML_UTILS} \
function __get_base_labels() { \
	local dest_dict_name="$$1"; \
	local extra_dict_name="$$2"; \
	local full_dir="$$3"; \
	local name="$$4"; \
	local version="$$5"; \
	local tag="$$6"; \
	local base_image_tag="$${7:-}"; \
	local build_args_dict_name="$${8:-}"; \
	local -n __dest_labels="$$dest_dict_name"; \
	local -n __extra_labels="$$extra_dict_name"; \
	local author="Nikolay Mitrofanov <n.mitrofanow@gmail.com>"; \
	local vendor="https://github.com/makefile-inc"; \
	local desc="Dev container $$name for use AI-agents"; \
	__dest_labels["org.opencontainers.image.authors"]="$$author"; \
	__dest_labels["org.opencontainers.image.description"]="$$desc"; \
	__dest_labels["org.opencontainers.image.documentation"]="https://github.com/makefile-inc/agents-dev/blob/main/README.md#dev-container-images"; \
	__dest_labels["org.opencontainers.image.licenses"]="MIT"; \
	__dest_labels["org.opencontainers.image.source"]="https://github.com/makefile-inc/agents-dev/tree/main/dev-containers"; \
	__dest_labels["org.opencontainers.image.title"]="Dev container $$name"; \
	__dest_labels["org.opencontainers.image.vendor"]="$$vendor"; \
	__dest_labels["org.opencontainers.image.version"]="$$version"; \
	__dest_labels["author"]="$$author"; \
	__dest_labels["description"]="$$desc"; \
	__dest_labels["vendor"]="$$vendor"; \
	__dest_labels["version"]="$$version"; \
	__dest_labels["tag"]="$$tag"; \
	if [ -n "$$base_image_tag" ]; then \
		__dest_labels["base_image_tag"]="$$base_image_tag"; \
	fi; \
	if [ -n "$$build_args_dict_name" ]; then \
		local -n __src_build_args="$$build_args_dict_name"; \
		local arg_k=""; \
		for arg_k in "$${!__src_build_args[@]}"; do \
			__dest_labels["$(__BUILD_ARG_LABEL_PREFIX)$${arg_k}"]="$${__src_build_args[$$arg_k]}"; \
			__extra_labels["$${arg_k}"]="$${__src_build_args[$$arg_k]}"; \
		done; \
	fi; \
	local labels_file="$${full_dir}/$(__LABELS_BASENAME)"; \
	if [ -s "$$labels_file" ]; then \
		if ! yaml_extract_key_val_from_file "$$labels_file" "$$extra_dict_name"; then \
			echo_error "cannot extract extra labels from '$$labels_file'"; \
			return 1; \
		fi; \
		for lbl_k in "$${!__extra_labels[@]}"; do \
			__dest_labels["$$lbl_k"]="$${__extra_labels[$$lbl_k]}"; \
		done; \
	fi; \
	return 0; \
}; \
function get_dir_path_from_dockerfile() { \
	local docker_file="$$1"; \
	local real=""; \
	if ! real="$$(realpath "$$docker_file")"; then \
		echo_error "cannot extract realpath from docker file '$$docker_file'"; \
		return 1; \
	fi; \
	local dir=""; \
	if ! dir="$$(dirname "$$real")"; then \
		echo_error "cannot extract dirname for docker file '$$real'"; \
		return 1; \
	fi; \
	echo -n "$$dir"; \
	return 0; \
}; \
function get_dir_name_from_dockerfile() { \
	local docker_file="$$1"; \
	local dir=""; \
	if ! dir="$$(get_dir_path_from_dockerfile "$$docker_file")"; then \
		echo_error "cannot extract dirpath for docker file '$$docker_file'"; \
		return 1; \
	fi; \
	local name=""; \
	if ! name="$$(basename "$$dir")"; then \
		echo_error "cannot extract base name from dir '$$dir'"; \
		return 1; \
	fi; \
	echo -n "$$name"; \
	return 0; \
}; \
function get_version_for_dockerfile() { \
	local docker_file="$$1"; \
	local dir=""; \
	if ! dir="$$(get_dir_path_from_dockerfile "$$docker_file")"; then \
		echo_error "cannot extract dirpath for docker file '$$docker_file'"; \
		return 1; \
	fi; \
	local version=""; \
	local version_path="$${dir}/VERSION"; \
	if ! version="$$(cat "$$version_path")"; then \
		echo_error "cannot extract version for docker file path '$$docker_file' from file '$$version_path'"; \
		return 1; \
	fi; \
	echo -n "$$(trim_spaces "$$version")"; \
	return 0; \
}; \
function get_tag_for_dockerfile() { \
	local docker_file="$$1"; \
	local dir=""; \
	if ! dir="$$(get_dir_path_from_dockerfile "$$docker_file")"; then \
		echo_error "cannot extract dirpath for docker file '$$docker_file'"; \
		return 1; \
	fi; \
	local prefix=""; \
	if ! prefix="$$(get_dir_name_from_dockerfile "$$dir")"; then \
		echo_error "cannot extract prefix for docker file '$$docker_file' by dir '$$dir'"; \
		return 1; \
	fi; \
	local version=""; \
	if ! version="$$(get_version_for_dockerfile "$$docker_file")"; then \
		return 1; \
	fi; \
	local name=""; \
	if ! name="$$(get_dir_name_from_dockerfile "$$docker_file")"; then \
		echo_error "cannot extract name from docker file '$$docker_file'"; \
		return 1; \
	fi; \
	local tag="$${prefix}-$${name}-v$${version}"; \
	tag="$$(docker_slugify_tag "$$tag")"; \
	echo -n "$(__BASE_TAG_DEV_CONTAINER):$${tag}"; \
}; \
function get_build_args_for_dockerfile() { \
	local docker_file="$$1"; \
	local dest_dict_name="$$2"; \
	local dir=""; \
	if ! dir="$$(get_dir_path_from_dockerfile "$$docker_file")"; then \
		echo_error "cannot extract path from docker file '$$docker_file' for fill build args"; \
		return 1; \
	fi; \
	local build_args_file="$${dir}/$(__BUILD_ARGS_BASENAME)"; \
	if [ ! -f "$$build_args_file" ]; then \
		return 0; \
	fi; \
	yaml_extract_key_val_from_file "$$build_args_file" "$$dest_dict_name"; \
	return $$?; \
}; \
function build_dev_image() { \
	local name="$$1"; \
	local tp="$$2"; \
	local base_image_name="$${3:-}"; \
	if [ ! -d "$$name" ]; then \
		return 254; \
	fi; \
	echo_info "Start build dev-container $$tp image '$$name'"; \
	local full_dir=""; \
	if ! full_dir="$$(realpath "$$name")"; then \
		echo_error "cannot extract realpath from $$tp image dir '$$name'"; \
		return 1; \
	fi; \
	local -a pre_init_copy_dirs=( \
		"$(__BASE_DEV_CONTAINERS_SCRIPTS_DIR)" \
	); \
	for cp_dir in "$${pre_init_copy_dirs[@]}"; do \
		if ! cp -R "$$cp_dir" "$$full_dir"; then \
			echo_error "Cannot copy pre-init dir '$$cp_dir' to context dir '$$full_dir'"; \
			return 1; \
		fi; \
	done; \
	local tp_dir=""; \
	if ! tp_dir="$$(dirname "$$full_dir")"; then \
		echo_error "cannot extract $$tp dir from '$$full_dir'"; \
		return 1; \
	fi; \
	local docker_file="$${full_dir}/Dockerfile"; \
	local -A __base_image_args=(); \
	if ! get_build_args_for_dockerfile "$$docker_file" "__base_image_args"; then \
		echo_error "cannot extract build args for $$tp image '$$name'"; \
		return 1; \
	fi; \
	local base_image_not_hashed=""; \
	if [ -n "$$base_image_name" ]; then \
		local base_image_tag=""; \
		local base_tags_file="$(__BASE_IMAGES_TAGS_FILE)"; \
		if ! base_image_tag="$$(yaml_extract_val_from_file "$$base_tags_file" "$$base_image_name" )"; then \
			echo_error "cannot extract base image '$$base_image_name' for $$tp image '$$name' from '$$base_tags_file'"; \
			return 1; \
		fi; \
		if [ -z "$$base_image_tag" ]; then \
			echo_error "base image '$$base_image_name' for $$tp image '$$name' tag is empty"; \
			return 1; \
		fi; \
		local -A base_image_labels=(); \
		if ! get_image_labels "$$base_image_tag" "base_image_labels"; then \
			echo_error "Cannot extract labels for base image '$$base_image_tag'"; \
			return 1; \
		fi; \
		if [[ -v base_image_labels["tag"] ]]; then \
			base_image_not_hashed="$${base_image_labels["tag"]}"; \
		else \
			base_image_not_hashed="unknown"; \
		fi; \
		__base_image_args["BASE_IMAGE"]="$$base_image_tag"; \
	else \
		local base_for_base=""; \
		if ! base_for_base="$$(get_base_image_for_final_image "$$name")"; then \
			echo_error "Cannot get base image for base image '$$name'"; \
			return 1; \
		fi; \
		if [ -n "$$base_for_base" ]; then \
			__base_image_args["BASE_IMAGE"]="$$base_for_base"; \
			base_image_not_hashed="$$base_for_base"; \
		fi; \
	fi; \
	local tag=""; \
	if ! tag="$$(get_tag_for_dockerfile "$$docker_file")"; then \
		echo_error "cannot tag for $$tp image '$$name'"; \
		return 1; \
	fi; \
	local version=""; \
	if ! version="$$(get_version_for_dockerfile "$$docker_file")"; then \
		return 1; \
	fi; \
	local -A dest_labels=(); \
	local -A extra_labels=(); \
	if ! __get_base_labels "dest_labels" "extra_labels" "$$full_dir" "$$name" "$$version" "$$tag" "$$base_image_not_hashed" "__base_image_args"; then \
		return 1; \
	fi; \
	local result_tag=""; \
	if ! RES_TAG_DEST_VAR="result_tag" docker_build "$$tag" "__base_image_args" "dest_labels" "$$docker_file" "$$full_dir"; then \
		echo_error "cannot build $$tp image '$$name'"; \
		return 1; \
	fi; \
	if [ -n "$${WRITE_TAGS:-}" ]; then \
		if [ -z "$$result_tag" ]; then \
			echo_error "result tag after build is empty for $$tp image '$$name'"; \
			return 1; \
		fi; \
		local tags_file="$${tp_dir}/$(__BASE_IMAGES_TAGS_BASENAME)"; \
		if ! touch "$$tags_file"; then \
			echo_error "cannot touch $$tp tags file '$$tags_file'"; \
			return 1; \
		fi; \
		if ! yaml_set_key_in_file "$$tags_file" "$$name" "$$result_tag"; then \
			echo_error "cannot set tag '$$tag' for $$tp image '$$name' in tags file '$$tags_file'"; \
			return 1; \
		fi; \
		if [ -d "$${full_dir}/settings" ]; then \
			local desc_file="$${full_dir}/settings/$(__FINAL_IMAGES_DESCRIPTION_BASENAME)"; \
			if [ ! -f "$$desc_file" ]; then \
				echo '{}' > "$$desc_file"; \
			fi; \
			local -A desc_dict=(); \
			for lbl_k in "$${!extra_labels[@]}"; do \
				desc_dict["$$lbl_k"]="$${extra_labels[$$lbl_k]}"; \
			done; \
			desc_dict["base_image"]="$$base_image_not_hashed"; \
			desc_dict["tag"]="$$tag"; \
			desc_dict["hashed_tag"]="$$result_tag"; \
			desc_dict["version"]="$$version"; \
			desc_dict["name"]="$$name"; \
			for kk in "$${!desc_dict[@]}"; do \
				local vv="$${desc_dict[$$kk]}"; \
				if ! yaml_set_key_in_file "$$desc_file" "$$kk" "$$vv"; then \
					echo_error "cannot set '$$kk' '$$vv' for $$name image in description file '$$desc_file'"; \
					return 1; \
				fi; \
			done; \
		fi; \
	fi; \
	return 0; \
}; \
function get_base_image_for_final_image() { \
	local name="$$1"; \
	local full_dir=""; \
	if ! full_dir="$$(realpath "$$name")"; then \
		echo_error "cannot extract realpath from image dir '$$name'"; \
		return 1; \
	fi; \
	local base_image_file="$${full_dir}/$(__BASE_IMAGES_BASE_IMAGE_BASENAME)"; \
	if [ ! -f "$$base_image_file" ]; then \
		echo_warn "file with base image name '$$base_image_file' not found. Skip"; \
		echo -n ""; \
		return 0; \
	fi; \
	local base_name=""; \
	if ! base_name="$$(cat "$$base_image_file")"; then \
		echo_error "cannot read file with base image name '$$base_image_file'"; \
		return 1; \
	fi; \
	base_name="$$(trim_spaces "$$base_name")"; \
	if [ -z "$$base_name" ]; then \
		echo_warn "file with base image name '$$base_image_file' is empty. Skip"; \
	fi; \
	echo -n "$$base_name"; \
	return 0; \
};
endef

##@ Dev containers. Build & Deploy

agent-dev/dev-containers/base/build: install/yq ## Build base images for final dev container images
	@${INCLUDE_BUILD_BASE} \
	function __build_bases() { \
		build_dev_image "$$1" "base"; \
		return $$?; \
	}; \
	if ! NO_WARN=true foreach_dir_by_glob "$(__BASE_IMAGES_DIR)" "*" "__build_bases"; then \
		exit_with_err "Build base images failed"; \
	fi

agent-dev/dev-containers/final/build: install/yq ## Build final dev container images
	@##~ BUILD_ONLY=IMAGES_LIST - comma separated names of final images for deploy. Optional
	@${INCLUDE_BUILD_BASE} \
	declare -A for_build=(); \
	if [ -n "$${BUILD_ONLY:-}" ]; then \
		declare -a list_for_build=(); \
		if ! split_by_comma "list_for_build" "$${BUILD_ONLY}" "trim_spaces"; then \
			exit_with_err "Cannot split BUILD_ONLY '$$BUILD_ONLY' by comma"; \
		fi; \
		for img in "$${list_for_build[@]}"; do \
			if [ -z "$$img" ]; then \
				continue; \
			fi; \
			for_build["$$img"]="true"; \
		done; \
	fi; \
	function __build_finals() { \
		local name="$$1"; \
		if [ ! -d "$$name" ]; then \
			return 254; \
		fi; \
		if [[ "$${#for_build[@]}" != "0" ]]; then \
			if [[ ! -v for_build["$$name"] ]]; then \
				echo_warn "Image build '$$name' skipped by BUILD_ONLY"; \
				return 254; \
			fi; \
		fi; \
		local base_image_name=""; \
		if ! base_image_name="$$(get_base_image_for_final_image "$$name")"; then \
			return 1; \
		fi; \
		build_dev_image "$$1" "final" "$$base_image_name"; \
		return $$?; \
	}; \
	if ! NO_WARN=true foreach_dir_by_glob "$(__BASE_IMAGES_FINAL_DIR)" "*" "__build_finals"; then \
		exit_with_err "Build final images failed"; \
	fi

agent-dev/dev-containers/deploy: export DOCKER_IMAGE_BUILD_AND_PUSH = true
agent-dev/dev-containers/deploy: export WRITE_TAGS = true
agent-dev/dev-containers/deploy: ## Build base and final images dev container and push
	@##~ BUILD_ONLY=IMAGES_LIST - comma separated names of final images for deploy. Optional
	@##~                        - if passed base images will not rebuild
	@${INCLUDE_ECHO} \
	if [ -z "$${BUILD_ONLY:-}" ]; then \
		if ! $(MAKE) agent-dev/dev-containers/base/build; then \
			exit_with_err "Base images cannot build"; \
		fi; \
	else \
		echo_warn "Base images build skipped because BUILD_ONLY passed"; \
	fi; \
	if ! $(MAKE) agent-dev/dev-containers/final/build; then \
		exit_with_err "Final images cannot build"; \
	fi


.PHONY: agent-dev/dev-containers/base/build agent-dev/dev-containers/final/build agent-dev/dev-containers/deploy
