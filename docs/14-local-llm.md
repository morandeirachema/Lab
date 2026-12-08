# 14. A local LLM on the Mac mini: Qwen3.5-9B

Qwen3.5-9B runs on the Mac mini under [Ollama](https://ollama.com), next to the control node's
other jobs. The point is **data that should not leave home**: the lab's logs, WALLIX session
metadata, screenshots of consoles. It answers on the Mac mini's loopback, and the MacBook Neo
reaches it over SSH.

The facts below come from the model card and Ollama's docs, checked on 8 December 2026. **None of
it has been run on the Mac mini yet.** Measure it there (see [Check it](#check-it)) before you rely
on any of the memory numbers.

## The model

| | Qwen3.5-9B | Source |
|---|---|---|
| Size | 9B parameters (language model), plus a vision encoder | [model card](https://huggingface.co/Qwen/Qwen3.5-9B) |
| Input | Text and images ("Unified Vision-Language Foundation") | model card |
| Context | 262,144 tokens natively | model card |
| Licence | Apache-2.0 | model card |
| Thinking | On by default: it reasons before it answers. Qwen3.5 "does not officially support" Qwen3's `/think` and `/nothink`; turn thinking off through the API | model card |
| Tools | Tool calling, and Ollama lists `vision`, `tools`, `thinking` for it | [Ollama library](https://ollama.com/library/qwen3.5) |
| Download | `qwen3.5:9b-q4_K_M`, **6.6 GB** (the `9b` and `latest` tags point at a 6.6–7.6 GB build) | [Ollama tags](https://ollama.com/library/qwen3.5/tags) |

`mac/README.md` already picks it as the Mac mini's best fit among the models it compares
([Local LLMs](../mac/README.md#-local-llms)).

## Does it fit in 16 GB

**The GPU gets about two thirds of the RAM by default: ~10.9 GB on the Mac mini**
([Apple](https://developer.apple.com/videos/play/tech-talks/10580/), via `mac/README.md`).
The weights and the context cache must fit inside it.

- **The weights:** 6.6 GB for `q4_K_M`.
- **The context cache is small for its size.** Only 8 of the model's 32 layers use full
  attention, with 4 KV heads of dimension 256; the other 24 are Gated DeltaNet layers, whose
  state doesn't grow with the context (model card, *Model Overview*). At 16-bit that is
  8 × 2 × 4 × 256 × 2 bytes = **32 KiB per token**. That's this doc's arithmetic, not a
  published figure:

  | Context | Cache, 16-bit | Weights + cache |
  |---|---:|---:|
  | 4k (Ollama's default under 24 GiB) | 0.13 GiB | ~6.7 GB |
  | **64k (this lab)** | **2 GiB** | **~8.7 GB** |
  | 128k (the card's advice for thinking) | 4 GiB | ~10.9 GB: at the limit |

  Homebrew's service runs Ollama with `OLLAMA_KV_CACHE_TYPE=q8_0`
  ([formula](https://github.com/Homebrew/homebrew-core/blob/HEAD/Formula/o/ollama.rb)), which
  roughly halves the cache ([Ollama FAQ](https://docs.ollama.com/faq.md)). Count on the
  16-bit column anyway until `ollama ps` says otherwise.
- **The rest of the Mac mini.** The QDevice VM ([09](09-nas-and-control-node.md#the-third-quorum-vote-qdevice)),
  OrbStack or Colima, and `make` all share the same 16 GB. Don't run the model next to a
  Windows VM: `mac/README.md` lists "two big VMs plus an LLM" under *Avoid*.

**64k is the setting.** Ollama asks for "at least 64000 tokens" for "agents, and coding tools"
([context length](https://docs.ollama.com/context-length.md)). Qwen advises at least 128K "to
preserve thinking capabilities", which this Mac can't afford next to everything else.

## Set it up

On the Mac mini. `mac/Brewfile.mini` already installs Ollama.

```sh
brew bundle --file=mac/Brewfile.mini        # ollama, llama.cpp, LM Studio, VMs...
brew services start ollama                  # a login agent, on 127.0.0.1:11434
ollama pull qwen3.5:9b-q4_K_M               # 6.6 GB
ollama create lab-qwen -f mac/ollama/Modelfile
```

[`mac/ollama/Modelfile`](../mac/ollama/Modelfile) builds `lab-qwen` from the pinned
quantization, with `num_ctx 65536` and a short system prompt about this lab. Every client then
gets 64k without having to ask for it ([Modelfile](https://docs.ollama.com/modelfile.md)). A single
request can still ask for another size with `options.num_ctx` ([FAQ](https://docs.ollama.com/faq.md)).

**Keep it local only.** Ollama also serves cloud models. Turn that off, then restart the service:

```sh
mkdir -p ~/.ollama
printf '{ "disable_ollama_cloud": true }\n' > ~/.ollama/server.json
brew services restart ollama                # the log then says "Ollama cloud disabled: true"
```

([FAQ](https://docs.ollama.com/faq.md): "How do I disable Ollama's cloud features?")

**Leave it on loopback.** Ollama binds `127.0.0.1:11434`, and "the local API … does not require
authentication" ([authentication](https://docs.ollama.com/api/authentication.md)). Setting
`OLLAMA_HOST=0.0.0.0` would give everyone on the LAN a model with no login. The MacBook Neo uses
an SSH tunnel instead:

```sh
ssh -N -L 11434:localhost:11434 macmini &   # on the Neo; then http://localhost:11434 as if local
```

`brew services` starts Ollama when you log in, not at boot. After a reboot, log in once through
Screen Sharing ([mac/README.md](../mac/README.md#-local-llms)).

## Check it

```sh
ollama run lab-qwen 'Explain: iifname $LAN_IF ip saddr $MGMT_NET tcp dport 22 accept'
ollama ps                                   # PROCESSOR must say 100% GPU; CONTEXT 65536
```

`ollama ps` shows how much memory the model took and where. Anything other than `100% GPU`
means it spilled to the CPU: lower `num_ctx` in the Modelfile and `ollama create` again.
For speed, every API response reports `eval_count` and `eval_duration` (in nanoseconds), so
tokens per second is `eval_count / eval_duration × 10⁹`
([usage](https://docs.ollama.com/api/usage.md)). Write your measured figures here once you have
them.

## What it can do in this lab

### Read the lab's logs

Loki on `obs` listens only on the VM's own loopback ([10](10-observability.md)), so open a
tunnel to it for the query, and close it after. The query API is Loki's `query_range`; `since`
counts back from now, `limit` defaults to 100
([Loki HTTP API](https://grafana.com/docs/loki/latest/reference/loki-http-api/)).

```sh
ssh -f -N -o ExitOnForwardFailure=yes -L 3100:127.0.0.1:3100 obs

curl -sG http://127.0.0.1:3100/loki/api/v1/query_range \
  --data-urlencode 'query={source="syslog", message_hostname="pve1"}' \
  --data-urlencode 'since=1h' --data-urlencode 'limit=500' |
jq -r '.data.result[].values[][1]' |
jq -Rs '{model: "lab-qwen", stream: false, think: false,
         messages: [{role: "user", content: ("Summarise these Proxmox logs. Errors first, then anything unusual. Quote each line you rely on.\n\n" + .)}]}' |
curl -s http://localhost:11434/api/chat -d @- | jq -r .message.content

pkill -f '3100:127.0.0.1:3100'              # close the tunnel: Loki has no auth and its delete API is on
```

Change the query for other sources: the Bastion's lines are
`{source="syslog", message_hostname="<bastion hostname>"}`, failed logins `{source="syslog"} |= "fail"`
([10](10-observability.md#find-things)). 500 lines of syslog fit well inside 64k tokens. For more,
narrow the query rather than raise the context. `think: false` gives a direct answer; drop it for
a harder question and the model reasons first, more slowly.

For output a script can use, pass a JSON schema as `format` instead of asking for prose
([chat API](https://docs.ollama.com/api/chat.md)): for example, one object per line with
`host`, `severity` and `reason`.

### Explain and draft config

- LogQL and PromQL queries, and Grafana alert rules for the
  [SIEM-lite](10-observability.md#find-things).
- Reading an nftables rule, an Ansible task or an OpenTofu plan line by line.
- First drafts of a role task or a `lab.yml` entry. **Then run `make check`**. A 9B model gets
  provider attributes and module options wrong, and the repo's rule stands: every flag and version
  from a primary source.

### Screenshots

It reads images. Give it a screenshot of a WALLIX console error or a Grafana panel:

```sh
ollama run lab-qwen "What does this error mean, and where would I look next? $HOME/Desktop/bastion-error.png"
```

### A study partner, offline

Paste your own notes for WCE-P, CEH or CISSP ([12](12-cissp-projects.md)) and ask for questions
on them. Quiz yourself from notes you wrote from the vendor material, and don't take a fact from
the model without checking it there.

### A coding agent when the cloud quota runs out

Ollama serves Anthropic- and OpenAI-compatible APIs
([Anthropic compatibility](https://docs.ollama.com/api/anthropic-compatibility.md),
[OpenAI compatibility](https://docs.ollama.com/api/openai-compatibility.md)), so agents can run on
the local model:

```sh
ollama launch claude --model lab-qwen       # Claude Code against the local model
ollama launch opencode --model lab-qwen     # or OpenCode
```

([Ollama CLI](https://docs.ollama.com/cli.md), [Claude Code integration](https://docs.ollama.com/integrations/claude-code.md),
which asks for a 64k+ context: `lab-qwen` has it.) A 9B model is much weaker than the cloud models
these tools usually run on. Keep it for small, checked changes.

## What it can't do here, by design

- **Lab guests can't reach it.** labgw forwards the LAN into the lab nets, never a lab net into
  the LAN ([02](02-network.md#the-gateways-policy)). So Grafana on `obs`, the forge's CI on
  `devops` and anything in the cyber range can't call the Mac mini. A Grafana LLM plugin or an
  AI review step in Forgejo would need an nftables exception from that segment to
  `<mac mini>:11434`, and Ollama on a LAN address with no authentication. Neither is in code.
  The cyber range stays out whatever you decide.
- **It isn't an authority.** It is a 9B model: useful for reading and drafting, wrong often enough
  that nothing it says goes into the repo or the docs unchecked.
- **Secrets stay out.** The prompts stay on the Mac mini, but redact passwords, vault exports and
  session recordings before you feed them to any model (the warning in
  [mac/README.md](../mac/README.md#-local-llms)).

## Next to Claude Code and Antigravity

Two $20-a-month plans cover the cloud side:

- **Claude Pro includes Claude Code**, which shares the plan's usage limits with chat
  ([Claude pricing](https://claude.com/pricing),
  [Claude Code with Pro](https://support.claude.com/en/articles/11145838-use-claude-code-with-your-pro-max-or-ultra-plan)).
  It reads this repo's `CLAUDE.md`.
- **Antigravity on Google AI Pro**: "A high, generous quota, refreshed every five hours until the
  weekly limit is reached" ([Antigravity plans](https://antigravity.google/docs/plans)). The page
  gives no token figures and no price; check the price on Google's own subscription page.

How to split the work:

| Work | Where | Why |
|---|---|---|
| Changes to this repo: roles, HCL, scripts, docs | Claude Code or Antigravity | The code holds no secrets, and the cloud models are far stronger; `make check` still gates every change |
| Logs, WALLIX session data, screenshots of lab consoles | `lab-qwen` on the Mac mini | It doesn't leave home |
| Small edits when a cloud quota has run out | `ollama launch claude --model lab-qwen` | Same tool, weaker model |
| Facts: flags, versions, hardware | Neither | Vendor docs and source, linked in the doc |
