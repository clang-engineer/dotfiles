# Oracle schema browsing trial

This patch adds `--catalog-schema` to the community `harlequin-oracle` adapter. It is opt-in and leaves the default catalog, existing Harlequin installation, and navi untouched.

Build in a separate environment with `uv` and Python 3.13:

```sh
repo=$(git rev-parse --show-toplevel) # run from the dotfiles repository
trial=$(mktemp -d)
commit=973a3c3c1150dc615c817e53bab90e99c28171b1 # upstream v0.3.0
mkdir "$trial/src"
curl -fsSL "https://codeload.github.com/ngito/harlequin-oracle/tar.gz/$commit" \
  -o "$trial/upstream.tar.gz"
tar -xzf "$trial/upstream.tar.gz" --strip-components=1 -C "$trial/src"
(cd "$trial/src" && git apply "$repo/tools/harlequin-oracle/catalog-schema.patch")
uv venv --python 3.13 "$trial/venv"
uv pip install --python "$trial/venv/bin/python" 'harlequin==2.18.0' "$trial/src"
"$trial/venv/bin/python" "$repo/tools/harlequin-oracle/test_catalog_schema.py"
"$trial/venv/bin/harlequin" --adapter oracle --help
```

In your working Oracle adapter command, replace the `uvx … harlequin` prefix with `"$trial/venv/bin/harlequin"` and add `--catalog-schema <SCHEMA>` with the exact Oracle owner name. Keep that command's `ORACLE_CLIENT_LIB`, `--tns`, authentication, and SSH arguments. The selected schema opens as a single catalog node. Expand **Tables**, then a table to inspect its columns. **Preview Data** reads at most 100 rows. Other catalog functions, including global search, are not changed by this option.

Use a non-production database for initial verification where available. Do not share authentication arguments or terminal history. To roll back, keep using the original Oracle adapter command.
