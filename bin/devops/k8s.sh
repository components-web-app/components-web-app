#!/usr/bin/env bash

# The sitemap and page-cache warm, shared with bin/server/deploy.sh (#212). Sourced from the repository root, like this file;
# CWA_SITE_LIB names it from elsewhere.
. "${CWA_SITE_LIB:-./bin/lib/site.sh}"

rand_str() {
  len=32
  head -c 256 /dev/urandom > /tmp/urandom.out
  LC_ALL=C tr -dc 'a-zA-Z0-9' < /tmp/urandom.out > /tmp/urandom.tr
  head -c ${len} /tmp/urandom.tr
}

# Installs what a build job needs: git, if the docker image lacks it (docker and buildx are already there). Builds never need helm or kubectl.
install_build_dependencies() {
  command -v git >/dev/null || apk add --no-cache git
}

install_dependencies() {
  echo "➡️ Installing prerequisites..."
  # upgrade for curl fix https://github.com/curl/curl/issues/4357
  apk add --update-cache --upgrade --no-cache -U openssl curl tar gzip ca-certificates git nodejs npm bash

  echo "Install gcompat"
	apk add gcompat

	echo "➡️ Installing Helm..."
	curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
  chmod +x get_helm.sh
  VERIFY_CHECKSUM=true ./get_helm.sh -v "v${HELM_VERSION}"
	helm version

  echo "➡️ Installing kubectl v${KUBERNETES_VERSION}..."
  curl -L -o /usr/bin/kubectl "https://storage.googleapis.com/kubernetes-release/release/v${KUBERNETES_VERSION}/bin/linux/amd64/kubectl"
  chmod +x /usr/bin/kubectl
  kubectl version --client
}

# One key of the release's live Secret, decoded; empty when there is none.
deployed_value() {
  local value
  value=$(kubectl get secret "$1" -n "${3:-$KUBE_NAMESPACE}" -o go-template="{{ index .data \"$2\" }}" 2>/dev/null) || return 0
  case "$value" in ""|"<no value>") return 0 ;; esac
  printf '%s' "$value" | base64 -d
}

# APP_SECRET, NUXT_APP_SECRET, NUXT_CWA_COLLABORATION_SECRET, the JWT key pair and MERCURE_JWT_SECRET: a CI variable, else
# the deployed value, else a new one (#144).
deploy_secrets() {
	local full
	full=$(cwa_fullname "$1")
	if [ -z "${APP_SECRET}" ]; then
		APP_SECRET=$(deployed_value "$full" php-app-secret)
		[ -n "${APP_SECRET}" ] || { echo "Generate APP_SECRET..."; APP_SECRET="$(rand_str)"; }
		export APP_SECRET
	fi
	if [ -z "${MERCURE_JWT_SECRET}" ]; then
		MERCURE_JWT_SECRET=$(deployed_value "$full" mercure-publisher-jwt-key)
		[ -n "${MERCURE_JWT_SECRET}" ] || { echo "Generate MERCURE_JWT_SECRET..."; MERCURE_JWT_SECRET="$(rand_str)"; }
		export MERCURE_JWT_SECRET
	fi
	if [ -z "${JWT_SECRET_KEY}" ]; then
		local key passphrase
		key=$(deployed_value "$full" jwt-secret)
		passphrase=$(deployed_value "$full" jwt-passphrase)
		# The deployed key with its own passphrase; the public key is derived below.
		if [ -n "$key" ] && [ -n "$passphrase" ]; then
			export JWT_SECRET_KEY="$key" JWT_PASSPHRASE="$passphrase"
			unset JWT_PUBLIC_KEY
		fi
	fi
	# Nuxt's appSecret signs OG image URLs: every SSR pod needs the same one, at least 32 characters.
	if [ -z "${NUXT_APP_SECRET}" ]; then
		NUXT_APP_SECRET=$(deployed_value "$full-pwa-env" NUXT_APP_SECRET)
		[ -n "${NUXT_APP_SECRET}" ] || { echo "Generate NUXT_APP_SECRET..."; NUXT_APP_SECRET="$(rand_str)"; }
		export NUXT_APP_SECRET
	fi
	if [ "${#NUXT_APP_SECRET}" -lt 32 ]; then
		echo "!!!! NUXT_APP_SECRET must be at least 32 characters, or OG images return 500. !!!!"
		return 1
	fi
	deploy_collaboration_secret "$full" || return 1
	ensure_jwt_keys || return 1
	deploy_passwords "$1" || return 1
}

# NUXT_CWA_COLLABORATION_SECRET signs live co-editing's stored records (@cwa/nuxt-tiptap): every Nuxt pod needs the same
# one, at least 32 characters. A CI variable, else the deployed one, else a new one, so it stays the same across deploys:
# a new one rebuilds each text's record from its saved HTML, and drops typing that wasn't saved yet. $1: the release's fullname.
deploy_collaboration_secret() {
	if [ -z "${NUXT_CWA_COLLABORATION_SECRET}" ]; then
		NUXT_CWA_COLLABORATION_SECRET=$(deployed_value "$1-pwa-env" NUXT_CWA_COLLABORATION_SECRET)
		[ -n "${NUXT_CWA_COLLABORATION_SECRET}" ] || { echo "Generate NUXT_CWA_COLLABORATION_SECRET..."; NUXT_CWA_COLLABORATION_SECRET="$(rand_str)$(rand_str)"; }
		export NUXT_CWA_COLLABORATION_SECRET
	fi
	if [ "${#NUXT_CWA_COLLABORATION_SECRET}" -lt 32 ]; then
		echo "!!!! NUXT_CWA_COLLABORATION_SECRET must be at least 32 characters, or live co-editing doesn't start. !!!!"
		return 1
	fi
}

# ADMIN_PASSWORD and the in-cluster POSTGRES_PASSWORD: a CI variable, else the deployed value, else a new one, so no site
# runs on a public default and each site's are its own. Neither value is ever printed.
deploy_passwords() {
	local full
	full=$(cwa_fullname "$1")
	if [ -z "${ADMIN_PASSWORD}" ]; then
		ADMIN_PASSWORD=$(deployed_value "$full" admin-password)
		if [ -z "${ADMIN_PASSWORD}" ] || [ "${ADMIN_PASSWORD}" = admin ]; then
			ADMIN_PASSWORD="$(rand_str)"
			echo "Generated a new ADMIN_PASSWORD; it's what fixture loads give the admin user. Read it with:"
			echo "  kubectl get secret $full -n $KUBE_NAMESPACE -o go-template='{{ index .data \"admin-password\" }}' | base64 -d"
		fi
		export ADMIN_PASSWORD
	fi
	[ "${CWA_CI_POSTGRES_ENABLED:-true}" = "false" ] && return 0
	if [ -z "${POSTGRES_PASSWORD}" ]; then
		POSTGRES_PASSWORD=$(deployed_value "$1-postgresql" password)
		if [ -z "${POSTGRES_PASSWORD}" ]; then
			# Only for a new database: replacing a live one's password would restart it, emptied without persistence.
			local out
			if out=$(kubectl get statefulset "$1-postgresql" -n "$KUBE_NAMESPACE" -o name 2>&1); then
				echo "!!!! $1-postgresql exists but its password couldn't be read. Set POSTGRES_PASSWORD to its current password. !!!!"
				return 1
			fi
			case "$out" in
				*NotFound*|*"not found"*) ;;
				*) echo "!!!! Couldn't check for $1-postgresql: $out !!!!"; return 1 ;;
			esac
			echo "Generate POSTGRES_PASSWORD..."
			POSTGRES_PASSWORD="$(rand_str)"
		fi
		export POSTGRES_PASSWORD
	fi
	# Kept, never replaced: a new password restarts the pod, and without persistence that empties the database.
	if [ "${POSTGRES_PASSWORD}" = '!ChangeMe!' ]; then
		echo "" >&2
		echo "WARNING: the in-cluster PostgreSQL still uses the public default password. Change it in psql" >&2
		echo "(ALTER USER ... PASSWORD '<new>'), then set POSTGRES_PASSWORD to the same value and deploy." >&2
		[ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=Public database password::the in-cluster PostgreSQL uses the default password; set POSTGRES_PASSWORD"
	fi
	return 0
}

ensure_jwt_keys() {
	# A key supplied without its passphrase can't be decrypted, and a random
	# passphrase would never match it: login would fail at runtime with a
	# decryption error. So that is a deploy error, not something to fill in.
	if [ -n "${JWT_SECRET_KEY}" ] && [ -z "${JWT_PASSPHRASE}" ]; then
		echo "!!!! JWT_SECRET_KEY is set but JWT_PASSPHRASE is empty. Set the passphrase the key was generated with. !!!!"
		return 1
	fi

	# Quoted POSIX tests throughout: a PEM key has spaces and newlines, and busybox
	# ash splits an unquoted one inside [[ ]], silently making the test false.
	if [ -z "${JWT_SECRET_KEY}" ]; then
		# A new key pair, with a new passphrase unless one was given.
		if [ -z "${JWT_PASSPHRASE}" ]; then
			echo "Generate JWT_PASSPHRASE..."
			export JWT_PASSPHRASE="$(rand_str)"
		fi
		echo "Generate JWT_SECRET_KEY..."
		JWT_SECRET_KEY_FILE=/tmp/jwt_secret

		openssl genpkey -pass pass:"${JWT_PASSPHRASE}" -aes256 -algorithm rsa -pkeyopt rsa_keygen_bits:4096 -out ${JWT_SECRET_KEY_FILE}
		export JWT_SECRET_KEY=$(cat ${JWT_SECRET_KEY_FILE})
		export JWT_PUBLIC_KEY=$(openssl pkey -in "$JWT_SECRET_KEY_FILE" -passin pass:"$JWT_PASSPHRASE" -pubout)

		rm ${JWT_SECRET_KEY_FILE}
	elif [ -z "${JWT_PUBLIC_KEY}" ]; then
		# Lexik can derive the public key at runtime, but only by decrypting the
		# private key on every verification. Deriving it here puts the real key in
		# the chart, and fails the deploy if the passphrase doesn't match the key.
		echo "Derive JWT_PUBLIC_KEY from JWT_SECRET_KEY..."
		if ! JWT_PUBLIC_KEY=$(printf '%s\n' "$JWT_SECRET_KEY" | openssl pkey -passin pass:"$JWT_PASSPHRASE" -pubout 2>/dev/null) || [ -z "${JWT_PUBLIC_KEY}" ]; then
			echo "!!!! Could not decrypt JWT_SECRET_KEY with JWT_PASSPHRASE. Check that they belong together. !!!!"
			return 1
		fi
		export JWT_PUBLIC_KEY
	fi

}

# For Kubernetes environment gitlab runner use the localhost for DIND - see https://docs.gitlab.com/runner/executors/kubernetes.html#using-dockerdind
# Using shared runners for now.
setup_docker_environment() {
  if ! docker info &>/dev/null; then
    if [[ -z "$DOCKER_HOST" && "$KUBERNETES_PORT" ]]; then
      export DOCKER_HOST='tcp://localhost:2375'
    fi
  fi
}

setup_test_db_environment() {
  if [[ -z ${KUBERNETES_PORT+x} ]]; then
    DB_HOST=postgres
  else
    DB_HOST=localhost
  fi
  export DATABASE_CA_CERT=''
  export DATABASE_CLIENT_CERT=''
  export DATABASE_CLIENT_KEY=''
  export DATABASE_SSL_MODE='disable'

  export DATABASE_URL="pgsql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@${DB_HOST}:5432/${POSTGRES_DB}"
  echo "Test database: ${DATABASE_URL}"
}

# Prints the default branch's image tag (e.g. main); prints nothing when this build is on the default branch.
default_branch_slug() {
  local slug
  slug=$(printf '%s' "${CI_DEFAULT_BRANCH:-main}" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g; s/^-*//; s/-*$//' | cut -c1-63)
  if [[ -n "$slug" && "$slug" != "$TAG" ]]; then
    printf '%s' "$slug"
  fi
}

# --cache-from for the default branch's build cache, so a new branch's first build starts warm; nothing on that branch itself.
default_branch_cache_from() {
  local slug
  slug=$(default_branch_slug)
  if [[ -n "$slug" ]]; then
    printf -- '--cache-from type=registry,ref=%s:%s' "$1" "$slug"
  fi
}

# Prints a hash of everything an image's build depends on: the git tree of its context dir ($1), the build options ($2) and the ISO week.
# Same hash = same image; the week makes moving base images reach a build at least weekly.
image_inputs() {
  local tree
  tree=$(git rev-parse "HEAD:$1" 2>/dev/null) || { echo "❌ No git tree for $1" >&2; return 1; }
  printf '%s|%s|%s' "$tree" "$2" "$(date -u +%G-W%V)" | sha256sum | cut -c1-40
}

# Returns 0 (skip the build) when an image already pushed was built from the same inputs hash ($3), and records its digest; returns 1 to build.
# Looks at this branch's tag, then the default branch's (a new branch's first push). CWA_CI_BUILD_FORCE="true" always builds.
reuse_image() {
  local name="$1" repo="$2" inputs="$3" ref found digest
  [ "${CWA_CI_BUILD_FORCE:-}" != "true" ] && ! patch_run || return 1
  for ref in "$TAG" $(default_branch_slug); do
    # The hash stored in that image's label, if the image exists.
    found=$(docker buildx imagetools inspect --format '{{json .Image}}' "$repo:$ref" 2>/dev/null \
      | grep -o "\"$IMAGE_INPUTS_LABEL\": *\"[0-9a-f]*\"" | head -1 | sed 's/.*"\([0-9a-f]*\)"$/\1/')
    [ "$found" = "$inputs" ] || continue
    # A default-branch image: tag it for this branch too (same digest, nothing copied).
    if [ "$ref" != "$TAG" ]; then
      docker buildx imagetools create --tag "$repo:$TAG" "$repo:$ref" || return 1
    fi
    # The digest the deploy pins, as a build would record it.
    digest=$(docker buildx imagetools inspect --format '{{json .Manifest}}' "$repo:$TAG" | grep -m1 -o '"digest": *"sha256:[0-9a-f]*"' | grep -o 'sha256:[0-9a-f]*') || return 1
    echo "♻️ $repo:$ref was built from these inputs ($inputs): not building $name again."
    save_image_digest "$name" "$digest"
    return
  done
  echo "Building $name: no image from these inputs ($inputs)."
  return 1
}

# The image label holding the inputs hash.
IMAGE_INPUTS_LABEL=rocks.cwa.ci.inputs

# Media credentials: Workload Identity (CWA_CI_GCLOUD_SERVICE_ACCOUNT, a Google service account's email) or a key
# (GCLOUD_JSON), never both, so a leftover key can't quietly stay in use.
gcloud_credentials() {
  local account="${CWA_CI_GCLOUD_SERVICE_ACCOUNT:-}"
  [ -n "$account" ] || return 0
  case "$account" in
    *[!a-z0-9.@-]*|*@*@*) echo "❌ CWA_CI_GCLOUD_SERVICE_ACCOUNT '$account' is not a service account email." >&2; return 1 ;;
    ?*@?*.iam.gserviceaccount.com) ;;
    *) echo "❌ CWA_CI_GCLOUD_SERVICE_ACCOUNT '$account' is not a service account email (…@<project>.iam.gserviceaccount.com)." >&2; return 1 ;;
  esac
  case "${GCLOUD_JSON:-}" in
    ""|"{}") ;;
    *) echo "❌ Both CWA_CI_GCLOUD_SERVICE_ACCOUNT and GCLOUD_JSON are set: delete the GCLOUD_JSON variable (and its key in Google Cloud) to use Workload Identity." >&2; return 1 ;;
  esac
  echo "Media access: Workload Identity as $account"
}

# A patch run: the deployments service rebuilding production's commit for OS and runtime fixes (CWA_CI_PATCH_RUN).
patch_run() { [ "${CWA_CI_PATCH_RUN:-}" = "true" ]; }

# A patch run builds from fresh base images, with no build cache, so every fixed package reaches the image.
patch_build_args() {
  if patch_run; then printf -- '--pull --no-cache'; fi
}

# The php base to build on (#208): from source when asked, in a patch run (fresh FrankenPHP, PHP and Debian), or in the
# template's own CI so its patches are tested; else CWA_CI_PHP_BASE_IMAGE or the Dockerfile's default.
php_base_build_args() {
  php_base=
  if [ "${CWA_CI_PHP_IMAGE_FROM_SOURCE:-}" = "true" ]; then
    php_base=cwa_php_base
  elif [ -n "${CWA_CI_PHP_BASE_IMAGE:-}" ]; then
    php_base=$CWA_CI_PHP_BASE_IMAGE
  elif patch_run; then
    php_base=cwa_php_base
  elif [ "${CWA_CI_PHP_IMAGE_FROM_SOURCE:-}" != "false" ] \
    && { [ "${CI_PROJECT_PATH:-}" = "silverback-web-apps/cwa/components-web-app" ] || [ "${GITHUB_REPOSITORY:-}" = "components-web-app/components-web-app" ]; }; then
    php_base=cwa_php_base
  fi
  case "$php_base" in
    "") return 0 ;;
    *[!A-Za-z0-9._:/@-]*) echo "CWA_CI_PHP_BASE_IMAGE '$php_base' is not an image reference." >&2; return 1 ;;
  esac
  printf -- '--build-arg CWA_PHP_BASE=%s' "$php_base"
}

build_api() {
  # https://gitlab.com/help/ci/variables/predefined_variables.md
  if [[ -n "$CI_REGISTRY_USER" ]]; then
    echo "Logging to GitLab Container Registry with CI credentials..."
    docker login -u "$CI_REGISTRY_USER" -p "$CI_REGISTRY_PASSWORD" "$CI_REGISTRY"
    echo ""
  fi

	docker buildx version
	docker context create builder
	docker buildx create builder --driver=docker-container --use

  # COMPOSER_AUTH (from GITHUB_TOKEN in setup.sh) authenticates composer's ~180
  # downloads from github.com. A build secret, so it's never written to the
  # image; empty is fine, the Dockerfile only uses it when it has content.
  php_base_args=$(php_base_build_args) || return 1
  # Stop here when an existing image was built from the same inputs.
  inputs=$(image_inputs api "$php_base_args frankenphp_prod") || return 1
  reuse_image PHP "$PHP_REPOSITORY" "$inputs" && return 0
  # An SBOM and full provenance go with the image into the registry (#250).
  docker buildx build --push \
  	--sbom=true --provenance=mode=max \
  	$(patch_build_args) \
  	--label "$IMAGE_INPUTS_LABEL=$inputs" \
  	--secret id=composer_auth,env=COMPOSER_AUTH \
  	--cache-to type=registry,ref=$PHP_REPOSITORY_CACHE:$TAG,mode=max \
  	--cache-from type=registry,ref=$PHP_REPOSITORY_CACHE:$TAG \
  	$(default_branch_cache_from "$PHP_REPOSITORY_CACHE") \
  	$php_base_args \
  	--tag $PHP_REPOSITORY:$TAG \
  	--metadata-file build-metadata.json \
  	--target frankenphp_prod \
  	"api" || return 1
  save_image_digest PHP
}

build_app() {
  # https://gitlab.com/help/ci/variables/predefined_variables.md
  if [[ -n "$CI_REGISTRY_USER" ]]; then
    echo "Logging to GitLab Container Registry with CI credentials..."
    docker login -u "$CI_REGISTRY_USER" -p "$CI_REGISTRY_PASSWORD" "$CI_REGISTRY"
    echo ""
  fi

	docker buildx version
	docker context create builder
  docker buildx create builder --driver=docker-container --use

  # Stop here when an existing image was built from the same inputs.
  inputs=$(image_inputs app "CI=true prod") || return 1
  reuse_image APP "$APP_REPOSITORY" "$inputs" && return 0
  # Site settings are runtime env: never pass one as a --build-arg or --secret.
  # mode=max caches the builder stage too (pnpm fetch, base setup), not only the final image's layers.
  # An SBOM and full provenance go with the image into the registry (#250).
  docker buildx build \
    --sbom=true --provenance=mode=max \
    $(patch_build_args) \
    --label "$IMAGE_INPUTS_LABEL=$inputs" \
    --build-arg CI=true \
    --push \
    --cache-to type=registry,ref=$APP_REPOSITORY_CACHE:$TAG,mode=max \
    --cache-from type=registry,ref=$APP_REPOSITORY_CACHE:$TAG \
    $(default_branch_cache_from "$APP_REPOSITORY_CACHE") \
  	--tag $APP_REPOSITORY:$TAG \
  	--metadata-file build-metadata.json \
  	--target prod \
  	"app" || return 1
  save_image_digest APP
}

