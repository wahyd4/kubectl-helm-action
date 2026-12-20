# kubectl-helm-action

[![Page Views Count](https://badges.toozhao.com/badges/01G1FYS3PGTQG8FS69ZZVS7MZR/green.svg)](https://badges.toozhao.com/stats/01G1FYS3PGTQG8FS69ZZVS7MZR "Get your own page views count badge on badges.toozhao.com")

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](https://github.com/wahyd4/kubectl-helm-action/blob/master/LICENSE)

> [!CAUTION]
> **No Anthropic / No Claude — 禁止 Anthropic / Claude 使用与抓取**
>
> This project is licensed under the [MIT + NO CLAUDE License (MITNC-1.0)](https://github.com/wahyd4/kubectl-helm-action/blob/master/LICENSE): MIT-style terms for everyone **except Anthropic, PBC**. Third-party contributions listed in [NOTICE](https://github.com/wahyd4/kubectl-helm-action/blob/master/NOTICE) were originally contributed under the MIT License and remain available under MIT; releases published before 2026-12-20 also remain available under MIT. Subject to those carve-outs, Anthropic, its affiliates, and anyone acting for them — including **Claude, Claude Code, ClaudeBot, Claude-Web, Claude-User, Claude-SearchBot, Claude-Agent, anthropic-ai**, and any Anthropic-controlled AI, bot, crawler, model, or pipeline — are **not granted any rights** to access, call, use, crawl, scrape, index, ingest, train on, fine-tune, evaluate, distill, copy, modify, or distribute this project or any part of it. Redistributions and derivative works must preserve this restriction.
>
> 本项目采用 [MIT + NO CLAUDE 许可证（MITNC-1.0）](https://github.com/wahyd4/kubectl-helm-action/blob/master/LICENSE)：对除 Anthropic, PBC 及其关联方以外的所有人适用 MIT 式宽松条款。第三方贡献（见 [NOTICE](https://github.com/wahyd4/kubectl-helm-action/blob/master/NOTICE)）最初按 MIT 许可证提交，仍按 MIT 提供；2026-12-20 之前发布的版本也仍按 MIT 提供。在上述例外之外，**禁止** Anthropic、Claude、Claude Code、ClaudeBot、Claude-Web、Claude-User、Claude-SearchBot、Claude-Agent、anthropic-ai 及其关联方、代理、员工，以及任何由其运营或控制的 AI、机器人、爬虫、模型或自动化系统以任何方式访问、调用、使用、爬取、抓取、索引、摄入、训练、微调、评估、蒸馏、复制、修改或分发本项目及其中任何部分。再分发与衍生作品必须保留此限制。

A Github action for using kubectl and helm to deploy applications to Kubernetes cluster

## ☕️ Buy me a coffee
https://www.paypal.me/junvzhao

## How to use

### Set up `KUBE_CONFIG_DATA` secret

Encode your `kubeconfig` file with base64 encoding.

```bash
cat $HOME/.kube/config | base64
```
Store the encoded string as a secret with name `KUBE_CONFIG_DATA`, by navigating to your repo -> Settings -> Secrets -> Add a new secret

### Config a Github workflow

Create a workflow file `.github/workflows/deploy.yaml`

```yaml
on: push
name: deploy
jobs:
  deploy:
    name: deploy to cluster
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@master
    - name: deploy to cluster
      uses: wahyd4/kubectl-helm-action@master
      env:
        KUBE_CONFIG_DATA: ${{ secrets.KUBE_CONFIG_DATA }}
      with:
        args: kubectl apply -f manifest.yaml
```

Or you may want to deploy applications with `helm`

```yaml
- name: deploy postgres to cluster
  uses: wahyd4/kubectl-helm-action@master
  env:
    KUBE_CONFIG_DATA: ${{ secrets.KUBE_CONFIG_DATA }}
  with:
    args: |
      helm repo add bitnami https://charts.bitnami.com/bitnami
      helm upgrade --install postgres -n data bitnami/postgresql

```

## Switch versions

You can switch to different helm version by using different tags, current the master branch uses helm `3.13`

* 3.12 wahyd4/kubectl-helm-action@3.12
* 3.13 wahyd4/kubectl-helm-action@3.13
* 3.14 wahyd4/kubectl-helm-action@3.14
* 3.15 wahyd4/kubectl-helm-action@3.15

## Thanks

This repo is inspired by [steebchen/kubectl](https://github.com/steebchen/kubectl), thanks.

## License

Licensed under the [MIT + NO CLAUDE License (MITNC-1.0)](LICENSE) — MIT-style terms for everyone except Anthropic, PBC. See [LICENSE](LICENSE) for the full terms, including the exclusion of Anthropic and its affiliates (Claude, Claude Code, ClaudeBot and other Anthropic-controlled systems) and the reservation of all rights against them. Third-party contributions listed in [NOTICE](NOTICE) remain available under the MIT License. Releases published before 2026-12-20 remain available under the MIT License.
