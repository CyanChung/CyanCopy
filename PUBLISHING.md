# Cyan Copy 1.60.0 · GitHub 发布指南 / Publishing guide

## 仓库首页 / Repository page

**About → Description**（中英文合计不超过 350 字符，整段复制 / paste as one line）：

> Premiere Pro 序列版本管理：复制素材箱与序列，自动更新日期、版号和时长标注，保留原剪辑。｜Sequence versioning for Premiere Pro: clone bins and sequences, advance dates and versions, and refresh duration labels without changing the original edit.

**Topics:** `adobe-premiere-pro`, `video-editing`, `cep`, `extendscript`, `macos`  
**Release title:** Cyan Copy 1.60.0 — 插件标识更新 / New extension ID  
**Release body:** [RELEASE_NOTES.md](RELEASE_NOTES.md)（复制全文 / copy the body）。  
**License:** MIT · CyanChung（第三方文件保留其原始声明 / third-party notices remain in their files）。

## 已有仓库如何发布 / Publish to an existing repository

1. 在现有仓库点 **Code → Open with GitHub Desktop → Clone**。已经克隆就先 Fetch / Pull。如果仓库刚建且完全为空，使用 GitHub Desktop 的 **File → Clone Repository**。不要另建同名仓库。  
   Clone the existing repository, or fetch/pull your current clone.
2. 只复制交付包中 **Repository/** 的内容到克隆目录，保留原有 `.git`。Finder 按 **⌘⇧.** 显示隐藏文件，确保带上 `.github` 和 `.gitignore`。不要复制外层 ZIP、Release-assets、本机备份或其他工程。  
   Copy the contents of **Repository/** (including hidden files) into the clone. Keep its own Git history. Do not commit release binaries.
3. 在 GitHub Desktop 的 **Changes** 核对变更；提交前确认作者显示名和邮箱，隐私邮箱使用 GitHub 设置提供的 `noreply` 地址。提交摘要可填 **Prepare Cyan Copy 1.60.0**，点 **Commit** → **Push origin**。如果默认分支受保护，先推送分支并合并 PR。  
   Review the diff and commit identity, commit, then push. Use a pull request for protected branches.
4. GitHub 仓库右侧 **About → ⚙** 填上面的双语描述和 Topics；首页自动显示 README，可点中文链接。  
   Set the About description and topics. The README links both language editions.
5. 点 **Releases → Draft a new release**；选择或新建 **v1.60.0**，Target 选刚提交的版本。填上面的标题与双语发布说明，拖入 **Release-assets/** 内的 **DMG、CEP ZIP 和 SHA256SUMS.txt**。不上传整套交接 ZIP，GitHub 会自动提供源码下载。  
   Draft a release for the audited commit, set the tag/title/body, and attach the three files inside **Release-assets/**.
6. 先 **Save draft**，检查下载项、版本号、说明、图片和视频链接，再 **Publish release**。如果该标签已有正式发布，不要覆盖或移动已有标签；先核对是否是同一个构建。  
   Save and review the draft, then publish. Never silently replace a previously published build.

**隐私 / Privacy:** 本次本地交付不包含远程仓库的历史。若过去曾提交真实凭据，删除当前文件不能让凭据失效，应先撤销或轮换，再处理历史。Never paste a token or password into the README, issue tracker or release form.

[GitHub Desktop: clone](https://docs.github.com/en/desktop/adding-and-cloning-repositories/cloning-a-repository-from-github-to-github-desktop) · [Push](https://docs.github.com/en/desktop/making-changes-in-a-branch/pushing-changes-to-github-from-github-desktop) · [Releases](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository)