# The image's digest ($2 when reused, else the build's), for the deploys (#164): GitLab reads image_digest.env (a dotenv artifact), GitHub a step output.
save_image_digest() {
  local digest="${2:-}"
  [ -n "$digest" ] || digest=$(sed -n 's/.*"containerimage.digest": *"\(sha256:[0-9a-f]*\)".*/\1/p' build-metadata.json | head -1)
  [ -n "$digest" ] || { echo "❌ No image digest in build-metadata.json" >&2; return 1; }
  echo "$1 image digest: $digest"
  echo "CWA_CI_$1_IMAGE_DIGEST=$digest" > image_digest.env
  if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "digest=$digest" >> "$GITHUB_OUTPUT"; fi
}

REGISTRY_MANIFEST_TYPES="application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json"

# curl against the registry, with REGISTRY_TOKEN when there is one.
registry_curl() {
  if [ -n "${REGISTRY_TOKEN:-}" ]; then
    curl -sSf -H "Authorization: Bearer $REGISTRY_TOKEN" "$@"
  else
    curl -sSf "$@"
  fi
}

# Sets REGISTRY_TOKEN for repository path $2 on host $1, from the registry's WWW-Authenticate challenge.
registry_login() {
  local challenge realm service
  REGISTRY_TOKEN=""
  challenge=$(curl -sS -o /dev/null -D - "${REGISTRY_SCHEME:-https}://$1/v2/" | tr -d '\r' | sed -n 's/^[Ww][Ww][Ww]-[Aa]uthenticate: *Bearer *//p')
  realm=$(printf '%s' "$challenge" | sed -n 's/.*realm="\([^"]*\)".*/\1/p')
  service=$(printf '%s' "$challenge" | sed -n 's/.*service="\([^"]*\)".*/\1/p')
  [ -n "$realm" ] || return 0
  if [ -n "${CI_REGISTRY_USER:-}" ]; then
    set -- -u "$CI_REGISTRY_USER:$CI_REGISTRY_PASSWORD" -G "$realm" --data-urlencode "service=$service" --data-urlencode "scope=repository:$2:pull,push"
  else
    set -- -G "$realm" --data-urlencode "service=$service" --data-urlencode "scope=repository:$2:pull"
  fi
  REGISTRY_TOKEN=$(curl -sSf "$@" | sed -n 's/.*"token" *: *"\([^"]*\)".*/\1/p') || return 1
  [ -n "$REGISTRY_TOKEN" ] || { echo "❌ The registry gave no token for $2" >&2; return 1; }
}

# Prints the digest to deploy for repository $1 (#164): $2, this pipeline's build, or else :$TAG's current digest.
image_digest() {
  local repo="$1" digest="$2" host path
  host=${repo%%/*}
  path=${repo#*/}
  if [ -z "$digest" ]; then
    registry_login "$host" "$path" || return 1
    digest=$(registry_curl -I -H "Accept: $REGISTRY_MANIFEST_TYPES" "${REGISTRY_SCHEME:-https}://$host/v2/$path/manifests/$TAG" \
      | tr -d '\r' | sed -n 's/^[Dd]ocker-[Cc]ontent-[Dd]igest: *//p') || return 1
  fi
  case "$digest" in
    sha256:*) printf '%s' "$digest" ;;
    *) echo "❌ No digest for $repo:$TAG" >&2; return 1 ;;
  esac
}

# Prints the current digest of Docker Hub image $1:$2, anonymously: the CI registry's login never goes to Docker Hub.
public_image_digest() {
  local repo="$1" tag="$2" host="${DOCKER_HUB_REGISTRY:-registry-1.docker.io}" path
  case "$repo" in */*) path="$repo" ;; *) path="library/$repo" ;; esac
  (
    CI_REGISTRY_USER="" CI_REGISTRY_PASSWORD=""
    registry_login "$host" "$path" || exit 1
    registry_curl -I -H "Accept: $REGISTRY_MANIFEST_TYPES" "${REGISTRY_SCHEME:-https}://$host/v2/$path/manifests/$tag" \
      | tr -d '\r' | sed -n 's/^[Dd]ocker-[Cc]ontent-[Dd]igest: *\(sha256:[0-9a-f]*\).*/\1/p'
  )
}

# Sets POSTGRES_IMAGE_DIGEST and REDIS_IMAGE for release $1 (track $2). Other deploys keep the digest the live pod runs,
# so only a patch run moves them: it pins each tag's current digest. An in-cluster PostgreSQL without a volume keeps
# its image, because a restart empties it.
service_images() {
  local name="$1" track="$2" pg_tag="${CWA_CI_POSTGRES_IMAGE_TAG:-18-alpine}" redis_image live volumes digest
  POSTGRES_IMAGE_DIGEST="" REDIS_IMAGE=""
  if [ "${CWA_CI_POSTGRES_ENABLED:-true}" != "false" ]; then
    live=$(kubectl get statefulset "$name-postgresql" -n "$KUBE_NAMESPACE" \
      -o jsonpath='{.spec.template.spec.containers[?(@.name=="postgresql")].image}{" "}{.spec.volumeClaimTemplates[*].metadata.name}' 2>/dev/null) || live=""
    volumes=${live#* }
    live=${live%% *}
    case "$live" in "postgres:$pg_tag@sha256:"*) POSTGRES_IMAGE_DIGEST=${live#*@} ;; esac
    if patch_run; then
      if [ -n "$live" ] && [ -z "$volumes" ]; then
        echo "⚠️ Patch run: the in-cluster PostgreSQL keeps its image. It has no volume, so a restart would empty it."
      elif digest=$(public_image_digest postgres "$pg_tag") && [ -n "$digest" ]; then
        [ "$digest" = "$POSTGRES_IMAGE_DIGEST" ] || echo "Patch run: PostgreSQL postgres:$pg_tag@$digest"
        POSTGRES_IMAGE_DIGEST=$digest
      else
        echo "⚠️ Patch run: couldn't read postgres:$pg_tag's digest, so the in-cluster PostgreSQL keeps its image." >&2
      fi
    fi
  fi
  api_scaled "$track" || return 0
  # The chart's Redis image; the live pod's digest only while it runs that tag.
  redis_image=$(sed -n 's/^    image: \(redis:[^ ]*\)$/\1/p' helm/cwa/values.yaml | head -1)
  [ -n "$redis_image" ] || return 0
  live=$(kubectl get deployment "$(cwa_fullname "$name")-redis" -n "$KUBE_NAMESPACE" \
    -o jsonpath='{.spec.template.spec.containers[?(@.name=="redis")].image}' 2>/dev/null) || live=""
  case "$live" in "$redis_image@sha256:"*) REDIS_IMAGE=$live ;; esac
  if patch_run; then
    if digest=$(public_image_digest "${redis_image%%:*}" "${redis_image#*:}") && [ -n "$digest" ]; then
      [ "$redis_image@$digest" = "$REDIS_IMAGE" ] || echo "Patch run: Redis $redis_image@$digest"
      REDIS_IMAGE="$redis_image@$digest"
    else
      echo "⚠️ Patch run: couldn't read $redis_image's digest, so Redis keeps its image." >&2
    fi
  fi
}

# Copies repository $1's manifest $2 to tag $3 through the registry API: no pull, no new layers.
copy_image_tag() {
  local repo="$1" digest="$2" target="$3" host path body type
  host=${repo%%/*}
  path=${repo#*/}
  registry_login "$host" "$path" || return 1
  body=$(mktemp)
  type=$(registry_curl -H "Accept: $REGISTRY_MANIFEST_TYPES" -D - -o "$body" "${REGISTRY_SCHEME:-https}://$host/v2/$path/manifests/$digest" \
    | tr -d '\r' | sed -n 's/^[Cc]ontent-[Tt]ype: *//p' | tail -1) || { rm -f "$body"; return 1; }
  registry_curl -X PUT -H "Content-Type: $type" --data-binary "@$body" -o /dev/null \
    "${REGISTRY_SCHEME:-https}://$host/v2/$path/manifests/$target" || { rm -f "$body"; echo "❌ Couldn't tag $repo@$digest as $target" >&2; return 1; }
  rm -f "$body"
  echo "Tagged $repo@$digest as $target"
}

# The track's own registry tag: production, staging or canary; none for review apps.
image_track_tag() {
  case "${1:-stable}" in
    stable) echo production ;;
    staging|canary) echo "$1" ;;
  esac
}

# Sets PHP_IMAGE_TAG and APP_IMAGE_TAG (<track tag>@<digest>) for track $1's deploy, before helm (#164). Moves no tag:
# pods run the digest, so promote_images copies the track tag only once the deploy succeeded.
pin_images() {
  local target
  target=$(image_track_tag "$1")
  PHP_IMAGE_DIGEST=$(image_digest "$PHP_REPOSITORY" "${CWA_CI_PHP_IMAGE_DIGEST:-}") || return 1
  APP_IMAGE_DIGEST=$(image_digest "$APP_REPOSITORY" "${CWA_CI_APP_IMAGE_DIGEST:-}") || return 1
  PHP_IMAGE_TAG="${target:-$TAG}@$PHP_IMAGE_DIGEST"
  APP_IMAGE_TAG="${target:-$TAG}@$APP_IMAGE_DIGEST"
  export PHP_IMAGE_TAG APP_IMAGE_TAG PHP_IMAGE_DIGEST APP_IMAGE_DIGEST
  echo "Deploying php $PHP_REPOSITORY:$PHP_IMAGE_TAG"
  echo "Deploying app $APP_REPOSITORY:$APP_IMAGE_TAG"
}

# After track $1's deploy succeeded: copies the pinned builds to the track tag, which keeps the registry from deleting
# what runs (#164). A failed migration or rollout never gets here, so the tag keeps the last good build.
promote_images() {
  local target attempt
  target=$(image_track_tag "$1")
  [ -n "$target" ] || return 0
  for attempt in 1 2 3; do
    copy_image_tag "$PHP_REPOSITORY" "$PHP_IMAGE_DIGEST" "$target" \
      && copy_image_tag "$APP_REPOSITORY" "$APP_IMAGE_DIGEST" "$target" && return 0
    [ "$attempt" = 3 ] || sleep "${CWA_CI_REGISTRY_RETRY_DELAY:-5}"
  done
  return 1
}

# Waits for release $1's PWA, then API, rollout (CWA_CI_DEPLOY_ROLLOUT_TIMEOUT, 900s each). A pod whose entrypoint
# migration fails never becomes ready, so its build is never promoted (#164).
wait_for_rollouts() {
  local name="$1" timeout="${CWA_CI_DEPLOY_ROLLOUT_TIMEOUT:-900}" side deploy
  for side in cwa-pwa cwa; do
    deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" -l "app.kubernetes.io/name=$side,app.kubernetes.io/instance=$name" -o name | sed -n 1p)
    [ -n "$deploy" ] || { echo "❌ No $side deployment for release '$name'." >&2; return 1; }
    echo "Waiting for the $side rollout (at most ${timeout}s)..."
    if ! kubectl rollout status "$deploy" -n "$KUBE_NAMESPACE" --timeout="${timeout}s"; then
      echo "!!!! THE $side ROLLOUT DID NOT FINISH: the track tag still points at the last good build. !!!!"
      echo "   kubectl describe $deploy -n $KUBE_NAMESPACE; kubectl logs $deploy -n $KUBE_NAMESPACE --all-containers"
      [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Rollout failed::$side did not become ready"
      return 1
    fi
  done
}

# Whether api/tests/$1 has a test: a new project starts with none, and PHPUnit fails on an empty suite.
has_php_tests() {
  [ -n "$(find "api/tests/$1" -name '*Test.php' 2>/dev/null)" ] || { echo "No tests in api/tests/$1."; return 1; }
}

run_test_phpunit() {
  has_php_tests Unit || return 0
  echo "run_phpunit function"
  cd ./api || return
  mkdir -p build/logs/phpunit/
  composer install -o --prefer-dist --no-scripts --ignore-platform-reqs
  APP_ENV=test vendor/bin/phpunit tests/Unit --log-junit build/logs/phpunit/junit.xml
}

run_test_functional() {
  has_php_tests Functional || return 0
  # HTTP tests through API Platform's test client (tests/Functional). Each test drops and
  # rebuilds the schema, so this needs the job's own database (setup_test_db_environment).
  # CI variables can carry the real site's TRUSTED_HOSTS; the test client's host is localhost.
  export TRUSTED_HOSTS='^(?:localhost|caddy(?:\.local)?|example\.com)$'
  # CI variables beat .env.test: a project's live mail relay would deliver test email. Unset, tests get null://null.
  unset MAILER_DSN MAILER_EMAIL
  # CI's JWT_* hold key contents for the deploy, not .env's paths (#130).
  unset JWT_SECRET_KEY JWT_PUBLIC_KEY JWT_PASSPHRASE
  # A site's admin CI variables would replace .env's admin/admin, which the sign-in tests use.
  unset ADMIN_USERNAME ADMIN_PASSWORD ADMIN_EMAIL
  echo "run_test_functional function"
  cd ./api || return
  mkdir -p build/logs/phpunit/
  composer install -o --prefer-dist --no-scripts --ignore-platform-reqs
  # A test that signs in needs a keypair matching .env's JWT_PASSPHRASE. The
  # .pem files are git-ignored, so they aren't in the image, and this job doesn't
  # run ensure_jwt_keys. --skip-if-exists leaves a working local checkout alone.
  APP_ENV=test php bin/console lexik:jwt:generate-keypair --skip-if-exists --no-interaction
  APP_ENV=test vendor/bin/phpunit tests/Functional --log-junit build/logs/phpunit/functional.xml
}

# Browser tests (#157): this ref's php and app images in a throwaway stack (e2e/run.sh). Opt-in: CWA_CI_E2E_ENABLED.
run_browser_tests() {
  if [ -n "$CI_REGISTRY_USER" ]; then
    echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
  fi
  # CWA_CI_E2E_SCALED="true" runs them against two php pods on one Redis and one Mercure hub (#85).
  # CWA_CI_E2E_STORAGE="gcloud" stores media in a Cloud Storage stand-in instead of the local volume (#211).
  E2E_PHP_IMAGE="$PHP_REPOSITORY:$TAG" E2E_APP_IMAGE="$APP_REPOSITORY:$TAG" E2E_SCALED="${CWA_CI_E2E_SCALED:-}" \
    E2E_STORAGE="${CWA_CI_E2E_STORAGE:-}" sh ./e2e/run.sh
}

# A leading or trailing dot means the url's variable (e.g. KUBE_INGRESS_BASE_DOMAIN) was empty.
check_kube_domain() {
  case "$DOMAIN" in
    ''|.*|*.)
      echo "No domain to deploy to ('$DOMAIN'). setup.sh takes DOMAIN from the job's environment"
      echo "url (CI_ENVIRONMENT_URL), unless bin/devops/project.sh sets it: set the job's"
      echo "environment url, or the variable it uses (e.g. KUBE_INGRESS_BASE_DOMAIN)."
      return 1
      ;;
  esac
}

apply_kube_context() {
	kubectl config get-contexts
  if [ -n "$KUBE_CONTEXT" ]; then kubectl config use-context "$KUBE_CONTEXT"; fi
}

set_namespace() {
	# the default service account will not allow creating of the namespace - we should look at this
	# when creating role bindings for the ci pipeline user to see if it's possible to allow
	# the user to create and delete specific namespaces
	if [[ -z "$KUBE_NAMESPACE" ]]; then
    export KUBE_NAMESPACE="$CI_PROJECT_NAME-$CI_ENVIRONMENT_SLUG"
    echo "KUBE_NAMESPACE not set. Defaulting to '$KUBE_NAMESPACE'"
  fi
}

# Exit code of a review job whose branch has no namespace: GitLab shows it orange, not red (#4).
# Keep it in sync with the review job's `allow_failure: exit_codes` in .gitlab-ci.yml.
REVIEW_NO_NAMESPACE_EXIT_CODE=3

# Prints present, missing or error for $KUBE_NAMESPACE (call set_namespace first).
# NotFound and Forbidden both mean nobody provisioned it for this project; anything
# else (no cluster, a bad context) is a real error and must not look like a skip.
review_namespace_state() {
	ns_output=$(kubectl get namespace "$KUBE_NAMESPACE" 2>&1) && { echo present; return 0; }
	case "$ns_output" in
		*NotFound*|*Forbidden*|*forbidden*) echo missing ;;
		*) echo "$ns_output" >&2; echo error ;;
	esac
}

skip_review_without_namespace() {
	set_namespace
	case "$(review_namespace_state)" in
		present) ;;
		missing)
			echo "No namespace '$KUBE_NAMESPACE', so this branch has no review environment to deploy to."
			echo "Create it, with its role bindings, if this branch needs one."
			exit "$REVIEW_NO_NAMESPACE_EXIT_CODE"
			;;
		*)
			echo "Could not check for the namespace '$KUBE_NAMESPACE'."
			return 1
			;;
	esac
}

# Follow-on review jobs still run after an orange review (#99); environment_url.txt exists only if it deployed.
skip_unless_review_deployed() {
	if [ ! -f environment_url.txt ]; then
		echo "The review job didn't deploy (this branch has no namespace), so there is no review environment to use."
		exit "$REVIEW_NO_NAMESPACE_EXIT_CODE"
	fi
}

ensure_namespace() {
	set_namespace
	echo "Ensuring namespace: $KUBE_NAMESPACE"
	NS_INFO=$(kubectl describe namespace "$KUBE_NAMESPACE" || EXIT_CODE=$? && true)
	if [[ -z "$NS_INFO" ]]; then
		echo ${EXIT_CODE}
	  echo "Namespaces must be created manually with appropriate role bindings. It is not secure to allow a single project to have the permissions to manage namespaces and role bindings across the cluster."
		echo "YOU MUST CREATE THE NAMESPACE '$KUBE_NAMESPACE'"
		false
	fi
}

create_docker_pull_secret() {
  if [[ "$CI_PROJECT_VISIBILITY" = "public" ]]; then
  	echo "Project is public - skipping secret creation"
    return
  fi
  echo "Create secret..."

  kubectl create secret -n "$KUBE_NAMESPACE" \
    docker-registry $GITLAB_PULL_SECRET_NAME \
    --docker-server="$CI_REGISTRY" \
    --docker-username="${CI_DEPLOY_USER:-$CI_REGISTRY_USER}" \
    --docker-password="${CI_DEPLOY_PASSWORD:-$CI_REGISTRY_PASSWORD}" \
    --docker-email="$GITLAB_USER_EMAIL" \
    -o yaml --dry-run=client | kubectl apply -n "$KUBE_NAMESPACE" -f -
}

generate_alias_tls_yaml() {
  track=${1:-stable}
  if [ "$track" != "stable" ]; then
    return
  fi

  alias_yaml=""

  if [ -n "${KUBE_INGRESS_ALIAS_DOMAINS:-}" ]; then
    OLD_IFS=$IFS
    IFS=','
    for alias in $KUBE_INGRESS_ALIAS_DOMAINS; do
      alias=$(echo "$alias" | awk '{$1=$1;print}')
      if [ -n "$alias" ]; then
        alias_yaml="$alias_yaml        - $alias
"
      fi
    done
    IFS=$OLD_IFS
  fi

  printf "%s" "$alias_yaml"
}

# Optional ingress-nginx rate limits (#106). Counts every request (hits, /_nuxt) by
# the connecting address, so keep it far above Caddy's and off behind Cloudflare.
ingress_rate_limit_annotations() {
  if [ -z "${CWA_CI_INGRESS_RATE_LIMIT_RPS:-}" ]; then
    return
  fi
  printf '    "nginx.ingress.kubernetes.io/limit-rps": "%s"\n' "$CWA_CI_INGRESS_RATE_LIMIT_RPS"
  if [ -n "${CWA_CI_INGRESS_RATE_LIMIT_BURST_MULTIPLIER:-}" ]; then
    printf '    "nginx.ingress.kubernetes.io/limit-burst-multiplier": "%s"\n' "$CWA_CI_INGRESS_RATE_LIMIT_BURST_MULTIPLIER"
  fi
  if [ -n "${CWA_CI_INGRESS_RATE_LIMIT_CONNECTIONS:-}" ]; then
    printf '    "nginx.ingress.kubernetes.io/limit-connections": "%s"\n' "$CWA_CI_INGRESS_RATE_LIMIT_CONNECTIONS"
  fi
}

# The chart's `cwa.fullname` for a release (which names its main ingress); k8s.sh sets no name overrides.
cwa_fullname() {
  local full
  case "$1" in
    *cwa*) full="$1" ;;
    *) full="$1-cwa" ;;
  esac
  printf '%s' "$full" | cut -c1-63 | sed 's/-*$//'
}

