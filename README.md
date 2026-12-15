# trace-tail

JSONL trace viewer for the terminal. Reads one JSON object per line and
prints a compact summary. Pure bash plus coreutils, so it runs on hosts
where jq was never installed.

## Quick start

```sh
tail -f /var/log/traces/app.jsonl | ./bin/trace-tail
```

Read a file and keep only the fields you care about:

```sh
git clone https://github.com/rickdaddymav/trace-tail.git
cd trace-tail
./bin/trace-tail -n host,rcode -w 100 traces.jsonl
```

## Sample

Input:

```json
{"time":"2024-05-02T11:04:07.512Z","level":"info","msg":"resolve dns","host":"ns1","rcode":"NOERROR"}
{"time":"2024-05-02T11:04:08.019Z","level":"warn","msg":"slow upstream","host":"ns2","ms":842}
```

Output:

```
11:04:07 INFO  resolve dns host=ns1 rcode=NOERROR
11:04:08 WARN  slow upstream host=ns2 ms=842
```

## Flags

| flag | argument | meaning |
| --- | --- | --- |
| `-f`, `--follow` | none | keep reading as the file grows |
| `-n`, `--fields` | comma list | only show these keys |
| `-w`, `--max-width` | columns | truncate the rendered body |
| `--raw` | none | pass matching lines through untouched |
| `--no-color` | none | disable ANSI colour |
| `-h`, `--help` | none | usage text |
| `-V`, `--version` | none | print version |

## Environment

| variable | default | meaning |
| --- | --- | --- |
| `NO_COLOR` | unset | any value disables colour |
| `TRACE_TAIL_CONFIG` | `$XDG_CONFIG_HOME/trace-tail/config.toml` | config path |

Config keys mirror the flags:

```toml
fields = "level,msg,host,rcode"
max_width = 120
```

## Exit codes

`0` clean read, `1` unreadable input file, `2` bad flag or missing argument.

## Tests

```sh
bash tests/run.sh
```

Nested objects render as `{...}`; arrays and nested keys are not expanded.
