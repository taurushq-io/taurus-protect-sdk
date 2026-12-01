#!/usr/bin/env bash
set -euo pipefail

# Script location
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Minimum Go version: the `go` line of go.mod, which is the only version constraint that
# applies to applications importing the SDK. It is a patch release on purpose (the oldest
# supported release carrying every standard-library fix the SDK reaches); `./build.sh vuln`
# is what says when it must be raised again.
MIN_GO_VERSION="$(awk '$1 == "go" { print $2; exit }' go.mod)"

# Analysers, pinned and fetched through the module proxy, so every developer runs the same
# release against .golangci.yml whatever is (or is not) installed on their machine.
GOVULNCHECK_VERSION="v1.10.0"
GOLANGCI_LINT_VERSION="v2.15.0"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions for colored output
info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# Check Go version
check_go_version() {
    if ! command -v go &> /dev/null; then
        error "Go is not installed"
    fi

    local version
    version=$(go version | grep -oE 'go[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1 | sed 's/go//')
    if [[ "$(printf '%s\n' "$MIN_GO_VERSION" "$version" | sort -V | head -n1)" != "$MIN_GO_VERSION" ]]; then
        error "Go $MIN_GO_VERSION or higher is required (found $version)"
    fi
    info "Using Go $version"
}

# Build all packages
build() {
    info "Building all packages..."
    go build ./...
    info "Build successful"
}

# Run unit tests
run_unit_tests() {
    info "Running unit tests..."
    go test -cover ./pkg/protect/...
    info "Unit tests completed"
}

# Run integration tests
run_integration_tests() {
    info "Running integration tests..."
    go test -v -timeout 15m ./test/integration/...
    info "Integration tests completed"
}

# Run a single unit test by pattern
run_single_unit_test() {
    local pattern="$1"
    if [[ -z "$pattern" ]]; then
        error "Usage: $0 unit-one <pattern>\n\nExamples:\n  $0 unit-one TestMapWallet           # Run tests matching pattern\n  $0 unit-one 'Test.*Request'         # Regex pattern\n  $0 unit-one TestConstantTime        # Specific test function"
    fi
    info "Running single unit test: $pattern"
    go test -v -run "$pattern" ./pkg/protect/...
    info "Test completed"
}

# Run a single integration test by pattern
run_single_integration_test() {
    local pattern="$1"
    if [[ -z "$pattern" ]]; then
        error "Usage: $0 integration-one <pattern>\n\nExamples:\n  $0 integration-one TestListWallets    # Run tests matching pattern\n  $0 integration-one 'Test.*Address'    # Regex pattern\n  $0 integration-one TestHealthCheck    # Specific test function"
    fi
    info "Running single integration test: $pattern"
    go test -v -timeout 15m -run "$pattern" ./test/integration/...
    info "Test completed"
}

# Run E2E tests
run_e2e_tests() {
    info "Running E2E tests..."
    go test -v -timeout 30m ./test/e2e/...
    info "E2E tests completed"
}

# Run a single E2E test by pattern
run_single_e2e_test() {
    local pattern="$1"
    if [[ -z "$pattern" ]]; then
        error "Usage: $0 e2e-one <pattern>\n\nExamples:\n  $0 e2e-one TestIntegration_MultiCurrencyE2E  # Run E2E test\n  $0 e2e-one 'Test.*E2E'                       # Regex pattern"
    fi
    info "Running single E2E test: $pattern"
    go test -v -timeout 30m -run "$pattern" ./test/e2e/...
    info "Test completed"
}

# Run a pinned Go tool with the toolchain this module selects (go.mod's release, or a newer
# local one). `go run pkg@version` would otherwise pick a toolchain from the TOOL's go.mod, and
# an analyser built with an older Go than the module's refuses it or misreads its stdlib
# (golangci-lint: "the Go language version used to build golangci-lint is lower than the
# targeted Go version").
run_tool() {
    local toolchain
    toolchain="$(go env GOVERSION)"
    GOTOOLCHAIN="$toolchain" go run "$@"
}

# Run golangci-lint against .golangci.yml. Never skipped: a missing or differently-versioned
# local binary used to turn this gate into a warning (a v1 binary cannot even read the v2
# config), so the pinned release is always used.
lint() {
    info "Running golangci-lint ${GOLANGCI_LINT_VERSION} with $(go version)..."
    run_tool "github.com/golangci/golangci-lint/v2/cmd/golangci-lint@${GOLANGCI_LINT_VERSION}" run ./...
    info "Lint completed: 0 issues"
}

# Report known vulnerabilities the SDK's code reaches, in its dependencies AND in the standard
# library of the Go release running the scan. Run from the module directory, so the go command
# switches to at least the go.mod release (GOTOOLCHAIN=auto) or refuses (GOTOOLCHAIN=local):
# the stdlib findings are those of the minimum we ship. govulncheck exits 3 when a
# vulnerability is reachable, so this fails the build; raise the `go` line in go.mod to the
# release that fixes it.
vuln() {
    info "Running govulncheck ${GOVULNCHECK_VERSION} with $(go version)..."
    run_tool "golang.org/x/vuln/cmd/govulncheck@${GOVULNCHECK_VERSION}" ./...
    info "No reachable vulnerability"
}

# Run code generation
generate() {
    info "Running code generation..."
    if [[ -x "./scripts/generate-openapi.sh" ]]; then
        ./scripts/generate-openapi.sh
    fi
    if [[ -x "./scripts/generate-proto.sh" ]]; then
        ./scripts/generate-proto.sh
    fi
    info "Code generation completed"
}

# Clean build artifacts
clean() {
    info "Cleaning..."
    go clean ./...
    info "Clean completed"
}


# Regenerates the generated method index in docs/SERVICES.md from the source, and with
# --check fails when the docs drift from the code. This repo has no CI, so build.sh is
# the only place a gate can live: the four SERVICES.md files had accumulated ~100
# documented methods that did not exist, which is worse than missing docs because a
# reader cannot tell.
docs() {
    local mode="render"
    if [ "${1:-}" = "--check" ]; then
        mode="check"
    fi
    "$(dirname "$0")/../scripts/api-surface/generate.sh" go "$mode"
}

# Show usage
usage() {
    cat << EOF
Usage: $0 [command] [args]

Commands:
    build              Build all packages
    test               Run unit tests with coverage
    unit               Run unit tests only (alias for test)
    unit-one <pattern> Run a single unit test matching pattern (regex)
    integration        Run integration tests (requires API access)
    integration-one <pattern>  Run a single integration test matching pattern (regex)
    e2e                Run E2E tests (requires API access)
    e2e-one <pattern>  Run a single E2E test matching pattern (regex)
    lint               Run golangci-lint (pinned release, .golangci.yml)
    vuln               Run govulncheck (fails on a reachable known vulnerability)
    generate           Run OpenAPI and protobuf code generation
    clean              Clean build artifacts
    all                Build and test (default)
    help               Show this help message

Environment Variables (for integration tests):
    PROTECT_INTEGRATION_TEST  Set to "true" to enable integration tests
    PROTECT_API_HOST          API host URL
    PROTECT_API_KEY           API key
    PROTECT_API_SECRET        API secret (hex-encoded)

Examples:
    $0                              # Run build and unit tests
    $0 build                        # Build only
    $0 test                         # Run unit tests
    $0 unit-one TestMapWallet       # Run single unit test
    $0 unit-one 'Test.*Request'     # Run tests matching regex
    $0 integration                  # Run integration tests
    $0 integration-one TestListWallets  # Run single integration test
    $0 e2e                              # Run E2E tests
    $0 e2e-one TestIntegration_MultiCurrencyE2E  # Run single E2E test
EOF
}

# Main
main() {
    check_go_version

    local command="${1:-all}"

    case "$command" in
        build)
            build
            ;;
        test|unit)
            build
            run_unit_tests
            ;;
        unit-one)
            build
            run_single_unit_test "${2:-}"
            ;;
        integration)
            build
            run_integration_tests
            ;;
        integration-one)
            build
            run_single_integration_test "${2:-}"
            ;;
        e2e)
            build
            run_e2e_tests
            ;;
        e2e-one)
            build
            run_single_e2e_test "${2:-}"
            ;;
        lint)
            lint
            ;;
        vuln)
            vuln
            ;;
        docs)
            docs "${2:-}"
            ;;
        generate)
            generate
            ;;
        clean)
            clean
            ;;
        all)
            build
            run_unit_tests
            ;;
        help|--help|-h)
            usage
            ;;
        *)
            error "Unknown command: $command. Use '$0 help' for usage."
            ;;
    esac
}

main "$@"