# The ingress's TLS secret (and cert-manager Certificate) for release $2 on track $1. Review apps get one each, since several
# can share a namespace (#221); other tracks keep <CWA_CI_TLS_SECRET_NAME>-<track>-api. At most 63 characters (a label value).
tls_secret_name() {
  local name
  case "$1" in
    review) name="$CWA_CI_TLS_SECRET_NAME-$2-api" ;;
    *) name="$CWA_CI_TLS_SECRET_NAME-$1-api" ;;
  esac
  if [ "${#name}" -gt 63 ]; then
    name="$(printf '%s' "$name" | cut -c1-54 | sed 's/-*$//')-$(printf '%s' "$name" | sha256sum | cut -c1-8)"
  fi
  printf '%s' "$name"
}

# Picks the stable ingress's TLS secret; a changed host list gets a new one, issued before helm switches to it (#86).
# Sets TLS_SECRET_NAME, and TLS_PREVIOUS_SECRET_NAME for cleanup_tls_certificates.
ensure_tls_certificate() {
  local track="${1-stable}" release_name="$2" base="$3"
  local names current current_names hash new

  TLS_SECRET_NAME="$base"
  TLS_PREVIOUS_SECRET_NAME=""
  if [ "$track" != "stable" ] || [ "${CWA_CI_INGRESS_ENABLED:-false}" != "true" ] || [ -z "${CWA_CI_CLUSTER_ISSUER:-}" ]; then
    return 0
  fi
  if ! kubectl auth can-i create certificates.cert-manager.io -n "$KUBE_NAMESPACE" >/dev/null 2>&1; then
    echo "⚠️ TLS: cannot create cert-manager Certificates in '$KUBE_NAMESPACE', so a change of hostnames is not protected. Using '$base'."
    return 0
  fi

  names=$( { echo "$DOMAIN"; generate_alias_tls_yaml "$track" | sed 's/^ *- *//'; } \
    | tr 'A-Z' 'a-z' | sed '/^$/d' | sort -u )

  # The chart's own ingress by name: not by label (a redirect ingress shares them) or host (DOMAIN changes at launch).
  current=$(kubectl get ingress "$(cwa_fullname "$release_name")" -n "$KUBE_NAMESPACE" \
    -o jsonpath='{.spec.tls[0].secretName}' 2>/dev/null || true)
  if [ -z "$current" ]; then
    # First deploy of this release: nothing is live yet, so cert-manager's ingress-shim
    # issues the certificate from the ingress, as it always has.
    echo "TLS: no live ingress yet, using '$base'"
    return 0
  fi

  current_names=$(kubectl get certificate "$current" -n "$KUBE_NAMESPACE" \
    -o jsonpath='{range .spec.dnsNames[*]}{@}{"\n"}{end}' 2>/dev/null \
    | tr 'A-Z' 'a-z' | sed '/^$/d' | sort -u)
  if [ "$current_names" = "$names" ]; then
    TLS_SECRET_NAME="$current"
    echo "TLS: hostnames unchanged, keeping '$current'"
    return 0
  fi

  hash=$(printf '%s\n' "$names" | sha256sum | cut -c1-8)
  if [ -z "$hash" ]; then
    echo "❌ TLS: could not hash the hostname list (is sha256sum installed?)"
    return 1
  fi
  new="$base-$hash"
  echo "TLS: hostnames are changing, so the new certificate is issued before the ingress moves to it"
  echo "  live '$current':"; printf '%s\n' "${current_names:-(no Certificate found)}" | sed 's/^/    /'
  echo "  new  '$new':";     printf '%s\n' "$names" | sed 's/^/    /'

  kubectl apply -n "$KUBE_NAMESPACE" -f - <<EOF || return 1
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: $new
  labels:
    app.kubernetes.io/instance: $release_name
    cwa.rocks/tls-rotation: "true"
spec:
  secretName: $new
  issuerRef:
    group: cert-manager.io
    kind: ClusterIssuer
    name: $CWA_CI_CLUSTER_ISSUER
  dnsNames:
$(printf '%s\n' "$names" | sed 's/^/    - /')
EOF

  if ! kubectl wait -n "$KUBE_NAMESPACE" --for=condition=Ready "certificate/$new" \
      --timeout="${CWA_CI_TLS_CERTIFICATE_TIMEOUT:-600s}"; then
    echo "❌ TLS CERTIFICATE NOT READY: '$new' was not issued, so the deploy stopped before changing anything."
    echo "   The live site still serves '$current'. Check every hostname above resolves to this cluster, then re-run."
    kubectl describe certificate "$new" -n "$KUBE_NAMESPACE" | sed -n '/^Status:/,$p' || true
    kubectl get challenges -n "$KUBE_NAMESPACE" 2>/dev/null || true
    [ -n "${GITHUB_ACTIONS:-}" ] && echo "::error::TLS certificate '$new' was not issued; nothing was deployed."
    return 1
  fi

  TLS_SECRET_NAME="$new"
  TLS_PREVIOUS_SECRET_NAME="$current"
}

# Deletes the certificates ensure_tls_certificate created for this release, except the one
# now in use and the one it replaced. The previous one is kept so a rollback lands on a
# valid certificate. Only runs after a successful helm upgrade.
cleanup_tls_certificates() {
  local release_name="$1" keep_current="$2" keep_previous="$3" cert

  for cert in $(kubectl get certificate -n "$KUBE_NAMESPACE" \
      -l "cwa.rocks/tls-rotation=true,app.kubernetes.io/instance=$release_name" \
      -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null); do
    if [ "$cert" = "$keep_current" ] || [ "$cert" = "$keep_previous" ]; then
      continue
    fi
    echo "TLS: removing superseded certificate '$cert'"
    kubectl delete certificate "$cert" -n "$KUBE_NAMESPACE" --ignore-not-found || true
    kubectl delete secret "$cert" -n "$KUBE_NAMESPACE" --ignore-not-found || true
  done
}

# Souin silently lets a later store or `timeout` block in CADDY_CACHE_EXTRA_CONFIG replace the Caddyfile's (#170).
check_cache_config() {
  local line word bad="" timeout="${CWA_API_CADDY_CACHE_BACKEND_TIMEOUT:-}"
  while IFS= read -r line; do
    set -f
    # shellcheck disable=SC2086
    set -- $line
    set +f
    word="${1:-}"
    case "$word" in
      badger|etcd|nats|nuts|olric|otter|redis|simplefs|storers)
        bad="${bad}  '$word' is a store: set CWA_API_CADDY_CACHE_STORAGE instead (default otter)
" ;;
      timeout)
        bad="${bad}  'timeout' replaces the Caddyfile's whole timeout block: set CWA_API_CADDY_CACHE_BACKEND_TIMEOUT instead (default 30s)
" ;;
    esac
  done <<EOF
${CADDY_CACHE_EXTRA_CONFIG:-}
EOF
  # Souin ignores a duration it can't parse, and falls back to its own 10s.
  if [ -n "$timeout" ] && ! printf '%s\n' "$timeout" | grep -Eq '^([0-9]+(\.[0-9]+)?(ns|us|ms|s|m|h))+$'; then
    bad="${bad}  CWA_API_CADDY_CACHE_BACKEND_TIMEOUT is '$timeout', not a Go duration such as 30s or 1m
"
  fi
  if [ -n "$bad" ]; then
    echo "The Souin cache settings would be ignored or replaced:" >&2
    printf '%s' "$bad" >&2
    case "$bad" in
      *CWA_API_CADDY_CACHE_STORAGE*|*"'timeout'"*) echo "CADDY_CACHE_EXTRA_CONFIG is for other Souin directives only; delete it if it only restated these." >&2 ;;
    esac
    return 1
  fi
}

# The hostnames this deploy serves: DOMAIN, plus KUBE_INGRESS_ALIAS_DOMAINS on the
# stable track (the only one that gets them), space-separated.
site_hosts() {
  local hosts="$DOMAIN"
  if [ "${1:-stable}" = "stable" ]; then
    hosts="$hosts $(generate_alias_tls_yaml stable | sed 's/^ *- *//' | tr '\n' ' ')"
  fi
  echo $hosts
}

# Defaults a CI variable still overrides. CWA_CI_CLUSTER_ISSUER is defaulted in
# setup.sh (letsencrypt-staging): production certificates are opt-in.
apply_site_defaults() {
  local track="${1:-stable}" hosts alt="" origins="" host escaped
  hosts=$(site_hosts "$track")
  for host in $hosts; do
    escaped=$(printf '%s' "$host" | sed 's/[.]/\\./g')
    alt="${alt:+$alt|}$escaped"
    origins="${origins:+$origins }https://$host"
  done
  CWA_CI_INGRESS_ENABLED="${CWA_CI_INGRESS_ENABLED:-true}"
  CORS_ALLOW_ORIGIN="${CORS_ALLOW_ORIGIN:-^https://(?:$alt)\$}"
  TRUSTED_HOSTS="${TRUSTED_HOSTS:-^(?:$alt|localhost)\$}"
  MERCURE_CORS_ORIGIN="${MERCURE_CORS_ORIGIN:-$origins}"
  # An external database (no in-cluster PostgreSQL) is reached over the network,
  # so it needs TLS; the in-cluster chart's PostgreSQL has none.
  if [ "${CWA_CI_POSTGRES_ENABLED:-true}" = "false" ]; then
    DATABASE_SSL_MODE="${DATABASE_SSL_MODE:-require}"
  fi
}

# CWA_ENVIRONMENT / NUXT_PUBLIC_CWA_ENVIRONMENT, from the track (staging's GitLab
# job runs as environment: production). A CWA_ENVIRONMENT CI variable overrides it.
cwa_environment_name() {
  local name
  case "${1:-stable}" in
    stable) name="production" ;;
    *) name="$1" ;;
  esac
  name="${CWA_ENVIRONMENT:-$name}"
  case "$name" in
    ''|*[!A-Za-z0-9._-]*)
      echo "CWA_ENVIRONMENT must be letters, digits, '.', '_' or '-', not '$name'." >&2
      return 1
      ;;
  esac
  printf '%s' "$name"
}

# Names the chart sets with explicit `env:` entries, which would beat envFrom.
# Keep in sync with cwa.phpEnv, deployment.yaml and pwa-deployment.yaml.
# NUXT_PUBLIC_CWA_API_URL (deprecated) would put the internal API URL in pages.
SITE_ENV_RESERVED_API="
  ADMIN_EMAIL ADMIN_PASSWORD ADMIN_USERNAME APP_DEBUG APP_ENV APP_SECRET APP_UPSTREAM
  BROWSER_SERVER_NAME CACHE_URL CADDY_CACHE_CDN_CONFIG CADDY_CACHE_EXTRA_CONFIG
  CORS_ALLOW_ORIGIN CWA_ENVIRONMENT DATABASE_BACKUP_GCLOUD_JSON DATABASE_CA_CERT DATABASE_CLIENT_CERT
  DATABASE_CLIENT_KEY DATABASE_SSL_MODE DATABASE_URL FRANKENPHP_CONFIG FRANKENPHP_MEMORY_LIMIT
  FRANKENPHP_WORKER_NUM GCLOUD_BUCKET
  GCLOUD_JSON GCLOUD_PATH_PREFIX GCLOUD_PUBLIC_URL GOMEMLIMIT JWT_PASSPHRASE JWT_PUBLIC_KEY JWT_SECRET_KEY
  MAILER_DSN MAILER_EMAIL MERCURE_CORS_ORIGIN MERCURE_EXTRA_DIRECTIVES
  MERCURE_HUB_UPSTREAM MERCURE_JWT_SECRET MERCURE_PUBLIC_URL MERCURE_PUBLISHER_JWT_ALG
  MERCURE_PUBLISHER_JWT_KEY MERCURE_SUBSCRIBER_JWT_ALG MERCURE_SUBSCRIBER_JWT_KEY
  MERCURE_URL RESET_DATABASE SERVER_NAME SKIP_MIGRATIONS TRUSTED_HOSTS TRUSTED_PROXIES
"
SITE_ENV_RESERVED_PWA="
  NUXT_CWA_API_URL NUXT_PUBLIC_CWA_API_URL NUXT_PUBLIC_CWA_API_URL_BROWSER NUXT_SITE_URL
  NUXT_PUBLIC_CWA_ENVIRONMENT
"

# Site settings (#125): NUXT_PUBLIC_* to the PWA's ConfigMap, other NUXT_* to its Secret, CWA_API_<NAME> to the API's
# Secret as <NAME>. Prints a base64 values file; values are never printed. Fails on a reserved or unusable name.
site_env_values() {
  local environment="$1" names name target kind key value isset b64
  local pwa="" pwa_secret="" api_secret="" bad="" summary=""
  names=$(env | sed -n -e 's/^\(NUXT_[A-Za-z0-9_]*\)=.*/\1/p' -e 's/^\(CWA_API_[A-Za-z0-9_]*\)=.*/\1/p' | sort -u)
  for name in $names; do
    case "$name" in
      NUXT_PUBLIC_*) target=pwa; kind=config; key="$name" ;;
      NUXT_*) target=pwa; kind=secret; key="$name" ;;
      CWA_API_*) target=api; kind=secret; key="${name#CWA_API_}" ;;
      *) continue ;;
    esac
    eval "isset=\${$name+x}"
    [ -n "$isset" ] || continue
    eval "value=\${$name}"
    case "$key" in
      ''|[0-9]*|NUXT_|NUXT_PUBLIC_)
        bad="${bad}  $name: '$key' is not a usable variable name
"
        continue
        ;;
    esac
    if site_env_reserved "$target" "$key"; then
      case "$key" in
        # The chart writes these from the plain CI variables of the same name (#170).
        CADDY_CACHE_CDN_CONFIG|CADDY_CACHE_EXTRA_CONFIG)
          bad="${bad}  $name: $key is reserved on the $target container: set the CI variable $key instead
" ;;
        *)
          bad="${bad}  $name: $key is reserved on the $target container: the chart or its image sets it (use its own CI variable, if it has one, or delete this one)
" ;;
      esac
      continue
    fi
    # Empty would replace a Caddyfile/Symfony default; Nuxt applies empty on purpose.
    if [ "$target" = api ] && [ -z "$value" ]; then
      summary="${summary}  api: $key left unset, $name is empty
"
      continue
    fi
    b64=$(printf '%s' "$value" | base64 | tr -d '\n')
    case "$target:$kind" in
      pwa:config) pwa="${pwa}    \"$key\": \"$b64\"
" ;;
      pwa:secret) pwa_secret="${pwa_secret}    \"$key\": \"$b64\"
" ;;
      api:secret) api_secret="${api_secret}    \"$key\": \"$b64\"
" ;;
    esac
    summary="${summary}  $target $kind $key (from $name)
"
  done

  if [ -n "$bad" ]; then
    echo "❌ Site environment variables (NUXT_*, CWA_API_*) that can't be passed through:" >&2
    printf '%s' "$bad" >&2
    return 1
  fi
  echo "Environment name: $environment" >&2
  if [ -n "$summary" ]; then
    echo "Site environment variables:" >&2
    printf '%s' "$summary" >&2
  else
    echo "Site environment variables: none" >&2
  fi

  printf 'cwaEnvironment: "%s"\nsiteEnv:\n' "$environment"
  site_env_block pwa "$pwa"
  site_env_block pwaSecret "$pwa_secret"
  site_env_block apiSecret "$api_secret"
}

site_env_reserved() {
  local list
  # project.sh adds the names its own chart values set: SITE_ENV_RESERVED_API_EXTRA / _PWA_EXTRA (#133).
  if [ "$1" = api ]; then
    list="$SITE_ENV_RESERVED_API ${SITE_ENV_RESERVED_API_EXTRA:-}"
  else
    list="$SITE_ENV_RESERVED_PWA ${SITE_ENV_RESERVED_PWA_EXTRA:-}"
  fi
  # Space-padded, so only whole names match.
  # shellcheck disable=SC2086,SC2116
  list=" $(echo $list) "
  case "$list" in
    *" $2 "*) return 0 ;;
  esac
  return 1
}

site_env_block() {
  if [ -n "$2" ]; then
    printf '  %s:\n%s' "$1" "$2"
  else
    printf '  %s: {}\n' "$1"
  fi
}

# A YAML single-quoted scalar.
yaml_squote() {
  printf "'%s'" "$(printf '%s' "$1" | sed "s/'/''/g")"
}

# postgresql.auth (templates/postgresql.yaml and secrets.yaml's
# database-url both read it), with only the values that are set.
postgres_auth_yaml() {
  local lines=""
  if [ -n "$POSTGRES_USER" ]; then
    lines="${lines}    username: $(yaml_squote "$POSTGRES_USER")
"
  fi
  if [ -n "$POSTGRES_PASSWORD" ]; then
    lines="${lines}    password: $(yaml_squote "$POSTGRES_PASSWORD")
"
  fi
  if [ -n "$POSTGRES_DB" ]; then
    lines="${lines}    database: $(yaml_squote "$POSTGRES_DB")
"
  fi
  if [ -n "$lines" ]; then
    printf '  auth:\n%s' "$lines"
  fi
}

# postgresql.persistence, with only the values that are set.
postgres_persistence_yaml() {
  local lines=""
  if [ -n "$CWA_CI_POSTGRES_PERSISTENCE" ]; then
    lines="${lines}    enabled: ${CWA_CI_POSTGRES_PERSISTENCE}
"
  fi
  if [ -n "$CWA_CI_POSTGRES_PERSISTENCE_SIZE" ]; then
    lines="${lines}    size: $(yaml_squote "$CWA_CI_POSTGRES_PERSISTENCE_SIZE")
"
  fi
  if [ -n "$CWA_CI_POSTGRES_STORAGE_CLASS" ]; then
    lines="${lines}    storageClass: $(yaml_squote "$CWA_CI_POSTGRES_STORAGE_CLASS")
"
  fi
  if [ -n "$lines" ]; then
    printf '  persistence:\n%s' "$lines"
  fi
}

# A StatefulSet's volumeClaimTemplates can't change, so stop before helm when the
# persistence settings differ from the live one, saying what to run.
check_postgres_persistence() {
  local name="$1" want="${CWA_CI_POSTGRES_PERSISTENCE:-}" size="${CWA_CI_POSTGRES_PERSISTENCE_SIZE:-}"
  local class="${CWA_CI_POSTGRES_STORAGE_CLASS:-}" out sts live_size live_class pvc fix
  case "$want" in
    ''|true|false) ;;
    *)
      echo "CWA_CI_POSTGRES_PERSISTENCE must be true or false, not '$want'." >&2
      return 1
      ;;
  esac
  if [ "${CWA_CI_POSTGRES_ENABLED:-true}" = "false" ] || [ -z "$want$size$class" ]; then
    return 0
  fi
  # "-" means no storage class (templates/postgresql.yaml).
  if [ "$class" = "-" ]; then class=""; fi
  if ! out=$(kubectl get statefulset -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/instance=$name,app.kubernetes.io/name=postgresql,app.kubernetes.io/component=primary" \
    -o jsonpath='{range .items[*]}{.metadata.name}{" "}{range .spec.volumeClaimTemplates[?(@.metadata.name=="data")]}{.spec.resources.requests.storage}{" "}{.spec.storageClassName}{end}{"\n"}{end}' 2>&1); then
    echo "Warning: can't read the PostgreSQL StatefulSet, so the persistence check is skipped: $out" >&2
    return 0
  fi
  # No StatefulSet yet: a first deploy can have any volume.
  [ -n "$out" ] || return 0
  read -r sts live_size live_class <<EOF
$out
EOF
  pvc="data-$sts-0"
  fix="kubectl delete statefulset $sts -n $KUBE_NAMESPACE --cascade=orphan"
  if [ "$want" = "true" ] && [ -z "$live_size" ]; then
    echo "CWA_CI_POSTGRES_PERSISTENCE=true, but the live in-cluster PostgreSQL ($sts) has no volume, and helm can't add one to a StatefulSet." >&2
    echo "Its data lives only in the pod and is lost when the pod is replaced: pg_dump it first if you need it. Then run" >&2
    echo "  $fix" >&2
    echo "and deploy again. The new pod starts with an empty volume (load fixtures or restore the dump)." >&2
    return 1
  fi
  if [ "$want" = "false" ] && [ -n "$live_size" ]; then
    echo "CWA_CI_POSTGRES_PERSISTENCE=false, but the live in-cluster PostgreSQL ($sts) has a volume, and helm can't remove it from a StatefulSet." >&2
    echo "To stop using it, run" >&2
    echo "  $fix" >&2
    echo "and deploy again. The new pod starts empty; the volume ($pvc) and its data stay until you run kubectl delete pvc $pvc -n $KUBE_NAMESPACE." >&2
    return 1
  fi
  [ -n "$live_size" ] || return 0
  if [ -n "$size" ] && [ "$size" != "$live_size" ]; then
    echo "CWA_CI_POSTGRES_PERSISTENCE_SIZE=$size, but the live in-cluster PostgreSQL ($sts) was created with $live_size, and helm can't change it." >&2
    echo "Set it back to $live_size, or run" >&2
    echo "  $fix" >&2
    echo "and deploy again: the volume ($pvc) and its data are kept, still at $live_size. To grow it (if the storage class allows expansion):" >&2
    echo "  kubectl patch pvc $pvc -n $KUBE_NAMESPACE -p '{\"spec\":{\"resources\":{\"requests\":{\"storage\":\"$size\"}}}}'" >&2
    return 1
  fi
  if [ -n "$CWA_CI_POSTGRES_STORAGE_CLASS" ] && [ "$class" != "$live_class" ]; then
    echo "CWA_CI_POSTGRES_STORAGE_CLASS=$CWA_CI_POSTGRES_STORAGE_CLASS, but the live in-cluster PostgreSQL ($sts) uses '$live_class', and helm can't change it." >&2
    echo "Set it back, or move to a new volume: pg_dump the data, then run" >&2
    echo "  $fix" >&2
    echo "  kubectl delete pvc $pvc -n $KUBE_NAMESPACE   # deletes the data" >&2
    echo "and deploy again, then restore the dump." >&2
    return 1
  fi
}

