# Blood Rules

Blood Rules checks [Blood](https://github.com/anomalyco/blood) source in a Git repository.
It checks the staged files before a commit and runs the full set of rules in CI.
It reports problems and leaves the source and index unchanged.

## Install

Use the [Linux x86-64 release](https://github.com/Dillpickleschmidt/blood-rules/releases)
on a system with glibc and Git. Put [Blood 0.0.28](https://github.com/anomalyco/blood/releases/tag/v0.0.28)
on `PATH` for full checks and new traits. The binary includes the Blood parser.

```sh
archive=blood-rules-0.1.0-linux-x86_64.tar.gz
url=https://github.com/Dillpickleschmidt/blood-rules/releases/download/v0.1.0
curl -fLO "$url/$archive"
curl -fLO "$url/$archive.sha256"
sha256sum --check "$archive.sha256"
mkdir -p "$HOME/.local/bin"
tar -xzf "$archive" -C "$HOME/.local/bin" blood-rules
export PATH="$HOME/.local/bin:$PATH"
blood-rules --version
```

## Check a change

Run the commands at the Git root.

| Command | Input |
| --- | --- |
| `blood-rules --staged` | Changed Blood files in the Git index |
| `blood-rules` | Working files, with new traits compared to `HEAD` |
| `blood-rules --base origin/main` | Working files, with new traits compared to the merge base |
| `blood-rules --only L02 -- src/input.blood` | Namespace headers in the specified files |
| `blood-rules --only L02 --staged -- src/input.blood` | The same headers in the Git index |
| `blood-rules --explain L03` | The intent of a rule, by ID or name |

Use `--base` in CI. Fetch the base and its history first. The base controls which
traits count as new. All other full checks still run on the complete working source.

For example, a test declaration in `src/input.blood` produces a diagnostic like this.

```text
src/input.blood:4:1 L03 error Move this test to a file ending in _tests.blood.
```

Move the declaration to `src/input_tests.blood` and stage both files. A fix in the
working tree takes effect in `--staged` only after you stage it.

`--only L02` accepts one or more literal, repository-relative paths after `--`.
It needs only Git. It checks exactly those files, including unchanged files.
Exclude generated or third-party paths when you prepare the list.

## Scope and limits

The [rule list](src/rules.blood) gives the ID, name and action for each check.

- The staged check parses changed source once with Tree-sitter. It skips compiler
  lint. A new trait triggers one Blood implementation query per affected project.
  If local Blood inputs differ from the index, the query uses a temporary checkout
  of the index.
- A full check reads tracked and non-ignored untracked Blood files. It runs
  `blood --json lint` once for each workspace and each independent package.
  Set `{"lexicon": true}` in `blood-lint.json` at each project root to enable
  Blood's naming checks there.
- Workspace membership comes from `workspace.blood`. Use explicit directories,
  `.` for a root package, `pkg/*` for direct children or `pkg/**` for descendants.
  A package outside the member list gets a separate check. Prepare dependencies
  and generated sources before the full check. A missing package or a file
  outside its source directory produces an incomplete result.
- Local rules use syntax. For example, L06 checks known enum matches and L15
  compares a manual `Default` with a declaration in the same file. These checks
  can miss types defined elsewhere.
- L16 counts distinct production types in the project. It ignores `_tests.blood`
  implementations and counts specializations of one generic type together.
  A trait ending in `Ext` can extend a type from the standard library, another
  workspace package or a fetched dependency declared in the package manifest.
  Removing an implementation from an existing trait does not trigger L16.
  Full checks also verify existing L16 exceptions.
- Blood errors and warnings block the check. B01 through B07 promote selected
  Blood advice to errors. Other advice stays visible.

## Explain an exception

Put a comment on its own line above the declaration or expression. Use one
rule ID and explain why the exception applies.

```blood
// blood-rules expect L09: The wire format requires a coordinate pair.
pub fn origin() -> (u64, u64) { (0, 0) }
```

For L01 or L02 put the exception above the namespace or manifest. For L16 put
it above the trait. When a rule runs, the comment must match exactly one
finding. Empty reasons, unknown IDs, duplicate exceptions and stale exceptions
fail the check. Exceptions cannot hide native Blood errors or warnings.

## Exit status

| Code | Meaning |
| --- | --- |
| 0 | All requested checks passed. Advice can remain. |
| 1 | A rule or compiler diagnostic blocks the change. |
| 2 | A check could not finish. Check arguments, syntax, project coverage and tool output. |

## Build and verify

Use Linux x86-64 with Bash, Git, curl, GNU tar, gzip, sha256sum, a C compiler,
`ar`, Clang 18 and Node.js. The first run downloads verified build inputs to
`.cache/` and `build/`. Run the same checks as CI with the following command.

```sh
BLOOD_CC=clang-18 tools/check.sh
```

This builds `build/blood-rules` and runs the formatter check, architecture checks,
Blood checks, the CLI on this repository, and the test suites. Use
`tools/format.sh --write` to run [Bloodier](https://github.com/onurceri/bloodier).
[Bandage](https://github.com/anveld-dev/bandage) uses [bandage.toml](bandage.toml)
for architecture checks. Its open-world dead-code report is advisory.
With `tools/check.sh --base REF`, Bandage reports new findings since the merge
base, including unused code, new capabilities and new C symbols. This audit
is advisory. Architecture errors still fail the check.

For a build with an existing Blood compiler, run `tools/build.sh`. To build only
the grammar and Tree-sitter runtime, run `tools/build-parser.sh OUTPUT_DIRECTORY`.
That script and `tools/fetch.sh` produce `libbloodtree.a`, `include/tree_sitter/api.h`
and `NOTICE`. The [C adapter](src/syntax.c) belongs to the CLI.

## License

[MIT](LICENSE). Release archives include the dependency licenses in `NOTICE`.
