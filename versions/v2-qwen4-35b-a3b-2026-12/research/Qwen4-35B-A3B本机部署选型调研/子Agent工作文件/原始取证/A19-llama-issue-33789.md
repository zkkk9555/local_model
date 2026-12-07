Title: [Bug]: Qwen4-35B-A3B crashes silently (exit code 1) on Windows when processing longer Chinese prompts (English prompts work fine)

URL Source: http://github.com/ggml-org/llama.cpp/issues/33789

Final URL: https://github.com/ggml-org/llama.cpp/issues/33789

Published Time: 2026-12-05T09:27:08Z

Markdown Content:
[Skip to content](https://github.com/ggml-org/llama.cpp/issues/33789#start-of-content)

## Navigation Menu

[](https://github.com/)

[Sign in](https://github.com/login?return_to=https%3A%2F%2Fgithub.com%2Fggml-org%2Fllama.cpp%2Fissues%2F33789)

*   
Products

    *   
Platform
        *   [![Image 1](https://github.githubassets.com/assets/platform-025c223913033b6d.webp)![Image 2](https://github.githubassets.com/assets/platform-dark-5652b3fee35ced8b.webp)GitHub Repository hosting, code review, and collaboration](https://github.com/platform)
        *   [![Image 3](https://github.githubassets.com/assets/copilot-200a1ebea10c78ed.webp)![Image 4](https://github.githubassets.com/assets/copilot-dark-16171b0d3080e70f.webp)Copilot AI coding agent for tasks, projects, and automated work](https://github.com/features/copilot)

    *   
Build & Ship
        *   [Actions CI/CD and automation](https://github.com/features/actions)
        *   [Code Quality Quality analysis, fixes, and enforcement](https://github.com/features/code-quality)
        *   [Codespaces Cloud development environments](https://github.com/features/codespaces)

    *   
Secure
        *   [Code Security Vulnerability detection and remediation](https://github.com/security/advanced-security/code-security)
        *   [Secret Protection Secret scanning and leak prevention](https://github.com/security/advanced-security/secret-protection)

[All Features](https://github.com/features)

*   
Developers

    *   
Learn
        *   [Documentation](https://docs.github.com/en)
        *   [Training](https://learn.github.com/skills)
        *   [Certifications](https://learn.github.com/credentials)

    *   
Build
        *   [Build with Copilot](https://github.com/features/ai)
        *   [Customize Copilot](https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-copilot-overview)
        *   [Integrations](https://github.com/marketplace)

    *   
Explore
        *   [Trending repos](https://github.com/trending)
        *   [GitHub Sponsors](https://github.com/open-source/sponsors)
        *   [Developer articles](https://github.com/resources/articles)

    *   
Changelog
        *   [![Image 5](https://github.githubassets.com/assets/changelog-f3cfe2d3a6b4818b.webp)![Image 6](https://github.githubassets.com/assets/changelog-dark-8aa733db00350e61.webp)Changelog Your source for the latest features, improvements, and fixes across GitHub products, all in one place.](https://github.blog/changelog/)

*   
Businesses

    *   
By Stage
        *   [Enterprises](https://github.com/enterprise)
        *   [Small and medium teams](https://github.com/team)
        *   [Startups](https://github.com/enterprise/startups)
        *   [Nonprofits](https://github.com/solutions/industry/nonprofits)

    *   
By Industry
        *   [Healthcare](https://github.com/solutions/industry/healthcare)
        *   [Financial services](https://github.com/solutions/industry/financial-services)
        *   [Manufacturing](https://github.com/solutions/industry/manufacturing)
        *   [Government](https://github.com/solutions/industry/government)
        *   [See all industries](https://github.com/solutions/industry)

    *   
Evaluate GitHub
        *   [Why GitHub](https://github.com/why-github)
        *   [Customer Stories](https://github.com/customer-stories)
        *   [Business insights](https://github.com/solutions/executive-insights)
        *   [Trust Center](https://github.com/trust-center)

    *   
Add-ons
        *   [GitHub Advanced Security Enterprise-grade code security](https://github.com/security/advanced-security)
        *   [Copilot for business Enterprise-grade AI features](https://github.com/features/copilot/copilot-business)
        *   [Premium Support Enterprise-grade 24/7 support](https://github.com/enterprise/premium-support)

*   
Resources

    *   
Learn & Connect
        *   [Documentation](https://docs.github.com/en)
        *   [Resource center](https://github.com/resources)
        *   [Blog](https://github.blog/)
        *   [Events & webinars](https://github.com/resources/events)
        *   [Community Forum](https://github.com/orgs/community/discussions)
        *   [Customer Stories](https://github.com/customer-stories)
        *   [Integrations](https://github.com/marketplace)

    *   
Support
        *   [Customer support](https://help.github.com/)
        *   [Training](https://learn.github.com/skills)
        *   [GitHub Status](https://www.githubstatus.com/)

    *   
Company
        *   [About](https://github.com/about)
        *   [Partners](https://github.com/partners)
        *   [Changelog](https://github.blog/changelog/)

    *   
GitHub Universe
        *   [![Image 7](https://github.githubassets.com/assets/universe-9af583553ea01049.webp)![Image 8](https://github.githubassets.com/assets/universe-9af583553ea01049.webp)GitHub Universe The event for developers, by developers — talks, workshops, and what’s next for GitHub.](https://githubuniverse.com/)

*   [Pricing](https://github.com/pricing)

Search/

[Sign in](https://github.com/login?return_to=https%3A%2F%2Fgithub.com%2Fggml-org%2Fllama.cpp%2Fissues%2F33789)

[Sign up](https://github.com/signup?ref_cta=Sign+up&ref_loc=header+logged+out&ref_page=%2F%3Cuser-name%3E%2F%3Crepo-name%3E%2Fvoltron%2Fissues_fragments%2Fissue_layout&source=header-repo&source_repo=ggml-org%2Fllama.cpp)

Appearance settings

You signed in with another tab or window. [Reload](https://github.com/ggml-org/llama.cpp/issues/33789) to refresh your session.You signed out in another tab or window. [Reload](https://github.com/ggml-org/llama.cpp/issues/33789) to refresh your session.You switched accounts on another tab or window. [Reload](https://github.com/ggml-org/llama.cpp/issues/33789) to refresh your session.Dismiss alert

{{ message }}

1.   [ggml-org](https://github.com/ggml-org)
2.   [llama.cpp](https://github.com/ggml-org/llama.cpp)

## Repository navigation

*   [Code](https://github.com/ggml-org/llama.cpp)
*   [Issues 768(768)](https://github.com/ggml-org/llama.cpp/issues)
*   [Pull requests 2.1k(2.1k)](https://github.com/ggml-org/llama.cpp/pulls)
*   [Discussions](https://github.com/ggml-org/llama.cpp/discussions)
*   [Actions](https://github.com/ggml-org/llama.cpp/actions)
*   [Projects](https://github.com/ggml-org/llama.cpp/projects)
*   [Wiki](https://github.com/ggml-org/llama.cpp/wiki)
*   [Security and quality 13(13)](https://github.com/ggml-org/llama.cpp/security)
*   [Insights](https://github.com/ggml-org/llama.cpp/insights)

More items

[](https://github.com/ggml-org/llama.cpp)

# [Bug]: Qwen4-35B-A3B crashes silently (exit code 1) on Windows when processing longer Chinese prompts (English prompts work fine)#33789

[New issue](https://github.com/login?return_to=https://github.com/ggml-org/llama.cpp/issues/33789)

Copy link

[New issue](https://github.com/login?return_to=https://github.com/ggml-org/llama.cpp/issues/33789)

Copy link

Backlog

Backlog

[[Bug]: Qwen4-35B-A3B crashes silently (exit code 1) on Windows when processing longer Chinese prompts (English prompts work fine)](https://github.com/ggml-org/llama.cpp/issues/33789#top)#33789

Copy link

Labels

[bug-unconfirmed](https://github.com/ggml-org/llama.cpp/issues?q=state%3Aopen%20label%3A%22bug-unconfirmed%22)

## Description

[![Image 9: @RsRensan](https://avatars.githubusercontent.com/u/142155780?v=4&size=48)](https://github.com/RsRensan)

[RsRensan](https://github.com/RsRensan)

opened [on Dec 5, 2026](https://github.com/ggml-org/llama.cpp/issues/33789#issue-6809633593)

Issue body actions

### Name and Version

`b13002` (`llama-b13002-bin-win-cuda-12.4-x64.zip`) and `b13004` (`llama-b13004-bin-win-cuda-12.4-x64.zip`, commit `a105b1924`)

### Operating systems

Windows

### GGML backends

CUDA

### Hardware

Windows 11 x64, AMD Ryzen 7 9700X (8-Core, Zen 5), NVIDIA GeForce RTX 4070 SUPER (12 GB VRAM, Driver 617.42, CUDA UMD 13.4), 32 GB DDR5 RAM

### Models

`unsloth/Qwen4-35B-A3B-GGUF` (`UD-Q3_K_XL`, 2-shard split GGUF: shards `00001-of-00002` + `00002-of-00002`)

### Problem description & steps to reproduce

### Problem Description

When running `unsloth/Qwen4-35B-A3B-GGUF` (`UD-Q3_K_XL`, 2-shard split GGUF) on Windows with CUDA 12.4 and `-ot per_layer_token_embd=CPU`: English prompts (even ~50-word requests) and very short Chinese prompts work normally (~11–25 t/s). Longer Chinese prompts (e.g., `"你好，请用中文介绍一下你自己，大约50字。"`) immediately crash `llama-server` / `llama-cli` with exit code 1 and no error message as soon as prompt processing begins.

### Steps to Reproduce

1.   Start `llama-server.exe -m Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf -ot per_layer_token_embd=CPU --n-cpu-moe 36 -np 1 --ctx-size 16384 --host 0.0.0.0 --port 8080`
2.   Send English prompt `"Hello, please introduce yourself in 50 words."` -> Works fine (~11.3 t/s, exit code 0).
3.   Send Chinese prompt `"你好，请用中文介绍一下你自己，大约50字。"` via API (UTF-8 JSON) or Web UI -> Server crashes immediately with exit code 1, connection closed, no error printed after `slot launch_slot_: id 0 | task 0 | processing task, is_child = 0`.

### Already Ruled Out

Tested both `b13002` and `b13004`, `--load-mode mmap` and `--load-mode none`, `-fa off`, both `ggml-cpu-haswell.dll` and `ggml-cpu-x64.dll`, verified sufficient VRAM headroom (`--n-cpu-moe 36`, `-np 1`).

### First Bad Commit

_No response_

### Relevant log output

Logs

undefinedshell
slot launch_slot_: id 0 | task 0 | processing task, is_child = 0
# Process exits immediately with exit code 1 and no further error message printed.
undefined

## Activity

1.     [![Image 10](https://avatars.githubusercontent.com/u/142155780?s=64&v=4)RsRensan](https://github.com/RsRensan) added [bug-unconfirmed](https://github.com/ggml-org/llama.cpp/issues?q=state%3Aopen%20label%3A%22bug-unconfirmed%22) [on Dec 5, 2026](https://github.com/ggml-org/llama.cpp/issues/33789#event-38305601139)     
2.      ### baguvics commented on Dec 5, 2026

[![Image 11: @baguvics](https://avatars.githubusercontent.com/u/101882930?u=84e7b03f485ea7862baa9aff78ebe8d5d7e8206b&v=4&size=48)](https://github.com/baguvics) [baguvics](https://github.com/baguvics) [on Dec 5, 2026](https://github.com/ggml-org/llama.cpp/issues/33789#issuecomment-7440893775)    More actions     I could not reproduce this on a similar Windows setup with the same release zip, model and command. The Chinese prompt from the report works there, also as the first request after start and with a 1.5k-token Chinese prompt.

So it may depend on something local. In case it helps: on Windows a silent exit usually leaves an "Application Error" entry in Event Viewer (Windows Logs > Application), and the faulting module and exception code in it often point to the cause. A run with `-lv 4` may also show what happens right before the exit.

What I ran
Hardware: Windows 11 x64, AMD Ryzen 5 9600X (Zen 5), NVIDIA GeForce RTX 5070 Ti 16 GB (driver 621.40), 32 GB RAM.

Binary: `llama-b13004-bin-win-cuda-12.4-x64.zip` + `cudart-llama-bin-win-cuda-12.4-x64.zip` (build 13004, commit [a105b19](https://github.com/ggml-org/llama.cpp/commit/a105b192467c08611c1a00aec4f322bb947275ee)).

Model: `unsloth/Qwen4-35B-A3B-GGUF`, `UD-Q3_K_XL`, both shards as published.

```
llama-server.exe -m Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf -ot per_layer_token_embd=CPU --n-cpu-moe 36 -np 1 --ctx-size 16384 --host 127.0.0.1 --port 8090
``` 
Requests to `/v1/chat/completions` (UTF-8 JSON, max_tokens 120), each on a fresh server and after an English request:

| prompt | prompt tokens | result |
| --- | --- | --- |
| `Hello, please introduce yourself in 50 words.` | 33 | OK |
| `你好，请用中文介绍一下你自己，大约50字。` | 34 | OK |
| a Chinese paragraph repeated 40 times | 1582 | OK |

VRAM use was about 5 GB with these flags. The same prompts also work with a CUDA 13.5 build of master ([489b744](https://github.com/ggml-org/llama.cpp/commit/489b7443e8611f256bef3bdd0d3344ec4510060d)) and `UD-IQ4_XS`. 
_Written with Claude_         
3.   
   

### cloudgpuapp commented on Dec 5, 2026

[![Image 12: @cloudgpuapp](https://avatars.githubusercontent.com/u/129925370?u=fcc05c7c1b0e871f6dc9deda4730d1e5b3eec7ba&v=4&size=48)](https://github.com/cloudgpuapp) [cloudgpuapp](https://github.com/cloudgpuapp) [on Dec 5, 2026](https://github.com/ggml-org/llama.cpp/issues/33789#issuecomment-7440989174)    More actions     

In addition to checking Event Viewer and `-lv 4`, two quick isolation checks on Windows + 12 GB VRAM with split GGUF + `-ot per_layer_token_embd=CPU`:

    1.   **Rule out a prompt-eval VRAM/pagefile spike**: Chinese prompts can tokenize into a different token/prefill batch profile and push 12 GB VRAM + 32 GB RAM over the commit limit during prompt processing. Try a conservative run: 

undefinedbatchfile
llama-server.exe -m Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf ^
  -ot per_layer_token_embd=CPU --n-cpu-moe 36 ^
  -np 1 --ctx-size 4096 -b 256 -ub 256 ^
  -fa on -ctk q8_0 -ctv q8_0 --no-mmap
undefined

 If that stops crashing, `--no-mmap` or the smaller `-ub`/KV cache size is the trigger.
    2.   **Rule out Windows console/client encoding**: if testing via `llama-cli.exe` or `curl.exe` in `cmd`/PowerShell, pass the Chinese prompt via a UTF-8 file (`curl --data-binary @prompt.json`) or run `chcp 65001` first, since non-UTF-8 bytes in the request payload can trigger an immediate abort in some Windows setups.

If you want to double-check total weights + KV cache headroom for 12 GB vs larger GPUs, we also maintain a free estimator: [https://cloudgpu.app/gpu-vram-calculator?utm_source=github&utm_medium=community&utm_campaign=v4](https://cloudgpu.app/gpu-vram-calculator?utm_source=github&utm_medium=community&utm_campaign=v4)

Disclosure: we're the CloudGPU team.

4.   
   

### RsRensan commented on Dec 6, 2026

[![Image 13: @RsRensan](https://avatars.githubusercontent.com/u/142155780?v=4&size=48)](https://github.com/RsRensan) [RsRensan](https://github.com/RsRensan) [on Dec 6, 2026](https://github.com/ggml-org/llama.cpp/issues/33789#issuecomment-7451359385)   Author More actions     

[@baguvics](https://github.com/baguvics) Thank you so much for taking the time to test and for pointing me to Event Viewer! That was super helpful — I found the exact crash entry, and every single crash hits the exact same module and offset:

### Windows Event Viewer (Application Error, Event ID 1000)

    *   **Faulting application:**`llama-server.exe` (and `llama-cli.exe`)
    *   **Faulting module:**`cublasLt64_12.dll`, version `6.14.11.1245` (timestamp `0x6601fac9`)
    *   **Exception code:**`0xc000001d` (`STATUS_ILLEGAL_INSTRUCTION`)
    *   **Fault offset:**`0x000000000499d1d9`

### Cross-Check Across Backends (in LM Studio, `llama.cpp` runtime `2.86.0`)

Using the exact same `Qwen4-35B-A3B-UD-Q3_K_XL` GGUF and UTF-8 Chinese prompts (also tried conservative settings: `--ctx-size 4096`, `offload_kv_cache_to_gpu=false`, `8` GPU layers with >4 GB free VRAM):

    *   **CUDA 11** (`nvidia-cuda-avx2@2.86.0`): crashes immediately on `processing task` with `exitCode=3221225501` (`0xC000001D`)
    *   **CUDA 12** (`nvidia-cuda12-avx2@2.86.0`): crashes immediately with `exitCode=3221225501` (`0xC000001D`)
    *   **CUDA 13** (`nvidia-cuda13-avx2@2.86.0`): crashes immediately with `exitCode=3221225501` (`0xC000001D`)
    *   **Vulkan** (`vulkan-avx2@2.86.0`): works completely fine with zero crashes (32K context, ~35 tok/s)

### Environment

    *   **CPU:** AMD Ryzen 7 9700X (Zen 5)
    *   **GPU:** NVIDIA GeForce RTX 4070 SUPER (12GB), Driver `617.42`
    *   **RAM:** 32GB DDR5 (6000 MT/s)
    *   **OS:** Windows 11

Also thanks [@cloudgpuapp](https://github.com/cloudgpuapp) for the suggestions — the Vulkan and UTF-8/conservative-VRAM tests above seem to rule out VRAM/pagefile overflow and terminal encoding. It looks specific to the CUDA / `cublasLt` execution path on this hardware/driver combination. I'll use Vulkan as a workaround for now!

[Sign up for free](https://github.com/signup?return_to=https://github.com/ggml-org/llama.cpp/issues/33789)**to join this conversation on GitHub.**Already have an account?[Sign in to comment](https://github.com/login?return_to=https://github.com/ggml-org/llama.cpp/issues/33789)

## Metadata

## Metadata

### Assignees

No one assigned

### Labels

[bug-unconfirmed](https://github.com/ggml-org/llama.cpp/issues?q=state%3Aopen%20label%3A%22bug-unconfirmed%22)

### Type

No type

### Projects

No projects

### Milestone

No milestone

### Relationships

None yet

### Development

No branches or pull requests

## Issue actions

*   ![Image 14](https://github.githubassets.com/assets/github-copilot-app-light-15ad5534265eeacd.svg)Open in GitHub Copilot app

## Footer

[](https://github.com/) © 2026 GitHub,Inc. 

### Footer navigation

*   [Terms](https://docs.github.com/site-policy/github-terms/github-terms-of-service)
*   [Privacy](https://docs.github.com/site-policy/privacy-policies/github-privacy-statement)
*   [Security](https://github.com/security)
*   [Status](https://www.githubstatus.com/)
*   [Community](https://github.community/)
*   [Docs](https://docs.github.com/)
*   [Contact](https://support.github.com/?tags=dotcom-footer)
*    Manage cookies 
*    Do not share my personal information 

 You can’t perform that action at this time.