# Stops a deploy that would start another PostgreSQL major on a live volume (or empty a database without one): the
# new major can't read the old one's data, so the database would stay down.
check_postgres_major() {
  local name="$1" tag="${CWA_CI_POSTGRES_IMAGE_TAG:-18-alpine}" out live volumes live_tag live_major major
  [ "${CWA_CI_POSTGRES_ENABLED:-true}" != "false" ] || return 0
  if ! out=$(kubectl get statefulset "$name-postgresql" -n "$KUBE_NAMESPACE" --ignore-not-found \
    -o jsonpath='{.spec.template.spec.containers[?(@.name=="postgresql")].image}{" "}{.spec.volumeClaimTemplates[*].metadata.name}' 2>&1); then
    echo "Warning: can't read the PostgreSQL StatefulSet, so its major version isn't checked: $out" >&2
    return 0
  fi
  live=${out%% *}
  volumes=${out#* }
  live_tag=${live%%@*}
  live_tag=${live_tag##*:}
  live_major=${live_tag%%[!0-9]*}
  major=${tag%%[!0-9]*}
  if [ -z "$live_major" ] || [ -z "$major" ] || [ "$live_major" = "$major" ]; then return 0; fi
  echo "❌ CWA_CI_POSTGRES_IMAGE_TAG is PostgreSQL $major, but the live in-cluster database ($name-postgresql) runs $live_major." >&2
  if [ -n "$volumes" ]; then
    echo "PostgreSQL $major can't read $live_major's data, so the database wouldn't start. Nothing was deployed." >&2
  else
    echo "It has no volume, so the new pod would start empty. Nothing was deployed." >&2
  fi
  echo "Set CWA_CI_POSTGRES_IMAGE_TAG back to a $live_major tag. To move to $major, pg_dump the data and check the dump first, then run" >&2
  echo "  kubectl delete statefulset $name-postgresql -n $KUBE_NAMESPACE" >&2
  [ -z "$volumes" ] || echo "  kubectl delete pvc data-$name-postgresql-0 -n $KUBE_NAMESPACE   # deletes the data" >&2
  echo "and deploy again, then restore the dump." >&2
  return 1
}

# A Mi/Gi quantity in MiB; nothing for any other form.
memory_mib() {
  local n="${1%[MG]i}"
  case "$n" in '' | *[!0-9]*) return 0 ;; esac
  case "$1" in
    *Gi) echo $(( n * 1024 )) ;;
    *Mi) echo "$n" ;;
  esac
}

# Fails when php's worst case leaves Go under 64Mi of the API's memory limit (#136): the same sum as cwa.php.goMemLimit.
check_php_memory_budget() {
  local limit workers worker imagine reserved headroom php go
  limit=$(memory_mib "${CWA_CI_API_MEMORY_LIMIT:-1Gi}")
  workers="${CWA_CI_API_WORKERS:-4}"
  worker=$(memory_mib "${CWA_CI_API_PHP_MEMORY_LIMIT:-128Mi}")
  imagine=$(memory_mib "${CWA_CI_API_IMAGINE_MEMORY_LIMIT:-320Mi}")
  reserved=$(memory_mib "${CWA_CI_API_RESERVED_MEMORY:-160Mi}")
  case "$workers" in
    '' | *[!0-9]* | 0)
      echo "CWA_CI_API_WORKERS must be a positive whole number, got '$workers'." >&2
      return 1
      ;;
  esac
  if [ -z "$worker" ] || [ -z "$imagine" ] || [ -z "$reserved" ]; then
    echo "CWA_CI_API_PHP_MEMORY_LIMIT, CWA_CI_API_IMAGINE_MEMORY_LIMIT and CWA_CI_API_RESERVED_MEMORY must be Mi or Gi quantities, like 128Mi." >&2
    return 1
  fi
  if [ -z "$limit" ]; then
    echo "Not checking the php memory budget: CWA_CI_API_MEMORY_LIMIT (${CWA_CI_API_MEMORY_LIMIT}) isn't Mi or Gi, so GOMEMLIMIT is left unset unless CWA_CI_API_GOMEMLIMIT sets it." >&2
    return 0
  fi
  headroom=$(( imagine > worker ? imagine - worker : 0 ))
  php=$(( workers * worker + headroom + reserved ))
  go=$(( limit - php ))
  if [ "$go" -lt 64 ]; then
    echo "The php memory budget doesn't fit the API's ${limit}Mi memory limit (CWA_CI_API_MEMORY_LIMIT):" >&2
    echo "  ${workers} workers x ${worker}Mi + ${headroom}Mi imagine headroom + ${reserved}Mi reserved = ${php}Mi, leaving Go ${go}Mi (at least 64Mi)." >&2
    echo "Lower CWA_CI_API_WORKERS, CWA_CI_API_PHP_MEMORY_LIMIT or CWA_CI_API_IMAGINE_MEMORY_LIMIT (with the bundle's imagine.memory_limit), or raise CWA_CI_API_MEMORY_LIMIT." >&2
    return 1
  fi
  echo "php memory budget: ${workers} x ${worker}Mi + ${headroom}Mi imagine + ${reserved}Mi reserved = ${php}Mi of ${limit}Mi; Go gets ${go}Mi."
}

# Scaled mode (#85): several API pods sharing this release's Redis as the cache. One switch per track, off unless
# "true": CWA_CI_API_SCALED_PRODUCTION (stable), _STAGING, _CANARY, _REVIEW. Per-track names, because the staging
# job runs under GitLab's production environment.
api_scaled() {
  local value
  case "${1-stable}" in
    stable) value="${CWA_CI_API_SCALED_PRODUCTION:-}" ;;
    staging) value="${CWA_CI_API_SCALED_STAGING:-}" ;;
    canary) value="${CWA_CI_API_SCALED_CANARY:-}" ;;
    *) value="${CWA_CI_API_SCALED_REVIEW:-}" ;;
  esac
  [ "$value" = "true" ]
}

api_scaled_track_name() {
  case "${1-stable}" in
    stable) echo PRODUCTION ;;
    staging) echo STAGING ;;
    canary) echo CANARY ;;
    *) echo REVIEW ;;
  esac
}

# Scaled mode's Redis watch CronJob (#85): on unless CWA_CI_API_REDIS_WATCH is "false". Prints the chart's value.
api_redis_watch_enabled() {
  if [ "${CWA_CI_API_REDIS_WATCH:-}" = "false" ]; then echo false; else echo true; fi
}

# Sets API_AUTOSCALE_MIN, API_AUTOSCALE_MAX, API_REDIS_MEMORY_MIB, PWA_AUTOSCALE_MIN and PWA_AUTOSCALE_MAX for the chart.
# Fails before the cluster is touched on more than one API or Nuxt pod without scaled mode (a second API pod's cache is
# never purged; Nuxt pods share live co-editing's texts only through scaled mode's Redis), or a setting scaled mode can't use.
check_api_scaling() {
  local track="${1-stable}" bad="" count="${CWA_CI_API_REPLICA_COUNT:-1}" memory="${CWA_CI_API_REDIS_MEMORY:-256Mi}"
  local pwa_count="${CWA_CI_PWA_REPLICA_COUNT:-1}" pwa_min_default=1 pwa_max_default=1
  if api_scaled "$track"; then
    # Production keeps two Nuxt pods; a canary runs beside it, so one is enough (#124).
    case "$track" in
      stable) pwa_min_default=2; pwa_max_default=6 ;;
      canary) pwa_max_default=6 ;;
      *) pwa_max_default=2 ;;
    esac
  fi
  PWA_AUTOSCALE_MIN="${CWA_CI_PWA_AUTOSCALE_MIN:-$pwa_min_default}"
  PWA_AUTOSCALE_MAX="${CWA_CI_PWA_AUTOSCALE_MAX:-$pwa_max_default}"
  if api_scaled "$track"; then
    API_AUTOSCALE_MIN="${CWA_CI_API_AUTOSCALE_MIN:-2}"
    API_AUTOSCALE_MAX="${CWA_CI_API_AUTOSCALE_MAX:-3}"
    API_REDIS_MEMORY_MIB=$(memory_mib "$memory")
    [ -n "$API_REDIS_MEMORY_MIB" ] || bad="${bad}  CWA_CI_API_REDIS_MEMORY is '$memory'; use Mi or Gi, such as 256Mi
"
    [ "${CWA_CI_API_AUTOSCALE:-true}" = "true" ] || bad="${bad}  CWA_CI_API_AUTOSCALE is '${CWA_CI_API_AUTOSCALE}': scaled mode runs the API under its autoscaler
"
    [ "${CWA_CI_RESET_DATABASE:-false}" != "true" ] || bad="${bad}  CWA_CI_RESET_DATABASE=true would drop the schema each time an API pod starts
"
    [ -z "${CWA_API_CADDY_CACHE_STORAGE:-}" ] || bad="${bad}  CWA_API_CADDY_CACHE_STORAGE is set: in scaled mode the store is this release's Redis
"
    case "${CWA_CI_API_WARM_SURGE:-0}${CWA_CI_API_WARM_CONCURRENCY:-2}" in
      *[!0-9]*) bad="${bad}  CWA_CI_API_WARM_SURGE and CWA_CI_API_WARM_CONCURRENCY must be whole numbers
" ;;
    esac
    case "${CWA_CI_API_WARM_CONCURRENCY:-2}" in
      *[!0]*) ;;
      *) bad="${bad}  CWA_CI_API_WARM_CONCURRENCY is requests per API pod during the warm: at least 1
" ;;
    esac
  else
    API_AUTOSCALE_MIN="${CWA_CI_API_AUTOSCALE_MIN:-1}"
    API_AUTOSCALE_MAX="${CWA_CI_API_AUTOSCALE_MAX:-1}"
    API_REDIS_MEMORY_MIB=256
    case "${CWA_API_CADDY_CACHE_STORAGE:-}" in
      *redis*) bad="${bad}  CWA_API_CADDY_CACHE_STORAGE names redis: use scaled mode, which runs and configures one
" ;;
    esac
  fi
  case "$API_AUTOSCALE_MIN$API_AUTOSCALE_MAX$count" in
    *[!0-9]*) bad="${bad}  CWA_CI_API_AUTOSCALE_MIN, _MAX and CWA_CI_API_REPLICA_COUNT must be whole numbers
" ;;
    *)
      if ! api_scaled "$track"; then
        # As the chart: min and max count with the autoscaler, replicaCount without it (#184); an odd value checks both.
        if [ "${CWA_CI_API_AUTOSCALE:-true}" != "false" ] && { [ "$API_AUTOSCALE_MIN" -gt 1 ] || [ "$API_AUTOSCALE_MAX" -gt 1 ]; }; then
          bad="${bad}  more than one API pod (autoscaler min $API_AUTOSCALE_MIN, max $API_AUTOSCALE_MAX) needs scaled mode: set CWA_CI_API_SCALED_$(api_scaled_track_name "$track")=true
"
        fi
        if [ "${CWA_CI_API_AUTOSCALE:-true}" != "true" ] && [ "$count" -gt 1 ]; then
          bad="${bad}  more than one API pod (CWA_CI_API_REPLICA_COUNT $count, autoscaler off) needs scaled mode: set CWA_CI_API_SCALED_$(api_scaled_track_name "$track")=true
"
        fi
      elif [ "$API_AUTOSCALE_MIN" -lt 1 ] || [ "$API_AUTOSCALE_MIN" -gt "$API_AUTOSCALE_MAX" ]; then
        bad="${bad}  the API autoscaler's min ($API_AUTOSCALE_MIN) must be at least 1 and no more than its max ($API_AUTOSCALE_MAX)
"
      fi
      ;;
  esac
  case "$PWA_AUTOSCALE_MIN$PWA_AUTOSCALE_MAX$pwa_count" in
    *[!0-9]*) bad="${bad}  CWA_CI_PWA_AUTOSCALE_MIN, _MAX and CWA_CI_PWA_REPLICA_COUNT must be whole numbers
" ;;
    *)
      if ! api_scaled "$track"; then
        if [ "${CWA_CI_PWA_AUTOSCALE:-true}" != "false" ] && { [ "$PWA_AUTOSCALE_MIN" -gt 1 ] || [ "$PWA_AUTOSCALE_MAX" -gt 1 ]; }; then
          bad="${bad}  more than one Nuxt pod (autoscaler min $PWA_AUTOSCALE_MIN, max $PWA_AUTOSCALE_MAX) needs scaled mode for live co-editing's shared Redis: set CWA_CI_API_SCALED_$(api_scaled_track_name "$track")=true
"
        fi
        if [ "${CWA_CI_PWA_AUTOSCALE:-true}" != "true" ] && [ "$pwa_count" -gt 1 ]; then
          bad="${bad}  more than one Nuxt pod (CWA_CI_PWA_REPLICA_COUNT $pwa_count, autoscaler off) needs scaled mode for live co-editing's shared Redis: set CWA_CI_API_SCALED_$(api_scaled_track_name "$track")=true
"
        fi
      elif [ "$PWA_AUTOSCALE_MIN" -lt 1 ] || [ "$PWA_AUTOSCALE_MIN" -gt "$PWA_AUTOSCALE_MAX" ]; then
        bad="${bad}  the Nuxt autoscaler's min ($PWA_AUTOSCALE_MIN) must be at least 1 and no more than its max ($PWA_AUTOSCALE_MAX)
"
      fi
      ;;
  esac
  if [ -n "$bad" ]; then
    echo "The scaling settings can't be deployed:" >&2
    printf '%s' "$bad" >&2
    return 1
  fi
  if api_scaled "$track"; then
    echo "Scaled mode: ${API_AUTOSCALE_MIN} to ${API_AUTOSCALE_MAX} API pods and ${PWA_AUTOSCALE_MIN} to ${PWA_AUTOSCALE_MAX} Nuxt pods sharing this release's Redis (${API_REDIS_MEMORY_MIB}Mi)."
    api_database_connections
  fi
}

# Scaled mode's database connections (#193): peak API pods x workers + 5 for Jobs and console commands, against the
# in-cluster PostgreSQL's 100 max_connections (97 usable). On stdout, so callers that silence check_api_scaling skip it.
api_database_connections() {
  local workers="${CWA_CI_API_WORKERS:-4}" pods surge_pods need
  # The chart's rollingUpdate maxSurge (2) above the maximum, or the warm surge's minimum, whichever is higher.
  pods=$((API_AUTOSCALE_MAX + 2))
  surge_pods=$((API_AUTOSCALE_MIN + ${CWA_CI_API_WARM_SURGE:-0}))
  [ "$surge_pods" -le "$pods" ] || pods="$surge_pods"
  case "$workers" in ''|*[!0-9]*) return 0 ;; esac
  need=$((pods * workers + 5))
  if [ "${CWA_CI_POSTGRES_ENABLED:-true}" = "false" ]; then
    echo "Database connections: up to ${need} (${pods} API pods x ${workers} workers + 5); check the external database's max_connections allows that, plus every other track or app using it."
  elif [ "$need" -gt 97 ]; then
    echo "WARNING: up to ${need} database connections (${pods} API pods x ${workers} workers + 5), more than the in-cluster PostgreSQL's 97 (max_connections 100, 3 reserved). Lower CWA_CI_API_AUTOSCALE_MAX, CWA_CI_API_WARM_SURGE or CWA_CI_API_WORKERS, or raise max_connections."
    [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=Database connections::up to ${need} connections, more than the in-cluster PostgreSQL's 97"
  else
    echo "Database connections: up to ${need} (${pods} API pods x ${workers} workers + 5) of the in-cluster PostgreSQL's 97."
  fi
  return 0
}

