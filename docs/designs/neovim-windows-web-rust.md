# Web editing and basic Rust on native Windows

- **Author** — AC-Santiago
- **Status** — Proposed. Drafting approved on 2026-11-29. Independent design review pending.
- **Date** — 2026-11-29

## Overview

Use the existing NvChad configuration for web editing on native Windows 11 x64 from PowerShell. Keep HTML, CSS, and JavaScript/TypeScript opt-in. Develop basic Rust in the same phase as a separate opt-in deliverable, with its own acceptance in Windows. Web can ship once its checks pass. Rust can ship alongside web if the Rust checks also pass. [Approved concept brief](./neovim-windows-web-rust/concepts_brief.md) · [Previous release](https://github.com/AC-Santiago/nvim/pull/4)

## The Problem

Web profiles already work in the tested Linux configuration. On Windows, the current resolver expects native `.exe` targets for tools installed through Mason, while the pinned Mason npm path points to `.cmd` launchers. Windows lint dispatch currently admits only Ruff. Enabling the web profiles can therefore leave the user without working language servers, Prettier, or Oxlint even after provisioning succeeds. [Executable resolver](../../lua/utils/language_tools.lua#L41) · [Pinned Mason npm manager](https://github.com/mason-org/mason.nvim/blob/2a6940af80375532e5e9e7c1f2fc6319a1b7a69d/lua/mason-core/installer/managers/npm.lua#L85-L95) · [Windows lint dispatch](../../lua/configs/lint.lua#L18) · [Linux evidence](./neovim-modernization-linux-verification.md)

The existing Rust profile uses Rustaceanvim and is disabled by default on Windows. Its launcher can take the analyzer path from project settings and resolves Cargo separately during root discovery. Basic Rust support needs proof that the selected analyzer and Cargo tools are the intended ones, the client attaches to the right project, and formatting works. [Rust declaration](../../lua/configs/languages.lua#L40) · [Pinned analyzer launch](https://github.com/mrcjkb/rustaceanvim/blob/88575b98bb9937fb9983ddec5e532b67e75ce677/lua/rustaceanvim/lsp/init.lua#L231-L249) · [Pinned Cargo discovery](https://github.com/mrcjkb/rustaceanvim/blob/88575b98bb9937fb9983ddec5e532b67e75ce677/lua/rustaceanvim/cargo.lua#L10-L46)

## Goals

- **Web acceptance.** In a disposable Windows profile, open the dependency-free web fixture from a PowerShell directory with spaces. Confirm that `html`, `cssls`, and `vtsls` attach to the expected project. Follow the TypeScript call to its definition in `src/message.ts`. Check the expected Prettier output for HTML, CSS, and TypeScript with LSP formatting disabled. Save a JavaScript file with an unused declaration and verify Oxlint reports `no-unused-vars`. Remove the declaration, save, and verify that a successful second run clears the diagnostic.
- **Independent Rust acceptance.** Open a single-package Cargo fixture in a Windows path with spaces. Confirm that one Rustaceanvim-owned rust-analyzer attaches to both Rust buffers at the Cargo root and resolves a definition across files. Confirm that `rustfmt` produces the expected output with LSP fallback disabled. Run `cargo test --offline` separately to verify compilation and linking. Verify that project settings and implicitly selected workspace-local executables cannot replace the approved analyzer or Cargo commands.
- **Provisioning and recovery.** Keep language tools explicitly provisioned from the editor and document any external prerequisites. Opening and saving remain available when a tool is missing. A failure identifies the tool and a recovery step. Verify an explicit retry, then disable each profile and restart with its tools still installed. Record the commit, lockfile hash, effective tool paths and versions, LSP roots, and the failing stage when applicable.
- **Compatibility.** Keep NvChad, current profile defaults, and the Linux workflows. Repeat the existing Linux web and Rust checks using the candidate lockfile and check the earlier core language flows for regressions. [Previous verification](./neovim-modernization-linux-verification.md)

## Non-Goals

- Framework-specific web support, live preview, and web debugging.
- Windows Rust debugging, `crates.nvim` integration, Clippy on save, automatic build scripts and procedural macros, and multi-package Cargo workspaces. These features remain outside the Windows acceptance for basic Rust.

## Critical User Journeys (CUJs)

### Enable web tools in PowerShell

- **Given** a disposable profile on Windows 11 x64, a trusted Node runtime, and the web fixture in a path with spaces.
- **When** the user enables the web profiles, runs `:LanguageToolsInstall`, and opens the fixture.
- **Then** the HTML, CSS, and TypeScript servers attach at the project root. The user can jump to the imported TypeScript definition, format with Prettier, and see the Oxlint diagnostic clear after correcting and saving the JavaScript file.

### Recover one web tool

- **Given** a failed or unavailable Mason installation for an enabled tool.
- **When** the user installs the tool outside the project, configures its absolute entry path, and restarts Neovim.
- **Then** the explicit entry takes precedence for that tool and Mason continues to manage the others. Removing the entry, restarting, and rerunning `:LanguageToolsInstall` restores Mason for the affected tool.

### Enable basic Rust after native acceptance

- **Given** the supported Rustup toolchain and a single-package Cargo project in a path with spaces.
- **When** the user enables the Rust profile and opens the project in the same PowerShell environment used to run Cargo.
- **Then** one Rustaceanvim-owned analyzer attaches to both Rust files at the Cargo root, navigation opens the definition in the other file, and Conform can format with rustfmt. A missing tool still allows the user to open and save files.

## Technical Plan (Architecture)

### Shared launch rules

Keep the language registry and its opt-in flags. `:LanguageToolsInstall` remains the explicit action for Mason packages. An external tool reported by the command is prepared according to its documented prerequisites. A successful install records that a package exists. A tool is ready when Neovim can resolve the intended command, and each acceptance test verifies that it actually runs. [Language registry](../../lua/utils/language_registry.lua) · [Installer](../../lua/utils/language_install.lua)

For Node tools on Windows, pass the approved `node.exe` path, the approved absolute entry point, and the tool's existing arguments as separate arguments. Use the same resolved command for readiness and launch. Preserve roots, working directories, formatter options, and explicit native executable overrides. Canonicalize paths before testing containment, and recheck against the active workspace just before launch. If an implicit match is inside the workspace, report the path and stop. Leave the existing Linux and native `.exe` routes available. [Current resolver](../../lua/utils/language_tools.lua#L93) · [Neovim LSP command interface](https://neovim.io/doc/user/lsp.html#vim.lsp.ClientConfig)

```text
Enabled profiles and explicit provisioning
                    |
            Resolve and check paths
                    |
       +------------+---------------------+
       |                                  |
 Windows web                         Windows Rust
 Mason package or explicit entry     Approved Rust toolchain
 Trusted Node executable                  |
       |                                  |
 Neovim LSP, Conform, Oxlint          Rustaceanvim and Conform
```

### Windows web provisioning and recovery

Mason is the default source for HTML, CSS, VTSLS, Prettier, and Oxlint. Users can select an external installation for an individual tool from their own Neovim configuration. Mason continues to provision the other enabled tools. Both sources feed the same direct launch path. [Language declarations](../../lua/configs/languages.lua#L64) · [Current installation path](../../lua/utils/language_install.lua#L12)

1. **Explicit external entry.** Install the affected npm tool in a trusted location outside the project. Set its absolute entry point in the user's Neovim configuration. An existing absolute native executable override remains available where the tool provides a native binary. Select one explicit override per tool and apply it to all enabled uses of that tool, such as Prettier across web profiles. A valid override takes precedence over Mason, and `:LanguageToolsInstall` skips installing that tool. A missing, invalid, or conflicting override reports the configured path and leaves the tool unavailable until the user repairs or removes the override. Restart Neovim after changing the configuration.
2. **Mason by default.** Without an explicit override, `:LanguageToolsInstall` manages the package. Verify the installed receipt belongs to the expected Mason package and links the expected command. Resolve that command's `bin` entry from the expected npm package's installed manifest. Require the canonical entry to stay inside that package directory. Mason's `.cmd` link identifies the installed command. Launch the checked entry directly through the trusted `node.exe`.
3. **Recovery.** If Mason cannot install the package or resolve its expected entry, report the failed stage and offer repair or the explicit external path. To return to Mason, remove the override, restart Neovim, and run `:LanguageToolsInstall`. This preserves any package already on disk.

The installed Linux test packages have `bin` entries for all five tools. Some point to JavaScript files without a `.js` suffix. Node ran the installed Prettier and Oxlint entries directly on Linux and reported versions 3.10.1 and 1.94.0. Native Windows verification must check the installed receipt and runtime for each Mason package. Also test a failed Mason resolution followed by an external override in a directory with spaces, and verify that moving one tool to the external route leaves Mason active for the others. [npm package manifest](https://docs.npmjs.com/files/package.json/) · [Pinned Mason npm manager](https://github.com/mason-org/mason.nvim/blob/2a6940af80375532e5e9e7c1f2fc6319a1b7a69d/lua/mason-core/installer/managers/npm.lua#L85-L95)

### Web consumers

- The Neovim LSP adapter uses the same selected launch arguments for `html`, `cssls`, and `vtsls`. Keep the existing server settings and root selection. A pre-launch check must cover both the executable and the tool entry point. [LSP adapter](../../lua/utils/language_lsp.lua#L38)
- Conform runs Prettier with the approved launch arguments and its existing per-filetype settings. Verify output with LSP fallback disabled so a language server cannot satisfy the formatter check. [Conform adapter](../../lua/configs/conform.lua#L26)
- Add a Windows process path for the Oxlint saved-file workflow. Pass the saved path as its own argument, keep the existing workspace and diagnostic namespace, and publish only valid results for the current file and request. A valid empty result clears the diagnostics. A spawn or parse failure keeps the last valid diagnostics and reports the failure. Keep the existing Ruff and Linux dispatch. [Lint adapter](../../lua/configs/lint.lua#L26) · [Oxlint settings](../../lua/plugins/lang/javascript/lint.lua) · [Windows Ruff runner](../../lua/plugins/lang/python/lint.lua#L38)

### Rust acceptance path

Keep Rustaceanvim as the sole analyzer owner, with Conform as the candidate rustfmt integration for Windows. Start the native proof with the Rustup x64 MSVC toolchain described in the brief. Verify the analyzer, Cargo, and formatter selected in the same PowerShell session, including the Cargo subprocesses that the analyzer starts. Disable the plugin's project-based executable override in the Windows branch. Check whether choosing the nearest `Cargo.toml` for the single-package case avoids starting Cargo during plugin root discovery. [Rust profile](../../lua/configs/languages.lua#L40) · [Rustaceanvim configuration](../../lua/plugins/lang/rust/rustaceanvim.lua#L29) · [Rustup MSVC setup](https://rust-lang.github.io/rustup/installation/windows-msvc.html)

Keep the Windows opt-in limited to the analyzer and formatter. Linux retains its Rust plugin imports, settings, and package behavior. Rust can ship after the native test confirms a single analyzer at the expected root, cross-file navigation, actual rustfmt output, a working Cargo link, and rejection of implicit workspace-local executables. Web acceptance can proceed separately. [Rust imports](../../lua/plugins/lang/rust/init.lua#L3) · [Acceptance criteria](#goals)

## Alternatives Considered

### Use only Mason for Windows web tools

Mason would give users one installation command and keep all managed tool paths in one place. A missing recipe, failed install, or incompatible package layout would leave the affected tool unavailable until Mason can be repaired. Rejected by the author because an explicit external path lets one tool recover while Mason continues to manage the others. [Selected provisioning and recovery](#windows-web-provisioning-and-recovery)

### Install all Windows web tools externally

External installation would reduce the code that validates Mason npm receipts. Every Windows user would have to install the packages outside the project, record their entry paths, and maintain those paths on upgrade. Rejected by the author as the default. External setup remains available per tool as a recovery path. [Selected provisioning and recovery](#windows-web-provisioning-and-recovery)

### Require web and Rust to pass together

One release requirement would give both workflows a shared acceptance date. A missing Rust toolchain or an unresolved Rustaceanvim launch issue could hold the release after the web checks pass. Rejected by the author in favor of independent native acceptance within the same phase. [Approved scope](./neovim-windows-web-rust/concepts_brief.md#alternatives-weighed)

### Defer all Rust work

Deferring Rust would reduce the immediate Windows verification work. The existing Linux profile and the MSVC prerequisites documented during the first phase give the project a starting point for a narrow Rust check. Rejected by the author for this phase. The independent acceptance allows the Rust deliverable to move to a follow-up if the work grows beyond basic editing, navigation, and formatting. [Approved scope](./neovim-windows-web-rust/concepts_brief.md#alternatives-weighed) · [Earlier Windows prerequisites](./neovim-modernization-linux-verification.md#preparar-msvc-para-tree-sitter)

## Detailed Implementation Plan

### Order of work

1. Use the published merge `b9120ab` as the baseline. Record the candidate commit and lockfile hash. In a disposable Windows 11 x64 profile from PowerShell, check `node --version` and `npm --version` before inspecting Mason npm receipts and package manifests. Require passing resolver and installer specs on Linux before adapting the consumers. Preserve existing defaults, Linux behavior, and the pinned plugins. [Published baseline](https://github.com/AC-Santiago/nvim/commit/b9120ab3de78fdc77e590e01d45fe1f1f102a7de)
2. Connect LSP, Prettier, and Oxlint to the validated executable and optional Node entry. Verify a clean Mason install, one external fallback, and return to Mason. Require the focused specs, native web smoke, and Linux regressions before accepting web.
3. Keep Windows Rust in a disposable prototype until the pinned Rustaceanvim exposes a supported guard that passes the native proof below. Record the guard and its call order before adding the opt-in integration. If the guard cannot enforce the checks before both client reuse and new startup, record the failing stage and defer Windows Rust. Web and Linux Rust keep their own acceptance.

### Windows web command contract

The supported mapping is fixed to the declared tool, Mason package, npm package, and command. The public wrapper must be `<profile data>/mason/bin/<command>.cmd`. Verify the receipt name and accept schema `1.0` with `links.bin[command]` or `2.0` with `links.bin[command .. '.cmd']`. Treat `1.1` and other versions as unsupported. Normalize separators in the registered package-relative link, require it to equal `node_modules/.bin/<command>.cmd`, and require its canonical target to stay inside the expected Mason package. Use the wrapper and link as metadata for this resolution.

Read the installed npm manifest from the canonical npm package directory within the expected Mason package. Check the package name and use `bin[command]` for a command map. Accept a string value only when the command matches the unscoped package name, as it does for Prettier. Require the Node entry to resolve to a readable regular file inside the expected npm package. [Mason receipt interface](https://github.com/mason-org/mason.nvim/blob/2a6940af80375532e5e9e7c1f2fc6319a1b7a69d/lua/mason-core/receipt.lua) · [npm `bin` contract](https://docs.npmjs.com/files/package.json/)

| Tool ID | Mason package | npm package | Registered command |
| --- | --- | --- | --- |
| `html` | `html-lsp` | `vscode-langservers-extracted` | `vscode-html-language-server` |
| `cssls` | `css-lsp` | `vscode-langservers-extracted` | `vscode-css-language-server` |
| `vtsls` | `vtsls` | `@vtsls/language-server` | `vtsls` |
| `prettier` | `prettier` | `prettier` | `prettier` |
| `oxlint` | `oxlint` | `oxlint` | `oxlint` |

Use `M.windows_web_entries` in `lua/configs/languages.lua` for explicit external Node entries, keyed by the five tool IDs above. Require an absolute path to a readable regular Node entry file outside the canonical workspace. Reject `.cmd`, `.bat`, and `.ps1` as entry paths. For example, set `M.windows_web_entries.prettier = [[C:/Tools/Neovim Web/node_modules/prettier/bin/prettier.cjs]]` in the user's configuration.

For those five IDs on Windows, collect explicit choices from the user map and enabled declarations before expanding them by filetype. Apply a single valid choice to every enabled use of the ID, including all Prettier uses. A Node entry mixed with a native `executable`, or different native overrides for the same ID, rejects that ID across its enabled uses and suppresses its Mason request. Preserve per-record behavior on Linux.

Keep the existing executable, reason, and status return values from `resolve` and `command`. Add an optional fourth value for the validated Node entry path. Native commands keep the fourth value absent. For the Node route, use the first effective PATH match for `node.exe` with the existing suppression of Windows current-directory search. Require a canonical, executable `.exe` outside the workspace. Report the prerequisite or rejected path and stop that route if Node is unavailable. An approved native executable launches directly. Recheck the Node and entry paths against the active workspace before launch and compare both with the paths selected before the root became known. [Current resolver](../../lua/utils/language_tools.lua#L45)

| Lookup result | Outcome |
| --- | --- |
| Explicit external entry or native override | Use the approved override. A missing, invalid, or conflicting choice reports `external` and produces no Mason request. |
| First effective tool command match | An approved native executable launches directly. A rejected candidate reports `unavailable` and stops the search. For the exact Mason wrapper, validate Node first. Missing or rejected Node reports `external`, including when the wrapper metadata is also invalid. With usable Node, bad metadata reports `unavailable` with a repair action. |
| Tool command absent | Check Node first. Missing or rejected Node reports `external`. Check local Mason installation state next. If a package directory exists or the local check fails, report `unavailable` with the relevant repair action or cause. For an absent package, check the effective npm command outside the captured workspace. Missing or rejected npm reports `external`. If all these checks pass, report `missing` and allow the Mason request. |

Use the pinned `mason-registry.is_installed(package_name)` under protected execution to check local package state even with an empty registry cache. Look up recipes with `get_package` only in the explicit installer after registry refresh. Check the same effective npm command that Mason will invoke. The npm prerequisite applies to Mason provisioning. Launching an existing validated Node entry uses Node. Only `missing` queues a Mason request. Preserve the resolver's `external` status in the command report, along with deduplication, asynchronous completion, and loaded-adapter refresh. Report a missing prerequisite with the action to restore it and rerun `:LanguageToolsInstall`. [Pinned Mason registry](https://github.com/mason-org/mason.nvim/blob/2a6940af80375532e5e9e7c1f2fc6319a1b7a69d/lua/mason-registry/init.lua#L21-L38) · [Pinned npm manager](https://github.com/mason-org/mason.nvim/blob/2a6940af80375532e5e9e7c1f2fc6319a1b7a69d/lua/mason-core/installer/managers/npm.lua#L28-L74) · [Current installer](../../lua/utils/language_install.lua#L12)

For Windows web records, capture the invoking buffer and the canonical nearest ancestor containing `package.json`, `package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `bun.lockb`, `bun.lock`, or `.git`. If no marker exists, use the named buffer's directory or the working directory for an unnamed buffer. Use that captured workspace for initial classification and post-install rechecks, even if the user switches buffers. Other records keep the existing workspace resolution. Web adapters still validate against their final roots before launching. [User command](../../lua/plugins/mason.lua#L23)

### Target files to create or modify

| File | Action | Change and rationale |
| --- | --- | --- |
| [`lua/configs/languages.lua`](../../lua/configs/languages.lua) | Modify | Add optional `M.windows_web_entries` keyed by the five Windows web IDs. Keep the native `executable` declarations and profile defaults. If Rust passes its proof, make Windows rust-analyzer and rustfmt external Rustup tools bound to the approved paths. Preserve Linux package ownership and adapter declarations. |
| [`lua/utils/language_registry.lua`](../../lua/utils/language_registry.lua) | Modify | Normalize the user map and any enabled native overrides once per Windows web ID. Copy the resulting Node entry or native choice to each enabled use and report incompatible choices. Retain package IDs for ownership and cleanup. Preserve existing Linux record behavior. |
| [`lua/utils/language_tools.lua`](../../lua/utils/language_tools.lua) | Modify | Implement the fixed package mapping and command contract above. Verify the wrapper, receipt, inner link, canonical npm package and entry, and canonical Node runtime. Validate external entries against the workspace and return the documented status. If Windows Rust passes its proof, provide the shared Rustup lookup for readiness, Rustaceanvim, and Conform. |
| [`lua/utils/language_install.lua`](../../lua/utils/language_install.lua) | Modify | Preserve explicit choices and prerequisite failures as `external` for Windows web. Queue only `missing` Mason tools, preserve grouping by package, and reuse command validation after installation. Report the relevant prerequisite, repair action, or external entry option. |
| [`lua/plugins/mason.lua`](../../lua/plugins/mason.lua) | Modify | Capture the invoking buffer's Windows web provisioning workspace for the initial decision and post-install rechecks. Preserve the existing workspace for other tools and the command's loaded-adapter refresh. |
| [`lua/utils/language_lsp.lua`](../../lua/utils/language_lsp.lua) | Modify | Include the entry override in same-ID conflict checks. For the web servers, place the optional entry after the executable and before the existing arguments. Revalidate both paths at the project check. Preserve roots, native arguments, and activation ownership. |
| [`lua/configs/conform.lua`](../../lua/configs/conform.lua) | Modify | Return the validated executable to Conform. Add the optional Node entry once at the front of a fresh argument list, preserving regular and range arguments, file placeholders, and working-directory and root rules. Keep Typstyle and native routes. If Windows Rust is accepted, use the shared canonical rustfmt path and set `lsp_format = "never"` for its normal saves. |
| [`lua/configs/lint.lua`](../../lua/configs/lint.lua) | Modify | Admit Windows Oxlint and dispatch it to the direct process path. Keep Windows Ruff and the Linux dispatcher. Use the existing events and skip Windows saved-file lint when the buffer has unsaved changes or lacks a readable filename. |
| [`lua/plugins/lang/javascript/lint.lua`](../../lua/plugins/lang/javascript/lint.lua) | Modify | Run the approved executable, optional Node entry, existing JSON arguments, and saved filename directly on Windows. Keep the Linux parser and Oxlint diagnostic namespace. On the main loop, discard obsolete replies before parsing or reporting by comparing buffer, filename, change tick, and request. Apply the result contract below before converting diagnostics. |
| [`lua/plugins/lang/rust/init.lua`](../../lua/plugins/lang/rust/init.lua) | Modify if Rust passes the proof | Import Rustaceanvim for the Windows opt-in. Keep `crates.nvim` in the existing Linux profile so basic Windows support uses only the analyzer integration. |
| [`lua/plugins/lang/rust/rustaceanvim.lua`](../../lua/plugins/lang/rust/rustaceanvim.lua) | Modify if Rust passes the proof | Use the demonstrated guard on auto-attach, manual start, and restart before reuse or startup. Use the shared analyzer and Cargo paths and the nearest canonical `Cargo.toml` to avoid the plugin's default `cargo metadata` discovery. Prevent project-based analyzer path overrides and set process-local toolchain settings. Bind retained run and test actions to the shared Cargo with `tools.cargo_override`. Keep Windows build scripts, proc macros, Clippy on save, and DAP autoload disabled. Preserve Linux settings. |
| [`tests/language_tools_spec.lua`](../../tests/language_tools_spec.lua) | Modify | Cover schema `1.0` and `2.0` keys, rejection of other schemas, both slash forms, wrapper and manifest identities, `bin` formats, containment, missing Node, rejected first matches, and native resolution. Check simultaneous Node and receipt failures and the executable and optional Node entry results. |
| [`tests/language_install_spec.lua`](../../tests/language_install_spec.lua) | Modify | Cover each status, a shared Node or native Prettier override, mixed override conflict, deduplication, failure and retry, and the completion callback. Check an empty registry cache with an absent package, an existing package directory with a missing receipt, failed local state lookup, and absent npm followed by retry. Check the public command from `src/main.ts` without `.git`, rejection of a project-local candidate, and root reuse after switching buffers. The native command test covers loaded-adapter refresh. |
| [`tests/language_lsp_spec.lua`](../../tests/language_lsp_spec.lua) | Modify | Verify the approved entry occupies its own argument for HTML, CSS, and VTSLS, with roots and flags preserved. Verify an entry changed after resolution blocks activation and Rustaceanvim retains sole LSP ownership. |
| [`tests/conform_spec.lua`](../../tests/conform_spec.lua) | Modify | Verify every enabled Prettier filetype uses the selected shared override. Check one Node entry prefix each time Conform builds an invocation, including full and range formatting with spaced and punctuated paths. Preserve conditions and native and Typstyle cases. |
| [`tests/language_lint_spec.lua`](../../tests/language_lint_spec.lua) | Modify | Cover direct Oxlint dispatch, the saved filename argument, valid findings, a valid empty array, invalid JSON, missing spans, inconsistent exit/count pairs, and obsolete callbacks. Keep the existing Ruff expectations. |
| `tests/neovim_web_smoke.lua` | Create | Generate the dependency-free web fixture below in a temporary project. Check server attachment, definition, exact Prettier output, and Oxlint results and clearing. Exit `0` on success and nonzero on failed assertions. |
| `tests/neovim_rust_smoke.lua` | Create if Rust passes the proof | Read the explicit single-package Cargo fixture directory from `NVIM_EGM_RUST_FIXTURE`. Verify the same analyzer client ID in both buffers, cross-file definition, and exact rustfmt output with `lsp_format = "never"`. Use that same directory for the separate Cargo compilation and linking check. Exit `0` on success and nonzero on failed assertions. |
| [`README.md`](../../README.md) | Modify | Link the optional Windows web flow from setup and describe Rust availability only after its native checks pass. |
| [`docs/README_LANGUAGE_SYSTEM.md`](../README_LANGUAGE_SYSTEM.md) | Modify | Document opt-in switches, Node and npm prerequisites for Mason provisioning, the named external entry map, retry, return to Mason, smoke commands, and Linux parity. If Rust qualifies, include the tested Rustup and MSVC prerequisites and the exact Cargo fixture. |
| [`lua/utils/EGM.md`](../../lua/utils/EGM.md) | Modify | Record the resolver return values, supported Node launch and override policy, and the installer behavior for shared packages and external entries. |

### Verification plan

#### Focused phase checks

On Linux, from the repository root, set `CONFORM_RTP` and `NVIM_LINT_RTP` to the candidate profile's pinned Conform and nvim-lint checkouts. Run the resolver and installer specs first and all seven before accepting web integration. These specs use POSIX fixtures and simulate Windows platform and package state where needed. Run the native receipt, executable, and profile checks separately in Windows 11 x64 PowerShell. [Existing cleanup tests](../../tests/mason_cleanup_spec.lua)

```text
nvim --headless -u NONE -i NONE -n -l tests/language_tools_spec.lua
nvim --headless -u NONE -i NONE -n -l tests/language_install_spec.lua
nvim --headless -u NONE -i NONE -n -l tests/language_lsp_spec.lua
nvim --headless -u NONE -i NONE -n -l tests/language_settings_spec.lua
nvim --headless -u NONE -i NONE -n -l tests/conform_spec.lua
nvim --headless -u NONE -i NONE -n --cmd 'lua vim.opt.runtimepath:append(vim.env.NVIM_LINT_RTP)' -l tests/language_lint_spec.lua
nvim --headless -u NONE -i NONE -n -l tests/mason_cleanup_spec.lua
```

#### Web fixture and native acceptance

Create the following dependency-free fixture before the manual test. The later headless smoke creates a fresh copy of the same inputs. Use a temporary project path containing spaces and `&`. Write fixtures and expected outputs as UTF-8 without a BOM, with LF separators and exactly one terminal LF. A literal `\n` in the table denotes one LF. Append one terminal LF where the table omits it.

| File | Input and expected result |
| --- | --- |
| `package.json` | `{"name":"neovim-web-fixture","version":"0.1.0","private":true,"type":"module"}`. |
| `package-lock.json` | `{"name":"neovim-web-fixture","version":"0.1.0","lockfileVersion":3,"packages":{"":{"name":"neovim-web-fixture","version":"0.1.0"}}}`. The lock marker fixes the expected VTSLS root. |
| `tsconfig.json` | `{"compilerOptions":{"module":"ESNext","moduleResolution":"Bundler","allowImportingTsExtensions":true,"noEmit":true,"strict":true},"include":["src/**/*.ts"]}`. |
| `index.html` | `<div   class = "card">Hi</div>\n` formats to `<div class="card">Hi</div>\n`. |
| `styles.css` | `main{color:red}` formats to `main {\n  color: red;\n}\n`. |
| `src/main.ts` | `import{greet}from "./message.ts";\nconsole.log(greet("Neovim"));\n` formats to `import { greet } from './message.ts';\nconsole.log(greet('Neovim'));\n`. The call to `greet` resolves to line 1 of `src/message.ts`. |
| `src/message.ts` | `export function greet(name: string): string { return 'Hola, ' + name + '!'; }`. |
| `src/lint.js` | `const unused = 1;\nconsole.log('ready');\n` produces `eslint(no-unused-vars)`. Delete the first line and save to check clearing. |
| `.oxlintrc.json` | `{"rules":{"no-unused-vars":"error"}}`. This keeps the diagnostic visible with `--quiet`. |

Use a unique Windows `NVIM_APPNAME` for the manual test and the later headless smoke. Before provisioning, open and save the prepared `index.html`. Require the LSP adapter to load with no `html` client attached. Run `:LanguageToolsInstall`, wait for completion, reopen the fixture buffer in that same Neovim process, and require `html` to attach at the fixture root. This verifies the command's adapter refresh. Record the Mason receipts and selected Node and entry paths for the five tools. Then run the smoke from the repository root with the prepared profile.

```powershell
nvim --headless -i NONE -n -c 'luafile tests/neovim_web_smoke.lua'
```

Require all three expected clients to attach at the fixture root, navigation to reach the stated definition, and Prettier to produce the exact bytes with `lsp_format = "never"`. For Oxlint, verify the Windows CLI returns the result shapes below and record its version. Check the diagnostic namespace after both saves.

| Oxlint result with `--format json --quiet` | Windows lint behavior |
| --- | --- |
| Exit `0` and `{"diagnostics":[]}` | Clear that buffer's Oxlint diagnostics. |
| Exit `1` and a nonempty `diagnostics` array with valid entries | Publish the new diagnostics. Each entry requires string `code`, `message`, and `severity` fields and the first label's `span`. Require positive integer `line` and `column` and non-negative integer `length`. For the fixture, a valid finding includes `{"code":"eslint(no-unused-vars)","message":"Unused variable","severity":"error","labels":[{"span":{"line":1,"column":7,"length":6}}]}`. |
| Unexpected exit, signal, blank or malformed stdout, missing array, invalid entry or span, or inconsistent exit and count | Retain the last valid diagnostics and report the current failure. For example, `{"diagnostics":[{"code":"eslint(no-unused-vars)"}]}` is invalid. |
| Obsolete reply | Discard it before parsing, reporting, or changing diagnostics. |

Use a second disposable `NVIM_APPNAME` with the other four web tools installed through Mason and the Mason Prettier package directory and wrapper absent. Set `M.windows_web_entries.prettier` to a valid entry outside the fixture. Require exact formatting through that entry for each enabled Prettier consumer. Run `:LanguageToolsInstall` and verify zero Prettier Mason requests and the same selected paths for the other four tools. Delete the assignment from that profile's `lua/configs/languages.lua`, restart with the same `NVIM_APPNAME`, rerun provisioning, and verify the selected Prettier entry through the new Mason receipt and package. Verify the separate damaged-package case reports `unavailable` with a repair action in the focused tests. Disable the web profiles and restart. Verify that their tools stop activating and the installed packages and language state snapshot remain in place.

#### Independent native Rust proof

Use one Windows-only Rustup lookup for readiness, Rustaceanvim, and Conform. Validate the first effective `rustup.exe` on PATH as a canonical executable outside the workspace. Run these commands with that executable and validate the three returned canonical executable paths outside the workspace. Report a missing or rejected component with a repair action, keep editing and saving available, and suppress the affected launch until revalidation succeeds.

```powershell
& $approvedRustup which --toolchain stable-x86_64-pc-windows-msvc rust-analyzer
& $approvedRustup which --toolchain stable-x86_64-pc-windows-msvc cargo
& $approvedRustup which --toolchain stable-x86_64-pc-windows-msvc rustfmt
```

Launch the approved analyzer with its process-local `CARGO` set to the approved Cargo and `RUSTUP_TOOLCHAIN` set to `stable-x86_64-pc-windows-msvc`. Use Windows Process Monitor to record the analyzer, Cargo and rustfmt image paths, parent IDs, and fixture command lines. With the analyzer loading the fixture, require its process tree to contain the selected Cargo image, either directly or behind the canonical Cargo proxy from the approved Rustup installation. Capture this analyzer trace separately from the PowerShell compilation and the editor's direct Cargo actions. [Rustup Windows prerequisites](https://rust-lang.github.io/rustup/installation/windows-msvc.html) · [Analyzer tool lookup](https://github.com/rust-lang/rust-analyzer/blob/master/crates/toolchain/src/lib.rs) · [Process Monitor](https://learn.microsoft.com/sysinternals/downloads/procmon)

Use one explicit fixture directory with spaces for the Cargo check, prototype and Rust smoke. Use UTF-8 without a BOM, LF separators and exactly one terminal LF for inputs and expected outputs. Put the same fixture in the release guide.

| File | Input and expected result |
| --- | --- |
| `Cargo.toml` | `[package]\nname = "neovim-rust-fixture"\nversion = "0.1.0"\nedition = "2021"\n`. No application dependencies. |
| `src/main.rs` | `mod greeting;\nfn main() { println!("{}", greeting::greet()); }\n#[test]\nfn greeting_works() { assert_eq!(greeting::greet(), "Hola, Neovim!"); }\n`. The call in `main` resolves to line 1 of `src/greeting.rs`. |
| `src/greeting.rs` | `pub fn greet() -> &'static str { "Hola, Neovim!" }\n` formats to `pub fn greet() -> &'static str {\n    "Hola, Neovim!"\n}\n`. |

In the fixture, run `& $approvedCargo test --offline` and require successful native compilation, linking, and a passing test. Verify both files get the same Rustaceanvim client at that Cargo root. Trace a fixture runnable and testable launched by the editor and verify that the retained server-initiated `runSingle` path selects the same `tools.cargo_override`. Require retained actions to fail safely if Cargo becomes invalid. Debugging is outside Windows Rust acceptance. [Pinned Cargo dispatch](https://github.com/mrcjkb/rustaceanvim/blob/88575b98bb9937fb9983ddec5e532b67e75ce677/lua/rustaceanvim/runnables.lua#L74-L128)

Set `$env:NVIM_EGM_RUST_FIXTURE = (Get-Location).Path` in the fixture directory. Set the disposable `NVIM_APPNAME` and keep both variables in the same PowerShell session. Return to the repository root and, after integration, run the smoke to recheck analyzer identity, cross-file navigation, and exact saved bytes from Conform with `lsp_format = "never"`.

```powershell
nvim --headless -i NONE -n -c 'luafile tests/neovim_rust_smoke.lua'
```

In the prototype, record which supported hook handles each entry point and its order relative to cached-root reuse, buffer attachment, workspace-folder addition, and process start. With the valid fixture client active, open a sibling Rust buffer with no `Cargo.toml` in its parent chain. Exercise auto-attach and manual start and observe the guard deny both with zero attachments, workspace-folder additions, and detached analyzer starts. Restart from a valid attached buffer and observe success. With a valid buffer attached again, invalidate one prerequisite and invoke restart. Require evidence that the restart reached the guard and was denied, with zero fresh attachments, workspace additions, or analyzer starts. Restore the prerequisite and verify recovery. Use harmless workspace-local candidates and a workspace server-path setting to verify that the approved analyzer and Cargo paths stay selected. Record the failing route and defer Windows Rust if the supported guard or subprocess proof fails. [Pinned startup](https://github.com/mrcjkb/rustaceanvim/blob/88575b98bb9937fb9983ddec5e532b67e75ce677/lua/rustaceanvim/lsp/init.lua#L163-L210) · [Pinned restart](https://github.com/mrcjkb/rustaceanvim/blob/88575b98bb9937fb9983ddec5e532b67e75ce677/lua/rustaceanvim/lsp/init.lua#L104-L132)

With the analyzer attached, make the selected rustfmt unavailable and save an intentionally unformatted buffer using the normal save path. Require a successful save, an unavailable-formatter report, unformatted bytes, and zero `textDocument/formatting` requests. Restore rustfmt and verify exact output on the next save. Check that files can still be opened and saved when a required component is missing. Disable Rust and restart to verify that Rust tools stop activating and remain installed.

#### Linux parity and rollout

On Linux with the candidate lockfile, run the web smoke for HTML, CSS and VTSLS attachment, TypeScript definition, exact formatting, and Oxlint publication and clearing through Linux dispatch. Add these exact Prettier byte comparisons to the Linux run.

| Filetype | Input | Expected output |
| --- | --- | --- |
| JavaScript | `const value={a:1};\n` | `const value = { a: 1 };\n` |
| JSONC | `// parity\n{"ok":true}\n` | `// parity\n{ "ok": true }\n` |

Use the dependency-free Cargo fixture to check Linux Rustaceanvim's root, one client across both Rust files, cross-file navigation, and the attached client's `checkOnSave = true` and `check.command = "clippy"` settings. Run `nvim --headless -i NONE -n -c 'luafile tests/neovim_language_smoke.lua'` once on each platform for Markdown, Python, Typst, and Lua. Record the commit, lockfile hash, versions, selected paths, failed prerequisites, retries, and outcomes. Report web, Linux Rust, and Windows Rust acceptance independently. [Linux verification and recovery](./neovim-modernization-linux-verification.md)

*Drafted with EGM*
