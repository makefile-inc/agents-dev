__BASE_TAG_DEV_CONTAINER = nmit212/dev-container

__BASE_IMAGES_DIR = $(CURDIR)/dev-containers/base
__BASE_IMAGES_FINAL_DIR = $(CURDIR)/dev-containers/final

__BASE_IMAGES_TAGS_BASENAME = tags.yaml
__BASE_IMAGES_TAGS_FILE = $(__BASE_IMAGES_DIR)/$(__BASE_IMAGES_TAGS_BASENAME)

__BASE_IMAGES_BASE_IMAGE_BASENAME = .base_image_name

define INCLUDE_BUILD_BASE
${INCLUDE_FS_CONSUME} \
${INCLUDE_SPLIT} \
${INCLUDE_DOCKER_UTILS} \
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
	local version_path="$${dir}/VERSION"; \
	if ! version="$$(cat "$$version_path")"; then \
		echo_error "cannot extract version for docker file path '$$docker_file' from file '$$version_path'"; \
		return 1; \
	fi; \
	version="$$(trim_spaces "$$version")"; \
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
	local build_args_file="$${dir}/build-args.yaml"; \
	if [ ! -f "$$build_args_file" ]; then \
		return 0; \
	fi; \
	local -n __dest_build_args="$$dest_dict_name"; \
	local yq_b="$(YQ_BIN_FULL)"; \
	if ! "$$yq_b" '.' "$$build_args_file" > /dev/null; then \
		echo_error "build args file '$$build_args_file' is invalid yaml"; \
		return 1; \
	fi; \
	for k in $$("$$yq_b" '. | keys[]' "$$build_args_file"); do \
		local v_pat=".$$k"; \
		local v=""; \
		if ! v="$$("$$yq_b" -r "$$v_pat" "$$build_args_file")"; then \
			echo_error "cannot extract value for key '$$k' from build args file '$$build_args_file'"; \
			return 1; \
		fi; \
		__dest_build_args["$$k"]="$$v"; \
	done; \
	return 0; \
}; \
function build_dev_image() { \
	local name="$$1"; \
	local tp="$$2"; \
	local base_image_name="$${3:-}"; \
	local yq_b="$(YQ_BIN_FULL)"; \
	if [ ! -d "$$name" ]; then \
		return 254; \
	fi; \
	echo_info "Start build dev-container $$tp image '$$name'"; \
	local full_dir=""; \
	if ! full_dir="$$(realpath "$$name")"; then \
		echo_error "cannot extract realpath from $$tp image dir '$$name'"; \
		return 1; \
	fi; \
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
	if [ -n "$$base_image_name" ]; then \
		local base_image_tag=""; \
		local base_tags_file="$(__BASE_IMAGES_TAGS_FILE)"; \
		if ! base_image_tag="$$("$$yq_b" -re ".$${base_image_name}" "$$base_tags_file")"; then \
			echo_error "cannot extract base image '$$base_image_name' for $$tp image '$$name' from '$$base_tags_file'"; \
			return 1; \
		fi; \
		if [ -z "$$base_image_tag" ]; then \
			echo_error "base image '$$base_image_name' for $$tp image '$$name' tag is empty"; \
			return 1; \
		fi; \
		__base_image_args["BASE_IMAGE"]="$$base_image_tag"; \
	fi; \
	local tag=""; \
	if ! tag="$$(get_tag_for_dockerfile "$$docker_file")"; then \
		echo_error "cannot tag for $$tp image '$$name'"; \
		return 1; \
	fi; \
	if ! docker_build "$$tag" "__base_image_args" "$$docker_file" "$$full_dir"; then \
		echo_error "cannot build $$tp image '$$name'"; \
		return 1; \
	fi; \
	local tags_file="$${tp_dir}/$(__BASE_IMAGES_TAGS_BASENAME)"; \
	if ! touch "$$tags_file"; then \
		echo_error "cannot touch $$tp tags file '$$tags_file'"; \
		return 1; \
	fi; \
	if ! "$$yq_b" -i ".$$name = \"$$tag\"" "$$tags_file"; then \
		echo_error "cannot set tag '$$tag' for $$tp image '$$name' in tags file '$$tags_file'"; \
		return 1; \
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

agent-dev/dev-containers/base/build: install/yq
	@${INCLUDE_BUILD_BASE} \
	function __build_bases() { \
		build_dev_image "$$1" "base"; \
		return $$?; \
	}; \
	if ! foreach_dir_by_glob "$(__BASE_IMAGES_DIR)" "*" "__build_bases"; then \
		exit_with_err "Build base images failed"; \
	fi

agent-dev/dev-containers/base/build-and-push: export DOCKER_IMAGE_BUILD_AND_PUSH = true
agent-dev/dev-containers/base/build-and-push: agent-dev/dev-containers/base/build

agent-dev/dev-containers/final/build: install/yq
	@${INCLUDE_BUILD_BASE} \
	function __build_finals() { \
		local name="$$1"; \
		if [ ! -d "$$name" ]; then \
			return 254; \
		fi; \
		local base_image_name=""; \
		if ! base_image_name="$$(get_base_image_for_final_image "$$name")"; then \
			return 1; \
		fi; \
		build_dev_image "$$1" "final" "$$base_image_name"; \
		return $$?; \
	}; \
	if ! foreach_dir_by_glob "$(__BASE_IMAGES_FINAL_DIR)" "*" "__build_finals"; then \
		exit_with_err "Build final images failed"; \
	fi

agent-dev/dev-containers/final/build-and-push: export DOCKER_IMAGE_BUILD_AND_PUSH = true
agent-dev/dev-containers/final/build-and-push: agent-dev/dev-containers/final/build

agent-dev/dev-containers/deploy/all: export DOCKER_IMAGE_BUILD_AND_PUSH = true
agent-dev/dev-containers/deploy/all: agent-dev/dev-containers/base/build agent-dev/dev-containers/final/build

.PHONY: agent-dev/dev-containers/base/build agent-dev/dev-containers/base/build-and-push agent-dev/dev-containers/final/build agent-dev/dev-containers/final/build-and-push agent-dev/dev-containers/base/rebuild-all agent-dev/dev-containers/deploy/all