# A review app stores under <GCLOUD_PATH_PREFIX>review/<slug>/, never in another app's path of a shared bucket (#166).
# Tidies GCLOUD_PATH_PREFIX exactly as php's PathPrefixEnvVarProcessor::normalise; bin/test/storage-prefix-parity.sh checks it (#168).
gcloud_path_prefix() {
  local prefix="${GCLOUD_PATH_PREFIX-}" ws rest segment
  ws=" $(printf '\t\r\v')
"
  while :; do case "$prefix" in ["$ws"]*) prefix="${prefix#?}" ;; *) break ;; esac; done
  while :; do case "$prefix" in *["$ws"]) prefix="${prefix%?}" ;; *) break ;; esac; done
  prefix=$(printf '%s.' "$prefix" | tr -s '/'); prefix="${prefix%.}"
  prefix="${prefix#/}"; prefix="${prefix%/}"
  rest="$prefix/"
  while [ -n "$prefix" ] && [ -n "$rest" ]; do
    segment="${rest%%/*}"; rest="${rest#*/}"
    case "$segment" in
      .|..)
        echo "A storage path prefix cannot contain \"$segment\": \"${GCLOUD_PATH_PREFIX-}\" (GCLOUD_PATH_PREFIX)." >&2
        return 1 ;;
    esac
  done
  if [ -n "$prefix" ]; then prefix="$prefix/"; fi
  # review/ is where review apps store, and its lifecycle rule would delete a project's uploads there (#168).
  case "/$prefix" in
    */review/*)
      echo "GCLOUD_PATH_PREFIX can't contain a 'review' segment: review apps store under <GCLOUD_PATH_PREFIX>review/<slug>/ (#168)." >&2
      return 1 ;;
  esac
  if [ "${1-stable}" = "review" ]; then
    if [ -z "$CI_ENVIRONMENT_SLUG" ]; then
      echo "A review app needs CI_ENVIRONMENT_SLUG for its storage path prefix (#166)." >&2
      return 1
    fi
    # The slug already starts with review- on GitLab and GitHub; don't say it twice (#173).
    prefix="${prefix}review/${CI_ENVIRONMENT_SLUG#review-}/"
  fi
  printf '%s' "$prefix"
}

# A deploy still goes ahead on the public admin/admin login, but says so loudly (#203).
admin_password_warning() {
  echo "" >&2
  echo "##################################################################" >&2
  echo "WARNING: the super-admin login on ${DOMAIN:-this site} is admin/admin." >&2
  echo "ADMIN_PASSWORD is $1, so anyone can sign in as super admin, and every" >&2
  echo "fixture load resets the admin password to it. Set ADMIN_PASSWORD to a" >&2
  echo "long random value (a masked CI variable or secret), then deploy." >&2
  echo "##################################################################" >&2
  [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=Public admin password::the super-admin login is admin/admin; set ADMIN_PASSWORD"
  return 0
}

# Warns when ADMIN_PASSWORD is set to admin on purpose (#203); unset, deploy_secrets keeps or generates one.
check_admin_password() {
  [ "${ADMIN_PASSWORD:-}" = admin ] && admin_password_warning "'admin'"
  return 0
}

deploy() {
	local track="${1-stable}" environment_name site_env_yaml
	local pwa_cpu_request_default pwa_memory_request_default api_cpu_request_default
	local api_memory_request_default orphan_scan_default gcloud_prefix
	check_cdn_config || return 1
	check_cache_config || return 1
	check_admin_password
	check_cdn_purge
	apply_site_defaults "$track"
	# Before anything changes in the cluster, so a bad name stops the deploy cold.
	environment_name=$(cwa_environment_name "$track") || return 1
	site_env_yaml=$(site_env_values "$environment_name") || return 1
	check_php_memory_budget || return 1
	check_api_scaling "$track" || return 1
	gcloud_prefix=$(gcloud_path_prefix "$track") || return 1
	name="$RELEASE"
	if [[ "$track" != "stable" ]]; then
		name="$name-$track"
	fi

	echo "Installing/upgrading release '${name}' on namespace '${KUBE_NAMESPACE}' and host '${DOMAIN}' (${CI_ENVIRONMENT_URL})"
	if patch_run; then echo "Patch run: ${CWA_CI_PATCH_REASON:-no reason given}"; fi

  if [[ -n "$CWA_CI_HELM_UNINSTALL" ]]; then
  	delete ${track}
  fi

  check_postgres_persistence "$name" || return 1
  check_postgres_major "$name" || return 1
  service_images "$name" "$track"
  deploy_secrets "$name" || return 1
  # Scaled mode's Redis password: a CI variable, else the deployed one, else a new one, so pods keep their cache.
  if api_scaled "$track" && [ -z "${REDIS_PASSWORD:-}" ]; then
    REDIS_PASSWORD=$(deployed_value "$(cwa_fullname "$name")" redis-password)
    [ -n "${REDIS_PASSWORD}" ] || { echo "Generate REDIS_PASSWORD..."; REDIS_PASSWORD="$(rand_str)"; }
  fi
  # Again, now that deploy_secrets has set NUXT_APP_SECRET; the first run already reported.
  site_env_yaml=$(site_env_values "$environment_name" 2>/dev/null) || return 1
  # Resolve the builds first (the database Jobs run this php image); no tag moves until the deploy succeeded (#164).
  pin_images "$track" || return 1
  # A track on production's database never migrates it, and waits while migrations are pending (#180).
  DEPLOY_SKIPPED=false DATABASE_SHARED_WITH_PRODUCTION=false
  rm -f "$DEPLOY_SKIPPED_FILE"
  if [ "$track" = "review" ]; then review_database_check || return 1; fi
  if database_shared_with_production "$track"; then
    DATABASE_SHARED_WITH_PRODUCTION=true
    shared_database_guard "$track" || return 1
    [ "$DEPLOY_SKIPPED" = "false" ] || return 0
  else
    # Pending migrations' backup, migrate Job and maintenance window (#180).
    database_guard "$track" || return 1
  fi
  ensure_tls_certificate "$track" "$name" "$(tls_secret_name "$track" "$name")" || return 1

  DATABASE_CA_CERT_B64=$(echo "$DATABASE_CA_CERT" | base64 | tr -d '\n')
  DATABASE_CLIENT_CERT_B64=$(echo "$DATABASE_CLIENT_CERT" | base64 | tr -d '\n')
  DATABASE_CLIENT_KEY_B64=$(echo "$DATABASE_CLIENT_KEY" | base64 | tr -d '\n')
  # Empty when unset, so the chart passes nothing and the Caddyfile's default
  # (`strategy hard`) applies. `echo "" | base64` gave "Cg==", a newline, which
  # replaced that default with an empty cdn block.
  CADDY_CACHE_CDN_CONFIG_B64=""
  if [ -n "${CADDY_CACHE_CDN_CONFIG:-}" ]; then
    CADDY_CACHE_CDN_CONFIG_B64=$(printf '%s\n' "$CADDY_CACHE_CDN_CONFIG" | base64 | tr -d '\n')
  fi
  # Empty when unset, like the CDN config: the Caddyfile picks the store (#170).
  CADDY_CACHE_EXTRA_CONFIG_B64=""
  if [ -n "${CADDY_CACHE_EXTRA_CONFIG:-}" ]; then
    CADDY_CACHE_EXTRA_CONFIG_B64=$(printf '%s\n' "$CADDY_CACHE_EXTRA_CONFIG" | base64 | tr -d '\n')
  fi
  gcloud_credentials || return 1
  GCLOUD_JSON="${GCLOUD_JSON:-"{}"}"
  GCLOUD_JSON_B64=$(echo "$GCLOUD_JSON" | base64 | tr -d '\n')
  NUXT_PUBLIC_CWA_API_URL_BROWSER="https://${DOMAIN}/_api"
  NUXT_SITE_URL="https://${DOMAIN}"

  # Per-track sizing defaults (requests only; limits are the same on every track). A CI variable still wins.
  case "$track" in
    stable|canary)
      pwa_cpu_request_default="100m"
      pwa_memory_request_default="160Mi"
      api_cpu_request_default="100m"
      api_memory_request_default="350Mi"
      ;;
    *)
      pwa_cpu_request_default="100m"
      pwa_memory_request_default="128Mi"
      api_cpu_request_default="100m"
      api_memory_request_default="256Mi"
      ;;
  esac

  # The daily orphan scan runs on production only (#101): staging and canary can
  # share production's database, so their scans would send the same alert again.
  case "$track" in
    stable) orphan_scan_default="true" ;;
    *) orphan_scan_default="false" ;;
  esac

  cat >values.tmp.yaml <<EOF
imagePullSecrets:
  - name: ${GITLAB_PULL_SECRET_NAME:-"~"}
pwa:
  image:
    repository: ${APP_REPOSITORY}
    # <tag>@<digest> from promote_images (#164): never a moving tag, so restarts can't change the build.
    tag: ${APP_IMAGE_TAG}
    pullPolicy: IfNotPresent
  # Left null so the chart's in-cluster default applies. Setting it to the public
  # URL sends every server-side render out to the load balancer and back in over
  # TLS for each API call it makes. Only the browser needs the public URL.
  apiUrl: ~
  apiUrlBrowser: ${NUXT_PUBLIC_CWA_API_URL_BROWSER}
  siteUrl: ${NUXT_SITE_URL}
  replicaCount: ${CWA_CI_PWA_REPLICA_COUNT:-"1"}
  autoscaling:
    enabled: ${CWA_CI_PWA_AUTOSCALE:-"true"}
    minReplicas: ${PWA_AUTOSCALE_MIN}
    maxReplicas: ${PWA_AUTOSCALE_MAX}
    targetCPUUtilizationPercentage: ${CWA_CI_PWA_AUTOSCALE_CPU_PERCENT:-"175"}
    targetMemoryUtilizationPercentage: ${CWA_CI_PWA_AUTOSCALE_MEMORY_PERCENT:-"~"}
  resources:
    limits:
      cpu: ${CWA_CI_PWA_CPU_LIMIT:-"1000m"}
      memory: ${CWA_CI_PWA_MEMORY_LIMIT:-"1Gi"}
    requests:
      cpu: ${CWA_CI_PWA_CPU_REQUEST:-$pwa_cpu_request_default}
      memory: ${CWA_CI_PWA_MEMORY_REQUEST:-$pwa_memory_request_default}
php:
  image:
    repository: ${PHP_REPOSITORY}
    tag: ${PHP_IMAGE_TAG}
    pullPolicy: IfNotPresent
  admin:
    username: ${ADMIN_USERNAME:-"admin"}
    password: $(yaml_squote "${ADMIN_PASSWORD}")
    email: ${ADMIN_EMAIL:-"admin@example.com"}
  gcloud:
    jsonKey: ${GCLOUD_JSON_B64:-"my-dummy-very-long-json-key-placeholder-value"}
    serviceAccount: "${CWA_CI_GCLOUD_SERVICE_ACCOUNT:-}"
    bucket: ${GCLOUD_BUCKET:-"no-gcloud-bucket"}
    publicUrl: "${GCLOUD_PUBLIC_URL:-}"
    pathPrefix: "${gcloud_prefix}"
  resources:
    limits:
      memory: ${CWA_CI_API_MEMORY_LIMIT:-"1Gi"}
    requests:
      cpu: ${CWA_CI_API_CPU_REQUEST:-$api_cpu_request_default}
      memory: ${CWA_CI_API_MEMORY_REQUEST:-$api_memory_request_default}
  # The php memory budget (#136, helm/cwa/values.yaml), checked by check_php_memory_budget.
  workers: ${CWA_CI_API_WORKERS:-4}
  memoryLimit: ${CWA_CI_API_PHP_MEMORY_LIMIT:-"128Mi"}
  imagineMemoryLimit: ${CWA_CI_API_IMAGINE_MEMORY_LIMIT:-"320Mi"}
  reservedMemory: ${CWA_CI_API_RESERVED_MEMORY:-"160Mi"}
  # Empty: what the budget leaves Go.
  goMemLimit: "${CWA_CI_API_GOMEMLIMIT:-}"
  warmHttpCacheMaxTime: $(api_warm_max_time "$track")
  corsAllowOrigin: ${CORS_ALLOW_ORIGIN:-"~"}
  trustedHosts: ${TRUSTED_HOSTS:-"~"}
  resetDatabase: "${CWA_CI_RESET_DATABASE:-false}"
  skipMigrations: ${DATABASE_SHARED_WITH_PRODUCTION}
  mailer:
    dsn: ${MAILER_DSN:-"~"}
    email: ${MAILER_EMAIL:-"~"}
  jwt:
    passphrase: "${JWT_PASSPHRASE:-"~"}"
  databaseSSL:
    ca: "${DATABASE_CA_CERT_B64}"
    key: "${DATABASE_CLIENT_KEY_B64}"
    cert: "${DATABASE_CLIENT_CERT_B64}"
    mode: "${DATABASE_SSL_MODE:-"prefer"}"
  caddy:
    cdnConfig: "${CADDY_CACHE_CDN_CONFIG_B64}"
    extraConfig: "${CADDY_CACHE_EXTRA_CONFIG_B64}"
    # The other php settings are CWA_API_* site settings.
mercure:
  corsOrigin: '${MERCURE_CORS_ORIGIN:-"*"}'
  publicUrl: https://${MERCURE_SUBSCRIBE_DOMAIN}/.well-known/mercure
  jwtKey:
    subscriber:
      algorithm: ${MERCURE_SUBSCRIBER_JWT_ALG:-"HS256"}
    publisher:
      algorithm: ${MERCURE_PUBLISHER_JWT_ALG:-"HS256"}
ingress:
  enabled: ${CWA_CI_INGRESS_ENABLED:-"false"}
  annotations:
    "spec.ingressClassName": nginx
    "cert-manager.io/cluster-issuer": ${CWA_CI_CLUSTER_ISSUER:-"~"}
    "nginx.ingress.kubernetes.io/connection-proxy-header": "keep-alive"
    "nginx.ingress.kubernetes.io/proxy-buffering": "on"
    "nginx.ingress.kubernetes.io/proxy-buffers-number": "4"
    "nginx.ingress.kubernetes.io/proxy-buffer-size": "256k"
    "nginx.ingress.kubernetes.io/proxy-body-size": "30m"
    "nginx.ingress.kubernetes.io/proxy-max-temp-file-size": "1024m"
    "nginx.ingress.kubernetes.io/from-to-www-redirect": "${CWA_CI_WWW_REDIRECT:-false}"
    "nginx.ingress.kubernetes.io/server-alias": "${KUBE_INGRESS_ALIAS_DOMAINS}"
$(ingress_rate_limit_annotations)
  hosts:
    - host: ${DOMAIN:-"~"}
      paths:
        - path: '/'
          pathType: ImplementationSpecific
  tls:
    - secretName: ${TLS_SECRET_NAME}
      hosts:
        - ${DOMAIN:-"~"}
$(generate_alias_tls_yaml "$track")
postgresql:
  image:
    tag: ${CWA_CI_POSTGRES_IMAGE_TAG:-"18-alpine"}
    digest: "${POSTGRES_IMAGE_DIGEST}"
  url: ${DATABASE_URL:-"~"}
  enabled: ${CWA_CI_POSTGRES_ENABLED:-"true"}
$(postgres_auth_yaml)
$(postgres_persistence_yaml)
replicaCount: ${CWA_CI_API_REPLICA_COUNT:-"1"}
# No timestamp: pods roll on a new image digest or a config/secret checksum, not on every deploy.
podAnnotations:
  app.gitlab.com/app: "${CI_PROJECT_PATH_SLUG}"
  app.gitlab.com/env: "${CI_ENVIRONMENT_SLUG}"
# API (php) tier only - the PWA has its own block above. The default max is 1
# because Souin's cache store and Mercure's bolt transport are both pod-local,
# so a second pod would serve and purge a cache the first pod never sees. See
# the autoscaling comment in helm/cwa/values.yaml.
autoscaling:
  enabled: ${CWA_CI_API_AUTOSCALE:-"true"}
  minReplicas: ${API_AUTOSCALE_MIN}
  maxReplicas: ${API_AUTOSCALE_MAX}
  targetCPUUtilizationPercentage: ${CWA_CI_API_AUTOSCALE_CPU_PERCENT:-"90"}
  targetMemoryUtilizationPercentage: ${CWA_CI_API_AUTOSCALE_MEMORY_PERCENT:-"90"}
scaled:
  enabled: $(api_scaled "$track" && echo true || echo false)
  redis:
$( [ -z "$REDIS_IMAGE" ] || printf '    image: %s' "$REDIS_IMAGE")
    password: "${REDIS_PASSWORD:-}"
    maxMemoryMi: ${API_REDIS_MEMORY_MIB}
  redisWatch:
    enabled: $(api_redis_watch_enabled)
    schedule: "${CWA_CI_API_REDIS_WATCH_SCHEDULE:-*/2 * * * *}"
cronjobs:
  orphanScan:
    enabled: ${CWA_CI_ORPHAN_SCAN:-$orphan_scan_default}
    schedule: "${CWA_CI_ORPHAN_SCAN_SCHEDULE:-0 3 * * *}"
    timeZone: "${CWA_CI_ORPHAN_SCAN_TIMEZONE:-Europe/London}"
  dataPurge:
    enabled: ${CWA_CI_DATA_PURGE:-$orphan_scan_default}
    schedule: "${CWA_CI_DATA_PURGE_SCHEDULE:-30 3 * * *}"
    timeZone: "${CWA_CI_DATA_PURGE_TIMEZONE:-Europe/London}"
  imageVariants:
    maxMemory: "${CWA_CI_IMAGE_VARIANTS_MAX_MEMORY:-1G}"
    resources:
      requests:
        cpu: 100m
        memory: "${CWA_CI_IMAGE_VARIANTS_MEMORY:-1536Mi}"
      limits:
        memory: "${CWA_CI_IMAGE_VARIANTS_MEMORY:-1536Mi}"
  console:
    resources:
      requests:
        cpu: 100m
        memory: "${CWA_CI_CONSOLE_MEMORY:-512Mi}"
      limits:
        memory: "${CWA_CI_CONSOLE_MEMORY:-512Mi}"
EOF

  # Holds secrets: removed after helm.
  printf '%s\n' "$site_env_yaml" > values.site-env.tmp.yaml

  # A project's chart values (project_values in bin/devops/project.sh), applied last.
  printf '{}\n' > values.project.tmp.yaml
  if command -v project_values >/dev/null 2>&1; then
    project_values "$track" > values.project.tmp.yaml || { rm -f values.site-env.tmp.yaml values.project.tmp.yaml; return 1; }
  fi

  helm upgrade --install \
    --reset-values \
    --namespace="$KUBE_NAMESPACE" \
    "$name" ./helm/cwa \
    --set php.appSecret="${APP_SECRET}" \
    --set php.jwt.secret="${JWT_SECRET_KEY}" \
    --set php.jwt.public="${JWT_PUBLIC_KEY}" \
    --set mercure.jwtKey.subscriber.key="${MERCURE_JWT_SECRET}" \
    --set mercure.jwtKey.publisher.key="${MERCURE_JWT_SECRET}" \
  	-f values.tmp.yaml \
  	-f values.site-env.tmp.yaml \
  	-f values.project.tmp.yaml || { rm -f values.site-env.tmp.yaml values.project.tmp.yaml; return 1; }
  rm -f values.site-env.tmp.yaml values.project.tmp.yaml

  if [ -n "$TLS_PREVIOUS_SECRET_NAME" ]; then
    cleanup_tls_certificates "$name" "$TLS_SECRET_NAME" "$TLS_PREVIOUS_SECRET_NAME"
  fi

  # Only a finished rollout moves the track tag (#164): a failed migration or crash-looping pod leaves the last good build tagged.
  wait_for_rollouts "$name" || return 1
  if ! promote_images "$track"; then
    echo "WARNING: the deploy succeeded, but :$(image_track_tag "$track") couldn't be copied to this build; the next deploy copies it." >&2
    [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=Track tag not copied::the registry refused the tag copy"
  fi
  return 0
}

# environment_url.txt, plus a dotenv report (SITE_ENVIRONMENT_URL) for a job's `url:`.
persist_environment_url() {
	echo "https://${DOMAIN}" > environment_url.txt
	echo "SITE_ENVIRONMENT_URL=https://${DOMAIN}" > environment_url.env
}

# A ready API pod that isn't shutting down, for commands run in the API. `kubectl exec deploy/…` can pick an old pod
# still terminating after a rollout, whose own cache a flush would empty instead of scaled mode's Redis (#85).
api_ready_pod() {
  local pod
  pod=$(kubectl get pods -n "$KUBE_NAMESPACE" -l "app.kubernetes.io/name=${3:-cwa},app.kubernetes.io/instance=$1" \
    -o go-template='{{range .items}}{{$name := .metadata.name}}{{if not .metadata.deletionTimestamp}}{{range .status.conditions}}{{if and (eq .type "Ready") (eq .status "True")}}pod/{{$name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' 2>/dev/null \
    | sed -n 1p)
  printf '%s' "${pod:-$2}"
}

