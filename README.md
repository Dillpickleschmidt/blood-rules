# Blood Rules

Check [Blood](https://github.com/anomalyco/blood) code before a commit or in CI.
Blood Rules reports findings without changing your files or the Git index.

## Build locally

On Linux x86-64 with glibc, install Git, Bash, curl, GNU tar, gzip, sha256sum,
a C compiler, `ar`, Clang 18, and Node.js.

```sh
git clone https://github.com/Dillpickleschmidt/blood-rules.git
cd blood-rules
BLOOD_CC=clang-18 tools/check.sh
export PATH="$PWD/build:$PWD/.cache/blood:$PATH"
```

[The CI checks](tools/check.sh) download and verify the tools, build the CLI, and run the tests.
If [Blood 0.0.28](https://github.com/anomalyco/blood/releases/tag/v0.0.28) is already on `PATH`,
use `BLOOD_CC=clang-18 tools/build.sh` to build only the CLI.

## Check a project

Run `blood-rules --staged` at the Git root before a commit.
This checks the staged changes and skips compiler lint.
To check only namespace headers, use `blood-rules --only L02 --staged -- src/input.blood`.
The header check needs only Git. Pass literal paths relative to the repository root.

Run `blood-rules` for a full check of tracked and non-ignored untracked Blood files.
Prepare dependencies and generated sources first.
Blood runs lint for each workspace and each package outside its member list.
For naming checks, set `{"lexicon": true}` in each project's `blood-lint.json`.

Full checks and checks for new traits require Blood on `PATH`.
In CI, fetch the base branch and its history, then run `blood-rules --base origin/main`.
The merge base replaces `HEAD` only for the new trait check.

## Understand a finding

Run `blood-rules --explain L03` or see the [rule list](src/rules.blood).
Compiler errors and warnings block the change. B01 through B07 also block selected advice.

- `0` means the checks passed. Other advice can remain.
- `1` means a finding blocks the change.
- `2` means a check could not finish. For incomplete coverage, check package membership and source directories.

Local rules use syntax and can miss types defined in other files.
L16 checks new traits for two distinct production types. Test implementations do not count.
Specializations of one generic type count once. An `Ext` trait can extend a foreign type.
Full checks also verify existing L16 exceptions.

## Explain an exception

Put one rule ID and a reason on the line above the declaration or expression.

```blood
// blood-rules expect L09: The wire format requires a coordinate pair.
pub fn origin() -> (u64, u64) { (0, 0) }
```

For L01 or L02, put the comment above the namespace or manifest. For L16, put it above the trait.
Each exception must match exactly one finding when the rule runs.
Exceptions cannot suppress compiler errors or warnings.

[MIT license](LICENSE). The parser build writes dependency licenses to `build/parser/NOTICE`.
