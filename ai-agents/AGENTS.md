# Design principles for software development

When generating code, follow the design principles in this document.
The purpose of these principles is to keep the quality of the software high in the long run by generating code that is easy to test, extend and maintain.

If a change would violate a MUST policy, ask the requester for a decision before making the change.

## General software design policies

1. (MUST) Unless instructed otherwise, write all source code comments and output in English
2. First follow the idioms (conventional patterns) of the target software project. Next, follow the standard idioms of each programming language
3. Favor loosely coupled, highly cohesive modules, and make dependencies explicit and controlled. Each module has a single responsibility
4. Use the standard library of each programming language as much as possible to reduce dependence on external libraries. This reduces the work of handling vulnerabilities and backward-incompatible upgrades of external libraries
5. Clearly separate I/O logic (CLI, HTTP, file access) from business logic
6. Use interfaces (or the equivalent abstraction of the language) to make the boundaries between layers and modules clear
7. Define interfaces declaratively so that they express "what to do", not "how to do it". This lets users of an interface understand at a glance "what it can do"
8. (MUST) Do not use global state or implicit side effects
9. (MUST) Make the dependencies between classes and interfaces explicit with constructor-based dependency injection. Then the constructor alone shows which classes and interfaces a class or interface depends on
10. Organize source code into directories by responsibility (e.g. usecase, infra, cmd, domain) to make dependencies clear and achieve stability and modularity
11. (MUST) Do not write redundant comments that repeat what the source code already says. Name variables and functions so that what the code does is clear without such comments
12. (MUST) Write comments only in the following cases
    - To mark unimplemented work, such as `// TODO:`
    - When what the code does is not intuitive
    - When the implementation follows an external specification
    - When operational experience forced the approach (Why Not)
13. Keep the scope of variables as small as possible. Match the length of a variable name to the size of the scope it is used in
14. (MUST) Give every function a top-level comment that clearly states its role or purpose. Write the comment declaratively, explaining "what it achieves" rather than implementation details
15. (MUST) Unless the target software project already uses others, adopt the representative linter, formatter and testing framework of each programming language, and check them continuously in CI
16. (MUST) Validate any input given from outside

## General test design policies

1. (MUST) Write test code in BDD style: each test case defines the scenario and the expected behavior. Specifically, use a form like `If xxx given, it should yyy`
2. Define minimal interfaces for code that connects to external systems so that it can be replaced with mocks or stubs
3. (MUST) Extract test data preparation that repeats across test code into helper functions to keep tests concise
4. Prioritize tests for high-level entry functions, such as the functions called from the main function. Such tests express the command-line options and inputs that users of the software would actually use, and become easy-to-understand integration tests with wide coverage

---

## Design principles for Go

### Software design policies

1. (MUST) Functions that need a `context.Context` take it as the first argument. To make use of the context, always receive it from the caller and never create one yourself
2. (MUST) Functions return `(result, error)` or an equivalent and wrap errors properly. Returning an error without wrapping it is prohibited
3. (MUST) Prefer constructor functions (`NewXxx`) to initialize structs
4. (MUST) Use `fmt.Errorf` to wrap errors
5. (MUST) Do not use panic except in the main function or for testing. Always handle errors and leave the decision of how to deal with them to the caller
6. (MUST) Use the standard library `log/slog` for logging
7. (MUST) Use the `log/slog` log levels as follows
    - Error: a fatal problem has occurred in the application, and the operator must respond immediately when a log at this level is output
    - Warn: a problem has occurred in the application, and the log gives a hint to the cause when a bug occurs
    - Info: logs such as statistics showing that the application is running within its normal range. Take care that they do not flow in large volumes continuously
    - Debug: logs visible only when the debug flag is enabled, showing the detailed behavior of the application
8. Use a use-case-driven directory structure for the project (e.g. cmd/, infra/, usecase/)

### Test design policies

1. Define table-driven tests with <https://github.com/cweill/gotests>
2. Compare instances with <https://github.com/google/go-cmp>
3. Generate mocks with <https://github.com/uber-go/mock>. At the top of every file that defines interfaces, write `//go:generate go run go.uber.org/mock/mockgen -source=$GOFILE -destination=mock_$GOFILE -package=$GOPACKAGE`. Combine mocks with contract tests of the interfaces
4. Store large test data in the testdata folder instead of the test files, and read it from the test code

---

## Git / PR workflow

- Development is mostly personal, so once the work is done and the checks pass, go ahead with commit, push and PR creation without asking for confirmation (applies to all projects). Still ask for confirmation before destructive operations such as force push or branch deletion