# A full HTTP cache flush in a ready API pod. In scaled mode Redis is emptied directly first: Souin's /flush gives up
# silently on a Redis timeout and still answers 204, which left a site serving the previous build's pages (#233).
# Redis first, so the flush's Cloudflare purge comes after it and the edge can't refetch a stale copy.
flush_http_cache() {
  local track="$1" api_pod="$2" release_name="$3" redis_pod reply
  if api_scaled "$track"; then
    redis_pod=$(api_ready_pod "$release_name" "" cwa-redis)
    reply=""
    [ -n "$redis_pod" ] && reply=$(kubectl exec -n "$KUBE_NAMESPACE" "$redis_pod" -- \
      sh -c 'redis-cli -a "$REDIS_PASSWORD" --no-auth-warning FLUSHDB ASYNC' 2>&1)
    if [ "$reply" != "OK" ]; then
      echo "!!!! SCALED MODE: REDIS WAS NOT FLUSHED: the shared cache may still hold the previous build's responses !!!!"
      echo "Redis pod: '${redis_pod}'; reply: '${reply}'. Flush it by hand: kubectl exec -n $KUBE_NAMESPACE <redis pod> -- sh -c 'redis-cli -a \"\$REDIS_PASSWORD\" --no-auth-warning FLUSHDB ASYNC'"
      [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Redis not flushed::the scaled-mode cache flush failed; see the step log"
      kubectl exec -n "$KUBE_NAMESPACE" "$api_pod" -- php bin/console cwa:api:purge-http-cache --all
      return 1
    fi
    echo "Scaled mode: Redis flushed."
  fi
  kubectl exec -n "$KUBE_NAMESPACE" "$api_pod" -- php bin/console cwa:api:purge-http-cache --all
}

# Waits (up to 120s) until no API pod is terminating. Right after a rollout the service still sends some connections to
# the old pods while they stop, and a warm's requests on those fail (8 of 27 on preview's first surge deploy, #85).
api_wait_old_pods_gone() {
  local waited=0 old
  while [ "$waited" -lt 120 ]; do
    old=$(kubectl get pods -n "$KUBE_NAMESPACE" -l "app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$1" \
      -o go-template='{{range .items}}{{if .metadata.deletionTimestamp}}x{{end}}{{end}}' 2>/dev/null)
    [ -z "$old" ] && return 0
    sleep 3
    waited=$((waited + 3))
  done
  echo "WARNING: old API pods were still stopping after 120s; warming anyway." >&2
}

# A JSON string for one shell argument (backslashes and double quotes escaped).
json_string() {
  printf '"%s"' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"
}

# run_console_job <track> [NAME=value ...] <command> [options ...]: `bin/console <command>` in a one-off Job from the
# suspended <release>-console CronJob, never the serving API pod (#229). Prints the log; returns its exit code (124: never finished).
run_console_job() {
  local track="${1:-stable}" release_name="$RELEASE" template env="" args='"bin/console"' arg name job spec patched state="" waited=0 status
  shift
  [ "$track" = "stable" ] || release_name="$RELEASE-$track"
  template=$(kubectl get cronjob -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/name=cwa-console,app.kubernetes.io/instance=$release_name" -o name | sed -n 1p)
  if [ -z "$template" ]; then
    echo "!!!! CONSOLE JOB NOT RUN: release '$release_name' has no console CronJob (cronjobs.console.enabled): deploy with this chart first !!!!"
    return 1
  fi
  while [ "$#" -gt 0 ]; do
    case "$1" in *=*) name=${1%%=*} ;; *) break ;; esac
    case "$name" in ''|[0-9]*|*[!A-Z0-9_]*) break ;; esac
    env="$env,{\"op\":\"add\",\"path\":\"/spec/template/spec/containers/0/env/-\",\"value\":{\"name\":\"$name\",\"value\":$(json_string "${1#*=}")}}"
    shift
  done
  for arg in "$@"; do args="$args,$(json_string "$arg")"; done
  CONSOLE_JOB_RUNS=$(( ${CONSOLE_JOB_RUNS:-0} + 1 ))
  job="$(printf '%s' "$release_name" | cut -c1-36)-console-$(date +%s)-${CONSOLE_JOB_RUNS}"
  spec=$(mktemp)
  patched=$(mktemp)
  echo "Running bin/console $* in Job ${job}..."
  if ! kubectl create job -n "$KUBE_NAMESPACE" "$job" --from="cronjob/${template#*/}" --dry-run=client -o json >"$spec" \
    || ! kubectl patch --local -f "$spec" --type=json -o json \
      -p "[{\"op\":\"replace\",\"path\":\"/spec/template/spec/containers/0/args\",\"value\":[${args}]}${env}]" >"$patched" \
    || ! kubectl create -n "$KUBE_NAMESPACE" -f "$patched" >/dev/null; then
    rm -f "$spec" "$patched"
    echo "!!!! CONSOLE JOB NOT CREATED: ${job} !!!!"
    return 1
  fi
  rm -f "$spec" "$patched"
  while :; do
    state=$(kubectl get job -n "$KUBE_NAMESPACE" "$job" -o jsonpath='{.status.succeeded}{.status.failed}' 2>/dev/null || true)
    if [ -n "$state" ] || [ "$waited" -ge "${CWA_CI_CONSOLE_TIMEOUT:-1900}" ]; then break; fi
    sleep 5
    waited=$(( waited + 5 ))
  done
  kubectl logs -n "$KUBE_NAMESPACE" "job/$job" 2>&1 || true
  status=$(kubectl get pods -n "$KUBE_NAMESPACE" -l "job-name=$job" \
    -o jsonpath='{.items[0].status.containerStatuses[0].state.terminated.exitCode}' 2>/dev/null || true)
  [ -n "$status" ] || status=124
  if [ "$status" -eq 0 ]; then
    kubectl delete job -n "$KUBE_NAMESPACE" "$job" --wait=false >/dev/null 2>&1 || true
  elif [ "$status" -eq 124 ]; then
    echo "Console Job ${job} did not finish (not scheduled, or past its deadline): see kubectl describe job -n $KUBE_NAMESPACE ${job}"
  else
    echo "Console Job ${job} exited ${status} (137: its memory limit, CWA_CI_CONSOLE_MEMORY; the API pods were not affected)."
  fi
  return "$status"
}

load_fixtures() {
  local track="${1-stable}"
  local release_name="$RELEASE"
  if [[ "$track" != "stable" ]]; then
    release_name="$release_name-$track"
  fi

  local deploy
  deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$release_name" \
    -o name | sed -n 1p)

  echo "Waiting for PHP deployment to be ready..."
  kubectl rollout status "$deploy" -n "$KUBE_NAMESPACE" --timeout=600s
  local api_pod
  api_pod=$(api_ready_pod "$release_name" "$deploy")

  # CWA_CI_FIXTURES_PURGE empties every table first: review on "true" or "force", production only on "force".
  # Otherwise the load appends (#74). Staging has no fixture job: it would write to production's database.
  local append="--append"
  case "$track:${CWA_CI_FIXTURES_PURGE:-false}" in
    review:true|review:force|stable:force)
      append=""
      echo "CWA_CI_FIXTURES_PURGE=$CWA_CI_FIXTURES_PURGE: EMPTYING EVERY TABLE in $KUBE_NAMESPACE, then loading fixtures..."
      ;;
    stable:true)
      echo "CWA_CI_FIXTURES_PURGE=true is ignored for production, which needs CWA_CI_FIXTURES_PURGE=force. Appending instead."
      ;;
    *:true|*:force)
      echo "CWA_CI_FIXTURES_PURGE is only read for review apps and production. Appending instead."
      ;;
  esac
  # The pod's own ADMIN_PASSWORD, which the load writes; exit 3 means the default (#203).
  local admin_check=0
  kubectl exec -n "$KUBE_NAMESPACE" "$api_pod" \
    -- sh -c '[ -n "${ADMIN_PASSWORD:-}" ] && [ "$ADMIN_PASSWORD" != admin ] || exit 3' || admin_check=$?
  [ "$admin_check" = 3 ] && admin_password_warning "unset or 'admin' in the API pod"
  [ -n "$append" ] && echo "Loading database fixtures (append - existing content is kept)..."
  # In a Job with its own memory limit, never the serving API pod (#229). Its own end-of-load flush can't reach Souin there and only logs.
  local load=0
  run_console_job "$track" SKIP_MERCURE_PUBLISH=true doctrine:fixtures:load $append --no-interaction || load=$?
  if [ "$load" -ne 0 ]; then
    echo "!!!! FIXTURES NOT LOADED: doctrine:fixtures:load exited ${load}; the HTTP cache was not flushed !!!!"
    [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Fixtures not loaded::doctrine:fixtures:load exited ${load} - see the step log"
    return "$load"
  fi

  # The load changes data under Souin's cache, so flush all of it; one pod's flush reaches every pod in scaled mode's Redis.
  # Souin's admin API is the API pod's loopback, so this is the one command still run there (#229).
  echo "Flushing the HTTP cache in the API pod (the load's own flush can't reach Souin from its Job)..."
  flush_http_cache "$track" "$api_pod" "$release_name" || return 1
  # The flush emptied the API cache, so warm it as after a deploy's flush (#174).
  warm_api_cache_for "$track" "$api_pod" "$release_name"
}

# Drops every cached page (`cwa-html`) after a deploy, or old HTML loads /_nuxt files that now 404 (#71).
# Waits for the PWA, then the API. Runs in one ready pod; in scaled mode Redis carries its purge to every pod (#85).
purge_rendered_html() {
  local track="${1-stable}"
  if deploy_was_skipped "$track"; then echo "The $track deploy was skipped: nothing to purge."; return 0; fi
  local release_name="$RELEASE"
  if [[ "$track" != "stable" ]]; then
    release_name="$release_name-$track"
  fi

  local api_deploy pwa_deploy
  api_deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$release_name" \
    -o name | sed -n 1p)
  pwa_deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/name=cwa-pwa,app.kubernetes.io/instance=$release_name" \
    -o name | sed -n 1p)

  if [[ -z "$api_deploy" || -z "$pwa_deploy" ]]; then
    echo "Could not find both deployments for release '$release_name' (api: '${api_deploy}', pwa: '${pwa_deploy}') - rendered HTML NOT purged"
    return 1
  fi

  echo "Waiting for the PWA rollout, so no old-build pod can refill the cache..."
  kubectl rollout status "$pwa_deploy" -n "$KUBE_NAMESPACE" --timeout=600s
  local warm_time
  warm_time=$(api_warm_max_time "$track")
  if [ "$warm_time" != "0" ] && ! api_scaled "$track"; then
    echo "Waiting for the API rollout: the new pod warms /_api before it's ready (gzip then br, up to ${warm_time}s each, #160)..."
  else
    echo "Waiting for the API rollout..."
  fi
  kubectl rollout status "$api_deploy" -n "$KUBE_NAMESPACE" --timeout=600s
  api_wait_old_pods_gone "$release_name"
  local api_pod
  api_pod=$(api_ready_pod "$release_name" "$api_deploy")

  # In scaled mode Redis outlives the pods, so every deploy flushes (#85). One new pod's cache holds only this build's
  # responses: with Cloudflare (#108) only the edge needs everything purged, so the pod keeps its postStart warm (#218).
  # Staging shares CADDY_CACHE_CDN_CONFIG, so its deploys purge the zone too.
  local flush=""
  if api_scaled "$track"; then
    flush="Scaled mode: flushing the HTTP cache, which outlives the API pods in Redis..."
  else
    case "${CADDY_CACHE_CDN_CONFIG:-}" in
      *"provider cloudflare"*)
        echo "Purging rendered HTML, then everything at Cloudflare (the new API pod's cache is already this build's)..."
        if kubectl exec -n "$KUBE_NAMESPACE" "$api_pod" -- php bin/console cwa:api:purge-rendered-html \
          && kubectl exec -n "$KUBE_NAMESPACE" "$api_pod" -- php bin/console app:edge-cache:purge-everything; then
          return 0
        fi
        flush="The edge-only purge failed: flushing the HTTP cache instead, which also purges everything at Cloudflare..."
        ;;
    esac
  fi
  case "$flush" in
    ?*)
      if api_scaled "$track"; then
        check_api_scaling "$track" >/dev/null || return 1
        api_warm_surge_start "$(cwa_fullname "$release_name")" "$api_deploy"
      fi
      echo "$flush"
      # A failed Redis flush is loud but the release is live, so the job's later steps still run (as #193).
      flush_http_cache "$track" "$api_pod" "$release_name" || true
      # The flush empties the new pod's postStart warm, so a visitor's first page would miss on every /_api fetch (#175).
      if api_scaled "$track"; then
        warm_api_cache_for "$track" "$api_pod" "$release_name" "${CWA_CI_API_WARM_SURGE:-0}"
        api_warm_surge_end "$(cwa_fullname "$release_name")"
        api_check_shared_cache "$api_pod" "$(cwa_fullname "$release_name")"
      else
        warm_api_cache "$api_pod"
      fi
      ;;
    *)
      echo "Purging rendered HTML..."
      kubectl exec -n "$KUBE_NAMESPACE" "$api_pod" \
        -- php bin/console cwa:api:purge-rendered-html
      ;;
  esac
}

# Scaled mode (#193): the same API path through the service until one response is a Redis hit; otherwise each pod keeps
# its own cache and a purge leaves the others stale. Only warns: the release is live and the job's later steps must run.
api_check_shared_cache() {
  local api_pod="$1" url="http://$2/_api/_/site_config_parameters.jsonld" status="" try=0
  while [ "$try" -lt 3 ]; do
    try=$((try + 1))
    status=$(kubectl exec -n "$KUBE_NAMESPACE" "$api_pod" -- curl -sS -o /dev/null -D - --max-time 10 -H 'Accept-Encoding: gzip' "$url" 2>/dev/null \
      | tr -d '\r' | sed -n 's/^[Cc][Aa][Cc][Hh][Ee]-[Ss][Tt][Aa][Tt][Uu][Ss]: *//p' | sed -n 1p)
    case "$status" in
      *"; hit"*"detail=REDIS"*) echo "Scaled mode: the API cache is shared in Redis."; return 0 ;;
    esac
    [ "$try" -lt 3 ] && sleep 1
  done
  echo "!!!! SCALED MODE: THE API CACHE IS NOT SHARED IN REDIS !!!!"
  echo "Three requests for ${url} from ${api_pod} got no Redis hit (last Cache-Status: '${status}')."
  echo "Until it is, a purge on one API pod leaves the other pods' copies stale. Check the Redis pod (kubectl logs deploy/$2-redis) and the API pods' logs for Redis errors, then press Purge all cached data."
  [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=API cache not shared::no Redis hit through the API service after the deploy; see the step log"
  return 0
}

# Seconds each /_api warm pass may take on a track, for the postStart and post-flush warms; 0 turns both off (#217).
# Production and canary: CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME_<TRACK>, else CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME, else 60.
# Staging and review: only their own CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME_<TRACK>, else 0, since nobody visits them.
api_warm_max_time() {
  case "${1-stable}" in
    stable) echo "${CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME_PRODUCTION:-${CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME:-60}}" ;;
    canary) echo "${CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME_CANARY:-${CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME:-60}}" ;;
    staging) echo "${CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME_STAGING:-0}" ;;
    *) echo "${CWA_CI_API_WARM_HTTP_CACHE_MAX_TIME_REVIEW:-0}" ;;
  esac
}

# Warms /_api in the API pod after a full flush, as its postStart does: gzip for SSR, then br for browsers (#175).
# Each pass stops at api_warm_max_time seconds for the caller's $track (0 skips it); a failure only warns.
# In scaled mode ($2 is the API service URL) it goes through the service from console Jobs, so every API pod renders a share (#85, #229).
warm_api_cache() {
  local api_deploy="$1" base_url="${2:-http://localhost}" concurrency="${3:-2}" max_time="$(api_warm_max_time "${track:-stable}")" spread=""
  # Through a Service: a new connection per request, so kube-proxy spreads them across the pods (#196).
  [ "$base_url" = "http://localhost" ] || spread="--requests-per-connection=1"
  if [ "$max_time" = "0" ]; then
    return 0
  fi
  echo "Warming /_api through ${base_url} (gzip, then br; ${concurrency} at a time, at most ${max_time}s each)..."
  # Through the Service (scaled mode) from console Jobs, not an API pod (#229); http://localhost is only Souin inside the pod.
  if [ "$base_url" != "http://localhost" ]; then
    run_console_job "${track:-stable}" cwa:api:warm-http-cache --base-url="$base_url" --concurrency="$concurrency" ${spread} --max-time="$max_time" --no-interaction \
      || echo "WARNING: the gzip /_api warm failed; visitors' first requests render cold." >&2
    run_console_job "${track:-stable}" cwa:api:warm-http-cache --base-url="$base_url" --concurrency="$concurrency" ${spread} --accept-encoding=br --max-time="$max_time" --no-interaction \
      || echo "WARNING: the br /_api warm failed; visitors' first requests render cold." >&2
    return 0
  fi
  kubectl exec -n "$KUBE_NAMESPACE" "$api_deploy" \
    -- php bin/console cwa:api:warm-http-cache --base-url="$base_url" --concurrency="$concurrency" ${spread} --max-time="$max_time" --no-interaction \
    || echo "WARNING: the gzip /_api warm failed; visitors' first requests render cold." >&2
  kubectl exec -n "$KUBE_NAMESPACE" "$api_deploy" \
    -- php bin/console cwa:api:warm-http-cache --base-url="$base_url" --concurrency="$concurrency" ${spread} --accept-encoding=br --max-time="$max_time" --no-interaction \
    || echo "WARNING: the br /_api warm failed; visitors' first requests render cold." >&2
}

# warm_api_cache for a track: in scaled mode through the API service, CWA_CI_API_WARM_CONCURRENCY (2) requests at a
# time per pod, so the pods share the renders (#85, #195). $4 adds the warm surge's pods to the pod count.
warm_api_cache_for() {
  local track="$1" api_deploy="$2" release_name="$3" extra="${4:-0}"
  if api_scaled "$track"; then
    check_api_scaling "$track" >/dev/null || return 1
    warm_api_cache "$api_deploy" "http://$(cwa_fullname "$release_name")" \
      "$(( (API_AUTOSCALE_MIN + extra) * ${CWA_CI_API_WARM_CONCURRENCY:-2} ))"
  else
    warm_api_cache "$api_deploy"
  fi
}

# Scaled mode's warm surge (#85): CWA_CI_API_WARM_SURGE extra API pods for a deploy's flush and warm. Raises the
# HPA's minimum and waits (up to CWA_CI_API_WARM_SURGE_TIMEOUT, 300s) for the pods; the warm runs on whatever is ready.
api_warm_surge_start() {
  local hpa="$1" api_deploy="$2" surge="${CWA_CI_API_WARM_SURGE:-0}" timeout="${CWA_CI_API_WARM_SURGE_TIMEOUT:-300}" want waited=0 ready
  case "$surge" in ''|*[!0-9]*) echo "WARNING: CWA_CI_API_WARM_SURGE is '$surge', not a number; no surge." >&2; return 0 ;; esac
  [ "$surge" -gt 0 ] || return 0
  want=$((API_AUTOSCALE_MIN + surge))
  # The maximum rises with it when needed: Kubernetes refuses a minimum above the maximum.
  local max="$API_AUTOSCALE_MAX"
  [ "$want" -le "$max" ] || max="$want"
  echo "Warm surge: raising the API autoscaler's minimum to ${want} pods for the warm..."
  kubectl patch hpa "$hpa" -n "$KUBE_NAMESPACE" --type merge -p "{\"spec\":{\"minReplicas\":${want},\"maxReplicas\":${max}}}" >/dev/null \
    || { echo "WARNING: could not raise the autoscaler's minimum; warming on the pods there are." >&2; return 0; }
  while [ "$waited" -lt "$timeout" ]; do
    ready=$(kubectl get "$api_deploy" -n "$KUBE_NAMESPACE" -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
    [ "${ready:-0}" -ge "$want" ] && { echo "Warm surge: ${ready} API pods ready."; return 0; }
    sleep 5
    waited=$((waited + 5))
  done
  echo "WARNING: only ${ready:-0} of ${want} API pods were ready after ${timeout}s; warming on those." >&2
}

# Puts the autoscaler's minimum back; its scale-down window then removes the extra pods after ten minutes.
api_warm_surge_end() {
  local surge="${CWA_CI_API_WARM_SURGE:-0}"
  case "$surge" in ''|*[!0-9]*|0) return 0 ;; esac
  kubectl patch hpa "$1" -n "$KUBE_NAMESPACE" --type merge -p "{\"spec\":{\"minReplicas\":${API_AUTOSCALE_MIN},\"maxReplicas\":${API_AUTOSCALE_MAX}}}" >/dev/null \
    && echo "Warm surge: the autoscaler's minimum is back to ${API_AUTOSCALE_MIN}." \
    || echo "WARNING: could not put the autoscaler's minimum back to ${API_AUTOSCALE_MIN}; the next deploy resets it." >&2
}

# Creates every image variant not stored yet in one-off Jobs with their own memory limit, never in the serving pod (#153),
# repeating in a fresh Job while one stops at --max-memory (exit 3), then purges the HTTP cache in the API pod if any were made.
generate_image_variants() {
  local track="${1-stable}"
  local release_name="$RELEASE"
  if [[ "$track" != "stable" ]]; then
    release_name="$release_name-$track"
  fi

  local api_deploy template
  api_deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$release_name" \
    -o name | sed -n 1p)
  template=$(kubectl get cronjob -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/name=cwa-image-variants,app.kubernetes.io/instance=$release_name" \
    -o name | sed -n 1p)
  if [[ -z "$api_deploy" || -z "$template" ]]; then
    echo "!!!! IMAGE VARIANTS NOT GENERATED: release '$release_name' has no API deployment ('${api_deploy}') or image-variants CronJob ('${template}'): deploy with this chart first !!!!"
    return 1
  fi
  # The Jobs use the release's image, so wait for the API's rollout.
  kubectl rollout status "$api_deploy" -n "$KUBE_NAMESPACE" --timeout=600s

  local runs=0 max_runs="${CWA_CI_IMAGE_VARIANTS_MAX_RUNS:-50}" total=0 status=0
  local job out state generated waited
  out=$(mktemp)
  while :; do
    runs=$(( runs + 1 ))
    job="$(printf '%s' "$release_name" | cut -c1-36)-image-variants-$(date +%s)-${runs}"
    echo "Image variants run ${runs}: Job ${job}..."
    kubectl create job -n "$KUBE_NAMESPACE" "$job" --from="cronjob/${template#*/}" >/dev/null
    state="" waited=0
    while [[ -z "$state" && "$waited" -lt "${CWA_CI_IMAGE_VARIANTS_TIMEOUT:-1900}" ]]; do
      sleep 5
      waited=$(( waited + 5 ))
      state=$(kubectl get job -n "$KUBE_NAMESPACE" "$job" -o jsonpath='{.status.succeeded}{.status.failed}' 2>/dev/null || true)
    done
    kubectl logs -n "$KUBE_NAMESPACE" "job/$job" > "$out" 2>&1 || true
    # -v lists every variant; leave out the ones already stored.
    grep -v '^  stored: ' "$out" || true
    status=$(kubectl get pods -n "$KUBE_NAMESPACE" -l "job-name=$job" \
      -o jsonpath='{.items[0].status.containerStatuses[0].state.terminated.exitCode}' 2>/dev/null || true)
    [[ -z "$status" ]] && status=124
    generated=$(sed -n 's/^Generated: \([0-9][0-9]*\)$/\1/p' "$out")
    total=$(( total + ${generated:-0} ))
    if [[ "$status" -eq 0 ]]; then
      kubectl delete job -n "$KUBE_NAMESPACE" "$job" --wait=false >/dev/null 2>&1 || true
    fi
    if [[ "$status" -eq 3 && "$runs" -lt "$max_runs" ]]; then
      kubectl delete job -n "$KUBE_NAMESPACE" "$job" --wait=false >/dev/null 2>&1 || true
      continue
    fi
    break
  done
  rm -f "$out"

  echo "Generated ${total} image variants in ${runs} Job(s)."
  if [[ "$total" -gt 0 ]]; then
    echo "Purging the HTTP cache, so cached API responses list the new variants..."
    local api_pod flushed=0
    api_pod=$(api_ready_pod "$release_name" "$api_deploy")
    flush_http_cache "$track" "$api_pod" "$release_name" || flushed=1
    warm_api_cache_for "$track" "$api_pod" "$release_name"
  fi
  # The variants were fine but the scaled-mode Redis flush wasn't (flush_http_cache printed why): fail the job.
  [[ "$status" -eq 0 && "${flushed:-0}" -ne 0 ]] && return 1

  if [[ "$status" -ne 0 ]]; then
    case "$status" in
      3) echo "!!!! IMAGE VARIANTS NOT FINISHED: still missing after ${runs} Jobs (CWA_CI_IMAGE_VARIANTS_MAX_RUNS); the next deploy continues !!!!" ;;
      137) echo "!!!! IMAGE VARIANTS FAILED: the Job ran out of memory (exit 137): raise CWA_CI_IMAGE_VARIANTS_MEMORY or lower CWA_CI_IMAGE_VARIANTS_MAX_MEMORY; visitors were not affected !!!!" ;;
      124) echo "!!!! IMAGE VARIANTS FAILED: Job ${job} did not finish (not scheduled, or past its deadline); see kubectl describe job !!!!" ;;
      *) echo "!!!! IMAGE VARIANTS FAILED: imagine:generate exited ${status} (1: a variant failed, listed above; 2: an unknown --filter or --class) !!!!" ;;
    esac
    if [[ "$GITHUB_ACTIONS" == "true" ]]; then
      echo "::error title=Image variants failed::imagine:generate ended with ${status} - see the step log"
    fi
    return "$status"
  fi
}

