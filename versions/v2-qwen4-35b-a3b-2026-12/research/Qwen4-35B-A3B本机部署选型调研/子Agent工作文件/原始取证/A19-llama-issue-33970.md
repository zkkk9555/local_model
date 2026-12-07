Title: Misc. bug: default --cache-ram evicts mmap'd --n-cpu-moe experts on RAM-tight machines, requests slow from seconds to minutes

URL Source: http://github.com/ggml-org/llama.cpp/issues/33970

Final URL: https://github.com/ggml-org/llama.cpp/issues/33970

Published Time: 2026-12-07T08:20:35Z

Markdown Content:
### Name and Version

```
$ llama-server --version
version: 1.1.0-dev (build 12973, commit 59b716523)
built with GNU 13.3.0 for Linux x86_64
```

`--cache-ram` still defaults to 8192 MiB on master ([6606b17](https://github.com/ggml-org/llama.cpp/commit/6606b17dd38199a6320ea788536ab14007ebe60c)).

### Operating systems

Linux

### Which llama.cpp modules do you know to be affected?

llama-server

### Command line

llama-server -hf unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL --no-mmproj --device ROCm0 --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU --fit off -ngl 999 --n-cpu-moe 18 -t 6 --ctx-size 65536 --cache-type-k q8_0 --cache-type-v q8_0 -fa on --no-context-shift --parallel 1 --no-cont-batching -b 2048 -ub 2048 --jinja --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0

### Problem description & steps to reproduce

with `--n-cpu-moe` and mmap, the cpu-side experts are page cache, so growing anonymous memory evicts them and they get re-read from disk. the default `--cache-ram` does this on its own: on a 30 GB ram box, a stream of distinct prompts goes from about 3 s per request to several minutes within 20 requests.

hardware is an RX 7900 XT 20 GB with 30 GB ram. repro script, stdlib python, linux only: [https://github.com/sbmthakur/bench/blob/3ed190bc411225659af625a0a9593a70ce88006b/experiments/llamacpp-mmap-eviction/repro.py](https://github.com/sbmthakur/bench/blob/3ed190bc411225659af625a0a9593a70ce88006b/experiments/llamacpp-mmap-eviction/repro.py) (run logs are in the same folder)

```
# 1. start llama-server with the command above, then
python3 repro.py prompts --n 60
# 2. restart with --cache-ram 0 added, run it again
python3 repro.py prompts --n 60
```

with the default cache only 19 of the 60 requests finished in 25 min, request 19 took 364 s, and `MemAvailable` fell from 25.8 to 21.3 GiB. with `--cache-ram 0` all 60 finished in 3.3 min and `MemAvailable` stayed flat.

`--load-mode none` avoids it more generally, since the experts then live in a host buffer that can't be evicted like cache. with `--cache-ram 0` and a separate process holding 14 GiB for 10 s during a request (`repro.py anon --gib 14`), that request took 180 s with mmap and 11 s with `--load-mode none`.

ram has to be tight relative to the model to see this. i've only run it on this machine.

the loader already suggests `--load-mode none` in this setup, but as a speed tip, not as "these weights can be evicted":

if (use_mmap) {
static std::once_flag once;
std::call_once(once, [] {
LLAMA_LOG_WARN("llama_model_loader: tensor overrides to CPU are used with mmap enabled - consider using --load-mode none for better performance\n");
});
}

a warning when `--cache-ram` is at its default with cpu-overridden mmap'd weights, or rewording that loader warning, would make this much easier to find. [#33914](https://github.com/ggml-org/llama.cpp/issues/33914) is related but about keeping ram free for other apps.

### First Bad Commit

_No response_

### Relevant log output

Logs
request 20 of step 1, default `--cache-ram`:

18.27.385.708 I slot print_timing: id 0 | task 1157 | prompt processing, n_tokens = 3012, progress = 1.00, t = 343.10 s / 8.78 tokens per second

_Written with Claude_
