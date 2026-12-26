---
name: go-project-workflow
description: Standard Go development workflow, verification pipeline, dependency hygiene, and code quality checks for Go repositories. Use when writing, refactoring, testing, or reviewing Go code.
---

# Go Project Workflow

Follow this standard workflow when implementing features, fixing bugs, or refactoring Go code.

## Verification Pipeline

Before finishing any task or reporting completion, run the following checks in order from the module root:

1. **Format code:**
   ```bash
   gofmt -s -w .
   ```
2. **Tidy and verify module dependencies:**
   ```bash
   go mod tidy
   go mod verify
   ```
3. **Run static analysis and linters:**
   ```bash
   golangci-lint run ./...
   ```
   - Fix all reported lint issues rather than adding `//nolint` directives unless strictly justified with an inline explanation.
4. **Run unit tests with race detector enabled:**
   ```bash
   go test -race -count=1 ./...
   ```

## Implementation Rules

- **Respect existing project tooling:** If the repository defines a `Makefile` with project-specific lint or test targets, inspect and align with those targets in addition to standard Go commands.
- **No silent toolchain downloads:** Keep `GOTOOLCHAIN=local` respected; do not alter the `go` directive in `go.mod` unless explicitly requested.
- **Context propagation:** Pass `context.Context` as the first parameter (`ctx context.Context`) for all I/O, network, database, and cancellable operations; never store `context.Context` inside structs.
- **Resource cleanup:** Always close `io.Closer`, `rows`, `resp.Body`, tickers, and cancel functions, checking close errors where data integrity matters (such as writable files).
- **Deterministic tests:** Avoid `time.Sleep` for synchronization in tests; use channels, `sync.WaitGroup`, `context` deadlines, or `testing/synctest`.