# Image variants, then the warm, in one GitLab job so the warm doesn't wait for another runner (#160). Each keeps its switch:
#   image_variants_and_warm <track>: production on unless "false", other tracks off unless "true"; a failed half doesn't skip the other.
image_variants_and_warm() {
  local track="${1:-stable}" name variants warm status=0
  case "$track" in
    stable) name=PRODUCTION ;;
    *) name=$(printf '%s' "$track" | tr '[:lower:]' '[:upper:]') ;;
  esac
  eval "variants=\${CWA_CI_IMAGE_VARIANTS_${name}-}"
  eval "warm=\${CWA_CI_WARM_CACHE_${name}-}"
  if post_deploy_step_enabled "$track" "$variants"; then
    generate_image_variants "$track" || status=$?
  fi
  if post_deploy_step_enabled "$track" "$warm"; then
    warm_cache || status=$?
  fi
  return "$status"
}

# post_deploy_step_enabled <track> <switch>: production's post-deploy steps are on unless "false", the other tracks' off unless "true".
post_deploy_step_enabled() {
  if [ "$1" = "stable" ]; then
    [ "$2" != "false" ]
  else
    [ "$2" = "true" ]
  fi
}

# Lighthouse CI audit of a few cached pages (#87): performance_audit [base_url, default https://$DOMAIN]. Settings are the locals below.
# A missed budget returns 1; the CI jobs allow it to fail, so it never fails a live deploy.
performance_audit() {
  local base="${1:-${DOMAIN:+https://$DOMAIN}}"
  local max="${CWA_CI_PERFORMANCE_AUDIT_MAX_PAGES:-3}"
  local runs="${CWA_CI_PERFORMANCE_AUDIT_RUNS:-5}"
  local form_factors="${CWA_CI_PERFORMANCE_AUDIT_FORM_FACTORS:-mobile}"
  local config="${CWA_CI_PERFORMANCE_AUDIT_CONFIG:-bin/devops/lighthouserc.json}"
  local out="${CWA_CI_PERFORMANCE_AUDIT_OUTPUT:-performance-report}"
  local lhci="npx --yes @lhci/cli@${CWA_CI_PERFORMANCE_AUDIT_LHCI_VERSION:-0.15.1}"
  local chrome_flags="--headless=new --no-sandbox --disable-dev-shm-usage"
  # Real throttling by default: simulated scores are bimodal on shared CI runners.
  local throttling="${CWA_CI_PERFORMANCE_AUDIT_THROTTLING:-devtools}"
  local tls_opt="" status=0 ff preset page tmp

  if [ "${CWA_CI_PERFORMANCE_AUDIT_INSECURE:-}" = "true" ]; then
    tls_opt="--insecure"
    chrome_flags="$chrome_flags --ignore-certificate-errors"
  fi
  if [ -z "$base" ]; then
    echo "!!!! PERFORMANCE AUDIT FAILED: no base URL (DOMAIN is empty) !!!!"
    return 1
  fi
  case "$base" in
    http://*|https://*) ;;
    *) base="https://$base" ;;
  esac
  base="${base%/}"

  tmp=$(mktemp -d)
  if [ -n "${CWA_CI_PERFORMANCE_AUDIT_URLS:-}" ]; then
    for page in $(echo "$CWA_CI_PERFORMANCE_AUDIT_URLS" | tr ',' ' '); do
      case "$page" in
        http://*|https://*) echo "$page" ;;
        /*) echo "${base}${page}" ;;
        *) echo "${base}/${page}" ;;
      esac
    done > "$tmp/pages.txt"
  else
    if ! sitemap_pages "$base" "$tmp/all.txt" "$tls_opt" "PERFORMANCE AUDIT"; then
      rm -rf "$tmp"
      return 1
    fi
    head -n "$max" "$tmp/all.txt" > "$tmp/pages.txt"
  fi
  if [ ! -s "$tmp/pages.txt" ]; then
    echo "!!!! PERFORMANCE AUDIT FAILED: no pages to audit !!!!"
    rm -rf "$tmp"
    return 1
  fi

  echo "Auditing $(wc -l < "$tmp/pages.txt" | tr -d ' ') pages (${form_factors}, ${runs} runs each):"
  sed 's#^#  #' "$tmp/pages.txt"

  rm -rf "$out"
  mkdir -p "$out"
  for ff in $(echo "$form_factors" | tr ',' ' '); do
    case "$ff" in
      mobile) preset="" ;;
      desktop) preset="--collect.settings.preset=desktop" ;;
      *)
        echo "!!!! PERFORMANCE AUDIT: unknown form factor '$ff' (use mobile or desktop) !!!!"
        status=1
        continue
        ;;
    esac

    # One --collect.url per page. Positional parameters are the only list that
    # works in busybox ash, and this function has finished with its own.
    set --
    while read -r page; do
      set -- "$@" "--collect.url=$page"
    done < "$tmp/pages.txt"

    echo "--- ${ff}"
    rm -rf .lighthouseci
    # Every collect setting goes on the command line: any --collect.settings.* replaces lighthouserc.json's whole block.
    if ! $lhci collect --config="$config" --collect.numberOfRuns="$runs" \
        --collect.settings.chromeFlags="$chrome_flags" \
        --collect.settings.onlyCategories=performance \
        --collect.settings.throttlingMethod="$throttling" \
        $preset "$@"; then
      echo "!!!! PERFORMANCE AUDIT FAILED: Lighthouse could not collect the ${ff} results !!!!"
      status=1
      continue
    fi
    if ! $lhci assert --config="$config" > "$out/${ff}-assertions.txt" 2>&1; then
      status=1
    fi
    cat "$out/${ff}-assertions.txt"
    $lhci upload --target=filesystem --outputDir="$out/${ff}" || status=1
  done
  rm -rf "$tmp" .lighthouseci

  # Prints an aligned table for the job log and writes summary.md (Markdown) for GitHub.
  node bin/devops/lighthouse-summary.mjs "$out" "$config" || status=1
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    cat "$out/summary.md" >> "$GITHUB_STEP_SUMMARY"
  fi

  if [ "$status" -ne 0 ]; then
    echo ""
    echo "!!!! PERFORMANCE AUDIT: a budget was missed or a page could not be audited - see above !!!!"
    if [ "${GITHUB_ACTIONS:-}" = "true" ]; then
      echo "::warning title=Performance audit::A Lighthouse budget was missed or a page could not be audited - see the step summary"
    fi
    return 1
  fi
}

# --- Migrations before the rollout (#180): plan, backup, migrate Job and the opt-in maintenance window ---
# Settings (track names: PRODUCTION for stable, else the track upper-cased; staging runs under GitLab's production environment):
#   CWA_CI_MIGRATIONS_PLAN_PRODUCTION  the read-only `migrations plan production` CI job, on unless "false".
#   CWA_CI_DATABASE_BACKUP_<TRACK>     "true": pg_dump to CWA_CI_DATABASE_BACKUP_BUCKET before pending migrations.
#   Production migrates pending migrations in a one-off Job before helm; CWA_CI_MIGRATIONS_JOB_DISABLED="true" only if that Job can't run.
#   CWA_CI_MIGRATIONS_JOB_<TRACK>      "true": the same for STAGING, CANARY or REVIEW.
#   CWA_CI_MAINTENANCE_DURING_MIGRATIONS  "true" for one production pipeline only: maintenance on around the migration.
#   CWA_CI_DATABASE_BACKUP_BUCKET      the private backup bucket (bin/devops/backup-bucket.sh; set once on the group).
#   CWA_CI_DATABASE_BACKUP_GCLOUD_JSON the project's backup key, base64 on one line; never the media key.
#   CWA_CI_DATABASE_BACKUP_FOLDER      the project's folder in that bucket; default the project path slug.
#   CWA_CI_DATABASE_BACKUP_STORAGE     the dump's scratch space in the Job (emptyDir sizeLimit), default 5Gi.

database_track_name() {
  case "${1-stable}" in
    stable) echo PRODUCTION ;;
    *) printf '%s' "$1" | tr '[:lower:]' '[:upper:]' ;;
  esac
}

database_release_name() {
  if [ "${1-stable}" = "stable" ]; then printf '%s' "$RELEASE"; else printf '%s' "$RELEASE-$1"; fi
}

# database_track_switch <SETTING_PREFIX> <track>: true when CWA_CI_<SETTING_PREFIX>_<TRACK> is "true".
database_track_switch() {
  local value
  eval "value=\${CWA_CI_$1_$(database_track_name "$2")-}"
  [ "$value" = "true" ]
}

# The new php image for the database Jobs: this pipeline's build (or :$TAG's digest), never promoted here.
database_job_image() {
  local digest
  if [ -n "${PHP_IMAGE_TAG:-}" ]; then printf '%s' "$PHP_IMAGE_TAG"; return 0; fi
  digest=$(image_digest "$PHP_REPOSITORY" "${CWA_CI_PHP_IMAGE_DIGEST:-}") || return 1
  printf '%s@%s' "$TAG" "$digest"
}

# database_job <track> <task> <image tag> [helm --set ...]: renders templates/database-job.yaml from the live release's
# values with the new image, runs it and keeps its log in DATABASE_JOB_LOG. 0 done, 1 failed, 2 no release, 124 timed out.
database_job() {
  local track="$1" task="$2" tag="$3" name job values manifest state waited=0 deadline="${CWA_CI_DATABASE_JOB_TIMEOUT:-1800}"
  local poll="${CWA_CI_DATABASE_JOB_POLL:-5}"
  shift 3
  name=$(database_release_name "$track")
  job="$(printf '%s' "$name" | cut -c1-40)-db-${task}-$(date +%s)"
  values=$(mktemp)
  if ! helm get values "$name" -n "$KUBE_NAMESPACE" -o yaml > "$values" 2>"$values.err"; then
    case "$(cat "$values.err")" in
      *"not found"*) rm -f "$values" "$values.err"; return 2 ;;
    esac
    echo "❌ Could not read release '$name': $(cat "$values.err")" >&2
    rm -f "$values" "$values.err"
    return 1
  fi
  rm -f "$values.err"
  manifest=$(mktemp)
  # The values hold the release's secrets: removed straight after the render.
  if ! helm template "$name" ./helm/cwa -n "$KUBE_NAMESPACE" -f "$values" \
      --set-string php.image.tag="$tag" --set-string databaseJob.task="$task" --set-string databaseJob.name="$job" \
      --set databaseJob.activeDeadlineSeconds="$deadline" "$@" \
      --show-only templates/database-job.yaml > "$manifest"; then
    rm -f "$values" "$manifest"
    echo "❌ Could not render the database $task Job." >&2
    return 1
  fi
  rm -f "$values"
  echo "Database $task: Job $job (php $PHP_REPOSITORY:$tag)..."
  if ! kubectl create -n "$KUBE_NAMESPACE" -f "$manifest" >/dev/null; then
    rm -f "$manifest"
    echo "❌ Could not create the database $task Job." >&2
    return 1
  fi
  rm -f "$manifest"
  [ "$task" != "backup" ] || database_job_own_secret "$job"
  state=""
  while [ -z "$state" ] && [ "$waited" -le $(( deadline + 120 )) ]; do
    state=$(kubectl get job -n "$KUBE_NAMESPACE" "$job" -o jsonpath='{.status.succeeded}{.status.failed}' 2>/dev/null || true)
    [ -n "$state" ] && break
    sleep "$poll"
    waited=$(( waited + (poll > 0 ? poll : 1) ))
  done
  DATABASE_JOB_LOG=$(kubectl logs -n "$KUBE_NAMESPACE" "job/$job" --all-containers=true 2>&1 || true)
  # The backup key's Secret goes as soon as the Job is done; its owner reference covers a cancelled CI job.
  [ "$task" != "backup" ] || kubectl delete secret -n "$KUBE_NAMESPACE" "$job" --ignore-not-found >/dev/null 2>&1 || true
  printf '%s\n' "$DATABASE_JOB_LOG" | sed 's/^/  /'
  [ -n "$state" ] || { echo "❌ Job $job did not finish (not scheduled, or past its deadline): kubectl describe job $job -n $KUBE_NAMESPACE" >&2; return 124; }
  [ "$(kubectl get job -n "$KUBE_NAMESPACE" "$job" -o jsonpath='{.status.succeeded}' 2>/dev/null)" = "1" ] || return 1
}

# A marker line (NAME=value) from the last database Job's log.
database_job_marker() {
  printf '%s\n' "${DATABASE_JOB_LOG:-}" | sed -n "s/^.*$1=\([^ ]*\)\$/\1/p" | tail -1
}

# migrations_plan <track> [image tag]: the pending migrations and their SQL, read-only, with the new image. Sets
# MIGRATIONS_PENDING (empty when the release isn't deployed yet) and DATABASE_SERVER_VERSION. Pending isn't a failure.
# A backup on demand, e.g. before risky manual work (#180): the manual `database backup production` job. Runs the
# read-only plan first for the server version, as a deploy does, then the backup.
database_backup_now() {
  local track="${1-stable}" tag
  database_backup_location "$track" >/dev/null || return 1
  tag=$(database_job_image) || { echo "❌ No php image for the backup." >&2; return 1; }
  migrations_plan "$track" "$tag" || return 1
  database_backup "$track" "$tag"
}

migrations_plan() {
  local track="${1-stable}" tag="${2:-}" status=0
  MIGRATIONS_PENDING="" DATABASE_SERVER_VERSION=""
  [ -n "$tag" ] || tag=$(database_job_image) || { echo "❌ No php image for the migrations plan." >&2; return 1; }
  database_job "$track" plan "$tag" || status=$?
  case "$status" in
    0) ;;
    2) echo "Migrations plan: release '$(database_release_name "$track")' isn't deployed yet, so its first deploy creates the schema."; return 0 ;;
    *)
      echo "!!!! MIGRATIONS PLAN FAILED (exit $status): see the log above. Nothing was changed. !!!!"
      [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Migrations plan failed::see the step log"
      return 1 ;;
  esac
  MIGRATIONS_PENDING=$(database_job_marker CWA_MIGRATIONS_PENDING)
  DATABASE_SERVER_VERSION=$(database_job_marker CWA_DATABASE_SERVER_VERSION)
  case "$MIGRATIONS_PENDING" in
    ''|*[!0-9]*) echo "!!!! MIGRATIONS PLAN FAILED: the Job printed no CWA_MIGRATIONS_PENDING line. !!!!"; return 1 ;;
    0) echo "Migrations plan: the database of '$(database_release_name "$track")' is up to date; this deploy migrates nothing." ;;
    *)
      echo "Migrations plan: ${MIGRATIONS_PENDING} migration(s) pending for '$(database_release_name "$track")' (PostgreSQL ${DATABASE_SERVER_VERSION}); their SQL is above."
      [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::notice title=Migrations pending::${MIGRATIONS_PENDING} migration(s) will run on deploy"
      ;;
  esac
  # A migration writing from up()/postUp() can't run read-only: listed without SQL, and the deploy goes on (#183).
  if [ "$(database_job_marker CWA_MIGRATIONS_PLAN_INCOMPLETE)" = "1" ]; then
    echo "WARNING: a pending migration writes from up() or postUp(), so the plan shows no SQL: read the migrations listed above before deploying." >&2
    [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=Migrations plan incomplete::a pending migration writes from up() or postUp(); its SQL isn't shown"
  fi
  return 0
}

# Makes the backup Job own its key's Secret, so Kubernetes deletes the Secret with the Job if nothing else does.
database_job_own_secret() {
  local uid
  uid=$(kubectl get job -n "$KUBE_NAMESPACE" "$1" -o jsonpath='{.metadata.uid}' 2>/dev/null) || return 0
  [ -n "$uid" ] || return 0
  kubectl patch secret -n "$KUBE_NAMESPACE" "$1" --type merge \
    -p "{\"metadata\":{\"ownerReferences\":[{\"apiVersion\":\"batch/v1\",\"kind\":\"Job\",\"name\":\"$1\",\"uid\":\"$uid\"}]}}" >/dev/null 2>&1 || true
}

# This project's folder in the backup bucket: CWA_CI_DATABASE_BACKUP_FOLDER, else the project path as a slug
# (GitLab's CI_PROJECT_PATH_SLUG; GitHub's owner/repo slugged the same way). It's the folder backup-bucket.sh grants.
database_backup_folder() {
  local folder="${CWA_CI_DATABASE_BACKUP_FOLDER:-${CI_PROJECT_PATH_SLUG:-${GITHUB_REPOSITORY:-}}}"
  folder=$(printf '%s' "$folder" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | cut -c1-63)
  [ -n "$folder" ] || { echo "No backup folder: set CWA_CI_DATABASE_BACKUP_FOLDER (no CI_PROJECT_PATH_SLUG)." >&2; return 1; }
  printf '%s' "$folder"
}

# The bucket and path for track $1's backups: CWA_CI_DATABASE_BACKUP_BUCKET, under <folder>/<track>/<release>/.
database_backup_location() {
  local folder track_dir
  if [ -z "${CWA_CI_DATABASE_BACKUP_BUCKET:-}" ]; then
    echo "CWA_CI_DATABASE_BACKUP_$(database_track_name "$1")=true needs CWA_CI_DATABASE_BACKUP_BUCKET, a private bucket." >&2
    return 1
  fi
  if [ "$CWA_CI_DATABASE_BACKUP_BUCKET" = "${GCLOUD_BUCKET:-}" ]; then
    echo "CWA_CI_DATABASE_BACKUP_BUCKET can't be the media bucket (GCLOUD_BUCKET): media is public, and the orphan scan would list the dumps." >&2
    return 1
  fi
  if [ -z "${CWA_CI_DATABASE_BACKUP_GCLOUD_JSON:-}" ]; then
    echo "A database backup needs CWA_CI_DATABASE_BACKUP_GCLOUD_JSON, the backup service account's key (bin/devops/backup-bucket.sh); never the media key. A Protected variable only reaches protected branches." >&2
    return 1
  fi
  folder=$(database_backup_folder) || return 1
  track_dir="${1-stable}"
  [ "$track_dir" != "stable" ] || track_dir=production
  printf '%s %s/%s/%s/' "$CWA_CI_DATABASE_BACKUP_BUCKET" "$folder" "$track_dir" "$(database_release_name "${1-stable}")"
}

# A key JSON's client_email.
database_key_email() {
  printf '%s' "$1" | tr -d '\n' | sed -n 's/.*"client_email"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p'
}

# CWA_CI_DATABASE_BACKUP_GCLOUD_JSON as one base64 line: the key JSON base64-encoded (maskable on GitLab), or the JSON
# itself. Never printed. Fails unless it decodes to a service account key, and refuses the media key.
database_backup_key_b64() {
  local value="${CWA_CI_DATABASE_BACKUP_GCLOUD_JSON:-}" json
  case "$value" in
    '{'*) json="$value" ;;
    *) json=$(printf '%s' "$value" | tr -d ' \n\r' | base64 -d 2>/dev/null) || json="" ;;
  esac
  case "$json" in
    *'"service_account"'*'"private_key"'*|*'"private_key"'*'"service_account"'*) ;;
    *) echo "CWA_CI_DATABASE_BACKUP_GCLOUD_JSON isn't a service account key (base64 of the key JSON, or the JSON)." >&2; return 1 ;;
  esac
  if [ -n "$(database_key_email "$json")" ] && [ "$(database_key_email "$json")" = "$(database_key_email "${GCLOUD_JSON:-}")" ]; then
    echo "CWA_CI_DATABASE_BACKUP_GCLOUD_JSON is the media key (GCLOUD_JSON): backups need their own service account." >&2
    return 1
  fi
  printf '%s' "$json" | base64 | tr -d '\n'
}

# host:port/database of a PostgreSQL URL, lower-cased, without credentials or parameters (never printed).
database_identity() {
  local rest="${1#*://}" hostport
  rest="${rest%%\?*}"
  rest="${rest##*@}"
  hostport="${rest%%/*}"
  case "$hostport" in *:[0-9]*) ;; *) hostport="$hostport:5432" ;; esac
  case "$rest" in */*) rest="${rest#*/}" ;; *) rest="" ;; esac
  printf '%s/%s' "$hostport" "$rest" | tr '[:upper:]' '[:lower:]'
}

# True when staging or canary would use production's database: an external DATABASE_URL naming the same host, port and
# database as production's live Secret. Their jobs share production's release name and namespace; review is review_database_check's.
database_shared_with_production() {
  local live
  case "${1-stable}" in staging|canary) ;; *) return 1 ;; esac
  [ "${CWA_CI_POSTGRES_ENABLED:-true}" = "false" ] && [ -n "${DATABASE_URL:-}" ] || return 1
  live=$(deployed_value "$(cwa_fullname "$RELEASE")" database-url)
  [ -n "$live" ] || return 1
  [ "$(database_identity "$DATABASE_URL")" = "$(database_identity "$live")" ]
}

# Refuses a review app on production's database (#197): production is RELEASE_PRODUCTION (production) in
# KUBE_NAMESPACE_PRODUCTION (<project>-production); warns when it can't read it there.
review_database_check() {
  local release="${RELEASE_PRODUCTION:-production}" namespace live
  namespace="${KUBE_NAMESPACE_PRODUCTION:-${CI_PROJECT_NAME:+$CI_PROJECT_NAME-production}}"
  namespace="${namespace:-$KUBE_NAMESPACE}"
  [ "${CWA_CI_POSTGRES_ENABLED:-true}" = "false" ] && [ -n "${DATABASE_URL:-}" ] || return 0
  live=$(deployed_value "$(cwa_fullname "$release")" database-url "$namespace")
  if [ -z "$live" ]; then
    echo "WARNING: could not read production's database URL (release '$release' in namespace '$namespace'; set RELEASE_PRODUCTION or KUBE_NAMESPACE_PRODUCTION if they differ), so this review app's external database is unchecked. A review app must have its own database: on production's it would migrate it." >&2
    return 0
  fi
  [ "$(database_identity "$DATABASE_URL")" != "$(database_identity "$live")" ] && return 0
  echo "!!!! REVIEW APP NOT DEPLOYED: its DATABASE_URL is production's database, which a review app would migrate. Give review apps their own database (a review-scoped DATABASE_URL, or the in-cluster PostgreSQL with CWA_CI_POSTGRES_ENABLED unset). !!!!"
  [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Review app on production's database::give review apps their own database"
  return 1
}

# For a track sharing production's database (in deploy, instead of database_guard): its pods never migrate, and with
# migrations pending it isn't deployed (DEPLOY_SKIPPED=true; a canary fails instead), so production's deploy runs them
# with its plan, backup and window. 0 deploy (or skip), 1 failed.
shared_database_guard() {
  local track="$1" tag
  echo "The $track deploy uses production's database: its pods never migrate (SKIP_MIGRATIONS); production's deploy does."
  tag=$(database_job_image) || { echo "❌ No php image for the migrations plan." >&2; return 1; }
  migrations_plan stable "$tag" || return 1
  case "$MIGRATIONS_PENDING" in ''|0) return 0 ;; esac
  if [ "$track" = "canary" ]; then
    echo "!!!! CANARY NOT DEPLOYED: ${MIGRATIONS_PENDING} migration(s) pending on production's database, which a canary must not run. Deploy production instead. !!!!"
    [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Canary not deployed::migrations are pending on production's database"
    return 1
  fi
  DEPLOY_SKIPPED=true
  printf '%s\n' "$track" > "$DEPLOY_SKIPPED_FILE"
  echo "!!!! $track NOT DEPLOYED: ${MIGRATIONS_PENDING} migration(s) pending on production's database. The old $track keeps running; the production deploy migrates (plan, backup, window), then $track deploys again. !!!!"
  [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=${track} not deployed::migrations are pending on production's database; deploy production"
  return 0
}

# Written by a skipped deploy, so the job's later steps (purge_rendered_html) leave the old release alone.
DEPLOY_SKIPPED_FILE=deploy-skipped.txt

deploy_was_skipped() {
  [ -f "$DEPLOY_SKIPPED_FILE" ] && [ "$(cat "$DEPLOY_SKIPPED_FILE")" = "${1-stable}" ]
}

# pg_dump of track $1's database to its backup bucket, keeping CWA_CI_DATABASE_BACKUP_KEEP (5). Sets DATABASE_BACKUP.
database_backup() {
  local track="${1-stable}" tag="$2" location bucket directory major image label key status=0
  DATABASE_BACKUP=""
  location=$(database_backup_location "$track") || return 1
  bucket="${location%% *}" directory="${location#* }"
  major="${DATABASE_SERVER_VERSION%%[!0-9]*}"
  image="${CWA_CI_DATABASE_BACKUP_IMAGE:-postgres:${major:-18}-alpine}"
  label=$(printf '%s' "${CI_COMMIT_SHORT_SHA:-${CI_COMMIT_SHA:-deploy}}" | cut -c1-12)
  # The backup key goes to helm in a values file, never on a command line; removed straight after.
  key=$(mktemp)
  printf 'databaseJob:\n  backup:\n    gcloudJsonB64: "%s"\n' "$(database_backup_key_b64)" > "$key" \
    && grep -q 'gcloudJsonB64: "[A-Za-z0-9+/=]\{20,\}"' "$key" || { rm -f "$key"; echo "!!!! DATABASE BACKUP FAILED: no usable backup key. !!!!"; return 1; }
  database_job "$track" backup "$tag" -f "$key" \
    --set-string databaseJob.backup.image="$image" --set-string databaseJob.backup.bucket="$bucket" \
    --set-string databaseJob.backup.directory="$directory" --set-string databaseJob.backup.label="$label" \
    --set databaseJob.backup.keep="${CWA_CI_DATABASE_BACKUP_KEEP:-5}" \
    ${CWA_CI_DATABASE_BACKUP_STORAGE:+--set-string databaseJob.backup.storage="$CWA_CI_DATABASE_BACKUP_STORAGE"} || status=$?
  rm -f "$key"
  DATABASE_BACKUP=$(database_job_marker CWA_DATABASE_BACKUP)
  if [ "$status" -ne 0 ] || [ -z "$DATABASE_BACKUP" ]; then
    echo "!!!! DATABASE BACKUP FAILED (exit $status): the deploy stopped before migrating; the live site is unchanged. !!!!"
    echo "A dump bigger than CWA_CI_DATABASE_BACKUP_STORAGE (${CWA_CI_DATABASE_BACKUP_STORAGE:-5Gi}) gets the Job evicted: kubectl get events -n $KUBE_NAMESPACE."
    [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Database backup failed::the deploy stopped before migrating"
    return 1
  fi
  echo "Database backup: $DATABASE_BACKUP"
}

# In-pod sh: sets $c to the bundle command $1 under its cwa:api: name, or under the silverback:api-components: name
# a pod on a bundle from before the rename still has; maintenance runs before helm, delete-stored-files on old review apps.
BUNDLE_COMMAND_NAME='c="cwa:api:$1"; php bin/console list --raw 2>/dev/null | grep -Eq "^$c( |\$)" || c="silverback:api-components:$1"'

# Runs `cwa:api:maintenance <on|off|status>` in release $1's API pod.
maintenance_command() {
  local deploy
  deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" -l "app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$1" -o name | sed -n 1p)
  [ -n "$deploy" ] || { echo "No API deployment for release '$1'." >&2; return 1; }
  kubectl exec -n "$KUBE_NAMESPACE" "$(api_ready_pod "$1" "$deploy")" -- \
    sh -c "$BUNDLE_COMMAND_NAME"'; exec php bin/console "$c" "$2"' sh maintenance "$2"
}

# What to do while maintenance is left on; the deploy job's after_script prints it if the job fails (#180).
MAINTENANCE_NOTICE=maintenance-window.txt

write_maintenance_notice() {
  local name="$1"
  {
    echo "!!!! MAINTENANCE MODE IS ON for '$name' from a maintenance window: visitors see the maintenance page. !!!!"
    if [ -n "${DATABASE_BACKUP:-}" ]; then
      echo "The backup taken before migrating: $DATABASE_BACKUP"
      echo "A failed migration is rolled back (one transaction), so restoring is rarely needed. To restore it (replaces the database):"
      echo "  gcloud storage cp $DATABASE_BACKUP database.dump"
      if [ "${CWA_CI_POSTGRES_ENABLED:-true}" = "false" ]; then
        echo "  pg_restore --clean --if-exists --no-owner --dbname='postgresql://<user>:<password>@<host>/<database>' database.dump"
      else
        # The official image's env names (bin/test/database-job-chart.sh checks them).
        echo "  kubectl exec -i -n $KUBE_NAMESPACE $name-postgresql-0 -c postgresql -- sh -c 'PGPASSWORD=\"\$POSTGRES_PASSWORD\" pg_restore --clean --if-exists --no-owner -h 127.0.0.1 -U \"\$POSTGRES_USER\" -d \"\$POSTGRES_DB\"' < database.dump"
      fi
    fi
    echo "Fix forward and deploy again: any production deploy ends the window, with or without CWA_CI_MAINTENANCE_DURING_MIGRATIONS."
    echo "Or turn it off by hand in a Ready API pod (not one that is Terminating), then remove the window's marker:"
    echo "  kubectl get pods -n $KUBE_NAMESPACE -l app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$name"
    echo "  kubectl exec -n $KUBE_NAMESPACE <ready pod> -- php bin/console cwa:api:maintenance off"
    echo "  kubectl delete configmap -n $KUBE_NAMESPACE $(maintenance_window_marker "$name")"
  } > "$MAINTENANCE_NOTICE"
}

# A ConfigMap marking a window a deploy turned on, so any later production deploy ends it (#182). Not helm's, so
# upgrades keep it; maintenance an admin turned on has none and is left alone.
maintenance_window_marker() {
  printf '%s-maintenance-window' "$(cwa_fullname "$1")"
}

maintenance_window_marked() {
  kubectl get configmap -n "$KUBE_NAMESPACE" "$(maintenance_window_marker "$1")" >/dev/null 2>&1
}

maintenance_window_mark() {
  maintenance_window_marked "$1" && return 0
  kubectl create configmap -n "$KUBE_NAMESPACE" "$(maintenance_window_marker "$1")" \
    --from-literal=started="$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --from-literal=pipeline="${CI_PIPELINE_URL:-${GITHUB_RUN_ID:+${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-}/actions/runs/$GITHUB_RUN_ID}}" >/dev/null
}

database_guard_failed() {
  [ -f "$MAINTENANCE_NOTICE" ] && cat "$MAINTENANCE_NOTICE"
  return 1
}

# Before helm (in deploy): when migrations are pending, the opt-in maintenance window, the backup and the migrate Job.
# Production always plans (its migrate Job is on by default); other tracks only with a switch. Any failure stops the deploy; maintenance is then left on.
database_guard() {
  local track="${1-stable}" name maintenance=false backup=false migrate=false tag state status=0
  name=$(database_release_name "$track")
  rm -f "$MAINTENANCE_NOTICE"
  if [ "${CWA_CI_MAINTENANCE_DURING_MIGRATIONS:-}" = "true" ]; then
    if [ "$track" = "stable" ]; then maintenance=true; migrate=true
    else echo "CWA_CI_MAINTENANCE_DURING_MIGRATIONS is for production only: ignored for the $track deploy."; fi
  fi
  database_track_switch DATABASE_BACKUP "$track" && backup=true
  # Production always migrates in a Job, so a failing migration stops before the rollout; CWA_CI_MIGRATIONS_JOB_DISABLED is the escape hatch.
  if [ "$track" = "stable" ]; then [ "${CWA_CI_MIGRATIONS_JOB_DISABLED:-}" = "true" ] || migrate=true
  else database_track_switch MIGRATIONS_JOB "$track" && migrate=true; fi
  if [ "$backup" = "true" ]; then
    database_backup_location "$track" >/dev/null || return 1
    database_backup_key_b64 >/dev/null || return 1
  fi
  # A window an earlier deploy left on: this deploy ends it after the rollout, whatever its own switches (#182).
  if [ "$track" = "stable" ] && maintenance_window_marked "$name"; then
    echo "!!!! Maintenance mode is still on from an earlier deploy's failed window: this deploy turns it off after the rollout. !!!!"
    [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=Maintenance window left on::this deploy ends it after the rollout"
    write_maintenance_notice "$name"
  fi
  [ "$maintenance$backup$migrate" != "falsefalsefalse" ] || return 0

  tag=$(database_job_image) || { echo "❌ No php image for the database Jobs." >&2; return 1; }
  migrations_plan "$track" "$tag" || return 1
  [ -n "$MIGRATIONS_PENDING" ] || return 0

  if [ "$maintenance" = "true" ]; then
    # Already on: a retry of this window, which this deploy now finishes.
    state=$(maintenance_command "$name" status 2>&1) || {
      echo "❌ The live API can't run cwa:api:maintenance, so the window can't start: $state" >&2
      echo "   Deploy once without CWA_CI_MAINTENANCE_DURING_MIGRATIONS (or with an API image that has the command)." >&2
      return 1
    }
    if [ "$MIGRATIONS_PENDING" = "0" ]; then
      if printf '%s\n' "$state" | grep -qw on; then
        echo "Maintenance mode is still on from an earlier attempt: this deploy turns it off after the rollout."
        write_maintenance_notice "$name"
      fi
      return 0
    fi
    write_maintenance_notice "$name"
    echo "Maintenance on for '$name' while ${MIGRATIONS_PENDING} migration(s) run..."
    if [ "$backup" = "false" ]; then
      echo "WARNING: this maintenance window takes no database backup (CWA_CI_DATABASE_BACKUP_$(database_track_name "$track") isn't \"true\"): a failed migration can only be fixed forward." >&2
      [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::warning title=No backup::this maintenance window takes no database backup"
    fi
    maintenance_window_mark "$name" || {
      echo "❌ Could not create ConfigMap $(maintenance_window_marker "$name"), which lets a later deploy end a failed window; maintenance stays off." >&2
      rm -f "$MAINTENANCE_NOTICE"
      return 1
    }
    maintenance_command "$name" on || { echo "❌ Could not turn maintenance on." >&2; database_guard_failed; return 1; }
  fi
  [ "$MIGRATIONS_PENDING" != "0" ] || return 0

  if [ "$backup" = "true" ]; then
    database_backup "$track" "$tag" || { database_guard_failed; return 1; }
    [ "$maintenance" = "false" ] || write_maintenance_notice "$name"
  fi
  if [ "$migrate" = "true" ]; then
    database_job "$track" migrate "$tag" || status=$?
    if [ "$status" -ne 0 ]; then
      echo "!!!! MIGRATIONS FAILED (exit $status): the deploy stopped before the rollout; the old pods still serve. !!!!"
      [ -z "${DATABASE_BACKUP:-}" ] || echo "The backup taken before migrating: $DATABASE_BACKUP"
      [ "${GITHUB_ACTIONS:-}" = "true" ] && echo "::error title=Migrations failed::the deploy stopped before the rollout"
      database_guard_failed
      return 1
    fi
    echo "Migrations done before the rollout."
  fi
}

# After the rollout and purge_rendered_html: ends a maintenance window database_guard started. Flushes and warms the
# HTTP cache, then turns maintenance off. Nothing to do without one.
finish_maintenance_window() {
  local track="${1-stable}" name api_deploy
  [ -f "$MAINTENANCE_NOTICE" ] || return 0
  name=$(database_release_name "$track")
  api_deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" -l "app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$name" -o name | sed -n 1p)
  [ -n "$api_deploy" ] || { echo "No API deployment for release '$name'." >&2; database_guard_failed; return 1; }
  kubectl rollout status "$api_deploy" -n "$KUBE_NAMESPACE" --timeout=600s || { database_guard_failed; return 1; }
  local api_pod
  api_pod=$(api_ready_pod "$name" "$api_deploy")
  echo "Flushing the HTTP cache before maintenance ends..."
  flush_http_cache "$track" "$api_pod" "$name" || { database_guard_failed; return 1; }
  warm_api_cache_for "$track" "$api_pod" "$name"
  maintenance_command "$name" off || { echo "❌ Could not turn maintenance off." >&2; database_guard_failed; return 1; }
  rm -f "$MAINTENANCE_NOTICE"
  echo "Maintenance mode is off."
  kubectl delete configmap -n "$KUBE_NAMESPACE" "$(maintenance_window_marker "$name")" --ignore-not-found >/dev/null \
    || echo "WARNING: could not delete ConfigMap $(maintenance_window_marker "$name"): the next production deploy turns maintenance off again." >&2
}

# Runs in the pod, so the guard checks the prefix the pod really has: an app deployed before #166 has none.
DELETE_REVIEW_STORAGE="set -- delete-stored-files; $BUNDLE_COMMAND_NAME"'; exec php bin/console "$c" gcloud --all --only-if-value="$GCLOUD_PATH_PREFIX" --matching="~(^|/)review/[^/]+/\$~"'

delete_review_storage() {
  local deploy
  deploy=$(kubectl get deploy -n "$KUBE_NAMESPACE" \
    -l "app.kubernetes.io/name=cwa,app.kubernetes.io/instance=$1" -o name | sed -n 1p)
  [ -n "$deploy" ] || return 1
  kubectl exec -n "$KUBE_NAMESPACE" "$deploy" -- sh -c "$DELETE_REVIEW_STORAGE"
}

function delete() {
	track="${1-stable}"
	name="$RELEASE"

	if [[ "$track" != "stable" ]]; then
		name="$name-$track"
	fi

  # A review app's stored files go with it (#166). Needs the API pod, so before the uninstall; a failure only warns.
  if [ "$track" = "review" ]; then
    if ! delete_review_storage "$name"; then
      # Names the app's real path, e.g. site-a/review/<slug>/, so the operator checks the right lifecycle rule (#169).
      local review_path
      review_path=$(gcloud_path_prefix review 2>/dev/null) || review_path="<GCLOUD_PATH_PREFIX>review/<slug>/"
      echo "WARNING: could not delete $name's stored files under $review_path; a bucket lifecycle rule on ${review_path%/*/}/ is the backstop." >&2
    fi
  fi

  # soft fail the uninstall in case of failed permissions
	helm uninstall --namespace="$KUBE_NAMESPACE" "$name" || EXIT_CODE=$? && true
  echo ${EXIT_CODE}

  # helm leaves PVCs behind; a review app's goes with it. Other tracks keep theirs.
  if [ "$track" = "review" ]; then
    kubectl delete pvc --namespace="$KUBE_NAMESPACE" --wait=false \
      -l "app.kubernetes.io/instance=$name,app.kubernetes.io/name=postgresql" || true
    # cert-manager leaves the secret behind; the name is this app's own, never another's (#221).
    kubectl delete secret --namespace="$KUBE_NAMESPACE" --ignore-not-found "$(tls_secret_name review "$name")" || true
  fi

  # Namespaces are never deleted: CI can't recreate their role bindings (see ensure_namespace).
}
