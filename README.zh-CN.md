# Job Hunter

**告诉 OpenCode 你想找什么工作。它用你自己已登录的浏览器搜索你配置的招聘平台——LinkedIn 以及任何你浏览器里能打开的站点——逐个打开候选职位页面，按你的配置筛选，并生成一份每日 Markdown 职位清单。**

[English](README.md) · **简体中文** · [Deutsch](README.de.md)

## 1. 它能做什么

Job Hunter 由三部分组成：一份 OpenCode Agent 说明、七个 Skill 说明，以及一个属于你自己的配置文件。项目里没有应用代码——不需要后端、数据库、CLI、CI，也不需要任何 API Key。

一次运行分三个步骤：

1. **采集**：按 `sources` 的顺序逐个平台检索，每个平台逐一提交 `common.searchTitles` 里的标题并应用配置的筛选。这一阶段只记录每张卡片的公司、职位、可打开的链接和 job id，写进报告的 `job-audit` 章节。
2. **合并**：跨标题、跨平台去重，只剔除标题上「明显不对」的岗位；`Software Engineer`、`Developer` 以及任何不确定的标题都会保留到下一步由 JD 决定。
3. **审阅**：逐个打开剩余职位并判定为「命中 / 待复核 / 不符」。Easy Apply 由 `job-apply` 逐个填写并提交，不再由独立配置开关控制。外部雇主/ATS 表单仅在 `applications.externalApply` 为 true 时由 `job-apply` 填写并提交；为 false 时只读检查。`applications.enabled` 是整个投递流程的总开关。

结果保存到 `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md`（每次运行一个独立文件，文件名精确到分钟，不跨轮合并）。

平台的一键投递（LinkedIn Easy Apply、Indeed Quick Apply）只要 `applications.enabled` 为 true 就由 agent 逐个提交，并且一次只投一个；LinkedIn 或 Indeed 本身的风控信号会停止当天全部投递，而第三方雇主/ATS 页面的任何错误只阻塞那一个岗位。启用 `applications.enabled` 后，每一个匹配岗位都必须有明确处理结果：平台一键投递会真实尝试；雇主/ATS 表单仅在 `applications.externalApply` 为 true 时填写提交，为 false 时保留已核实的只读检查结果。agent 不会因为前面的表单失败而跳过或提前结束符合投递条件的岗位。它不会私信招聘方，不会同时打开多个表单，也不会修改你的账号设置，只使用你已经登录的浏览器会话。

## 2. 工作流程

```mermaid
flowchart TD
    A[job-hunter.config.json] --> B[Job Hunter Agent]
    B --> C[配置的平台<br/>sources：LinkedIn、Indeed 等]
    C --> D[各平台搜索<br/>每个配置标题一条查询]
    D --> E[各平台自己的筛选<br/>日期、类型、模式、职级]
    D --> E[逐个打开职位页面]
    E --> F{职位仍有效}
    F -->|已关闭| X[跳过并计数]
    F -->|有效| G[核对标题、发布方、JD 语言、<br/>关键词、模式、类型、职级]
    G --> H[命中 / 待复核 / 不符]
    H --> I[reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md]
```

判断按固定顺序进行，遇到第一个「确认不符」就停止。页面信息不足以证明符合或不符合时，职位会进入**待复核**，而不是被直接排除。

## 3. 你需要准备什么

| 需要 | 说明 |
|---|---|
| OpenCode | 已安装，并在本仓库目录中打开 |
| 浏览器工具 | 在 OpenCode 中已启用的浏览器集成；仓库本身不安装、也不配置浏览器 |
| 招聘平台 | `sources` 里列出的每个平台，都已在该浏览器中登录 |
| 其它 | 无——不需要 Node.js、npm、数据库或 CI |

## 4. 快速开始

```bash
cp job-hunter.config.example.json job-hunter.config.json
cp help.example.json help.json
```

然后编辑 `job-hunter.config.json`（它已被 Git 忽略，偏好只留在本地）。升级旧配置时，删除 `applications.easyApply`、`applications.excludeThirdParty` 和 `common.thirdPartyPostings`；投递策略检查会拒绝这些旧字段：

1. **`common.searchTitles`**：每次运行逐一搜索的短职位名，一个标题一条查询，例如 `JavaScript Developer`、`Full-Stack Developer`。
2. **`common.countries` / `common.locations`**：搜索范围。`locations` 为空表示搜索整个国家。
3. **`common.jobTitles.include`**：你接受的职位名称，用于匹配，也是 Indeed 默认查询的来源。
4. **`common.technicalKeywords`**：你能接受的技术栈，以及 JD 至少要命中几个配置词（`minMatches`，默认 `1`）。JD 语言不再是任何筛选维度：德语、英语、中英混排的岗位一视同仁。
5. 可选：`common.workModes`、`common.employmentTypes`、`common.seniority`。
6. 保持 `sources` 的顺序：`["LinkedIn","Indeed"]` 表示先跑 LinkedIn。

接着：

1. 在 OpenCode 中打开本仓库目录。
2. 选择 **Job Hunter** Primary Agent（按 `Tab` 切换 Agent）。
3. 直接用自然语言说，例如「帮我找今天的职位」「刷新报告，只要远程」。
4. Agent 操作浏览器搜索并筛选，最后写出 `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md`（HHMM 为该轮开始时间），打开看表格即可。

你始终只需要和 Job Hunter Agent 交互。它会自行加载 `job-discovery`，不需要你手动选 Skill。

> **每个平台都按 `common.searchTitles` 逐个标题搜索。** 没有自然语言 prompt；`jobTitles` 和 `technicalKeywords` 只用于**匹配结果**，不用于搜索。
>
> **筛选来自配置。** Agent 会按配置的时间窗口设置平台的「发布日期」筛选，并按配置勾选雇佣类型，在读取结果前确认两个筛选都已生效。

## 5. 配置说明

配置分三层：`sources`（运行顺序）、`common`（跨平台共用偏好）、`platforms`（平台专属设置）。`applicant`、`applications` 是共用运行时配置，`schedules` 放 launchd 定时任务。

| 字段 | 必填 | 作用 |
|---|---|---|
| `sources` | 是 | 要搜索的平台，**按此顺序执行**。`["LinkedIn","Indeed"]` 表示先 LinkedIn、后 Indeed。每个平台都要有对应的 `platforms.<name>` 块。内置 `LinkedIn`、`Indeed` 的说明文件；没有说明文件的平台直接跳过，不猜流程。 |
| `common.countries` | 是 | 国家级范围，例如 `["Germany"]`。用于校验和说明搜索范围，不用于拼接查询。 |
| `common.locations` | 否 | 国家内的可选城市。为空或缺失表示整个国家。 |
| `common.lookbackHours` | 是 | 发布时间窗口（小时）。决定各平台的日期筛选，并在打开每个职位时再次核对。 |
| `common.searchTitles` | 是 | 按顺序逐一提交的短职位名清单，每个平台一条查询，原文提交。 |
| `common.jobTitles.include` | 是 | 接受的职位名称变体，用于匹配和浅过滤（不作为搜索词）。 |
| `common.jobTitles.shallowExclude` | 否 | 字符串数组；职位名包含其中任一项（不区分大小写）时，在第二层浅过滤直接剔除，不打开 JD。 |
| `common.jobTitles.earlyStrictMatch` | 否 | 为 `true` 时，第二层过滤直接套用严格标题门槛：规范化/翻译后不含 `include` 短语或含 `excludeWords` 的标题不打开 JD。 |
| `common.jobTitles.include`（德语变体） | 否 | 加入 `Frontend-Entwickler`、`Fullstack Entwickler`、`Softwareentwickler` 等德语标题，德语岗位才能通过标题门槛；标题翻译规则仍会把 `Entwickler` 映射为 `Developer`。JD 语言本身永不作为筛选条件。 |
| `common.technicalKeywords.minMatches` | 否 | 默认 `1`。JD 至少要命中几个来自你 CV **Frontend Development** 和 **Backend Development** 段落的具体技术点。任一命中即可（React、TypeScript、JavaScript、React Native、Vue、Angular、Redux、HTML、CSS、Node.js、NestJS、Express）；Java/Spring/Python/C#/.NET 等其他栈不会覆盖它。仅提 REST/微服务/微前端/K8s/DevOps/CI/CD 等泛化词不算命中。 |
| `common.technicalKeywords.include` | 是 | 来自 CV Frontend Development 和 Backend Development 段落的具体技术点。 |
| `common.technicalKeywords.supportingOnly` | 否 | 单独出现永不触发匹配的词（REST APIs、Microservices、Microfrontend、Responsive Web Design、Azure、Docker、Kubernetes、GitHub Actions、CI/CD、DevOps、Git、GitHub、Figma、Jira、Confluence、Agile/Scrum）。它们只在已命中具体 CV 技术点后作为补充。 |
| `common.technicalKeywords.matchMode` | 是 | `any`：配置的 CV 技术点都可计入，但至少要有 `minMatches` 个不同词命中；`all`：必须全部命中。 |
| `common.workModes` / `common.employmentTypes` / `common.seniority.include` | 否 | 可选匹配维度。全列或为空 = 不筛选。 |
| `common.skipPreviousReport` | 否 | 默认 `true`。上一轮**职位检索**的 `job-audit.md` 合并列表里出现过的职位直接跳过，无论上一轮最终状态是 matched、review、excluded、浅过滤还是已跳过；feed-only 运行不写 `job-audit.md`，永远不算“上一轮”。仅当该 audit 缺失时回退到该轮日报表格，并记录回退。 |
| `common.dedupe.crossSource` | 否 | 默认 `true`。公司 + 职位 + 城市（规范化后）相同即视为同一职位，第二个平台的行加注记而不重复列出。 |
| `common.dedupe.skipApplied` | 否 | 默认 `true`。某个职位在一个平台投递过，其他平台就跳过，永不重复投递。 |
| `common.report.splitBySource` | 否 | 默认 `true`。日报按平台分节，顺序同 `sources`，每节只有一张合并表。 |
| `common.report.desktopCopy` | 否 | 默认关闭。`enabled: true` 时，在 `afterHour`（默认 `18`）及以后开始的 job search 会把整轮报告产物复制到 `<directory>/JobHunter-<YYYY-MM-DD-HHMM>`（默认 `~/Desktop`）。不复制隐藏临时文件、`reports/runs/` 和 `reports/applications/`。 |
| `common.isNeededCover` | 否 | 为 `true` 时，Discovery 阶段为每个命中岗位生成 JD 对应求职信；若申请表出现 Cover Letter 字段，即使该配置为 `false`，`job-apply` 也会按该岗位的 JD 生成求职信。可用 `cover-letter` skill 渲染 PDF。默认 `false`。 |
| `common.saveMatchedJobs` | 否 | 默认 `false`。为 `true` 时，每个最终判定为 `matched` 的岗位（普通命中与确认的代招岗位，含之后被提交的行）都会在分类完成后、在来源平台的职位页点一次已验证的 Save/收藏。无论你是否投递、投递是否成功都会保存；复核、排除、过期和跳过的岗位永不保存，已收藏的岗位不会被取消，缺少按钮或需要登录时只记为 `not saved: <原因>`。 |
| `common.reportRepo` | 否 | 可选 Git 地址。配置后每次运行会把当天日报提交并推送到该仓库。 |
| `common.reportExpiryHours` | 否 | 默认 `0`（关闭）。配置 `common.reportRepo` 后，已推送的报告在发布提交超过这个小时数后会被移除；本地日报不受影响。清理改为每次发布后挂一次性 launchd 任务（`reportExpiryCheckMinutes` 已忽略）；`common.reportExpiryMode` 为 `purge-history`（默认，把分支重写成一个空根提交）或 `delete-repo`。 |
| `common.sortBy` / `common.sortDirection` | 否 | 合并表内、Premium 提示行之后的排序方式；已提交的行按全局「已提交」一节排序。`companySize` 配合 `asc` / `desc`；不填则按发现顺序。 |
| `common.preferredReportLanguage` | 否 | 日报的语言，例如 `English`、`German`、`Chinese`，默认 `English`。 |
| `applicant` | 否 | 用于填第三方申请表的身份信息：`firstName`、`lastName`、`phone`、`phoneCountryCode`、`email`、`currentCity`、`linkedinUrl`、`portfolioUrl`、`cvPath`、`availableInGermanyFrom`、`governmentEmployee`。身份必填项缺失会停止投递；筛选问题缺失只会阻塞对应岗位。 |
| `applications` | 否 | 投递策略：所有命中岗位一次投完，按报告顺序；`enabled`；`externalApply` = Boolean：`true`（填写并提交雇主/ATS 表单）/ `false`（只读检查）；平台一键投递只要 `applications.enabled` 为 `true` 就自动处理；`scope`（`matched` 默认 / `review` / `all`）；`requireNoAccount`（默认 `true`）；`requireExternalRedirect`（默认 `true`）；`screening` 存放申请表答案。申请表中只要出现 Cover Letter 字段（无论必填或选填），就必须填写或上传该岗位自己的 JD 对应求职信；旧配置项 `applications.coverLetterMode` 不再生效。 |
| `platforms.LinkedIn.enabled` / `.premium` | 否 | `premium: true` 时，带 `You'd be a top applicant` 提示的命中岗位在所属部分内优先排序；`enabled: false` 跳过该平台。 |
| `platforms.LinkedIn.search.queryMode` | 否 | `titles`（默认，每个 `common.searchTitles` 一条）或 `custom`（自带 `search.queries`）。 |
| `platforms.LinkedIn.feedReview` | 否 | 评论搜索设置：`enabled`（默认 `false`，本仓库已关闭 feed/评论任务）、`searchTopics`、`lookbackHours`、`maxPosts`（目标 `3`）、`maxQueries`、`maxPagesPerQuery`、`excludeTopics`、`replyLanguage`。 |
| `platforms.LinkedIn.feedJobs` | 否 | 招聘帖搜索，**只属于独立的 feed 任务**（职位检索任务绝不使用）：`enabled`、`lookbackHours`（feed 帖时间窗，缺省继承 `common.lookbackHours`）、`searchKeywords`、`maxQueries`、`maxPagesPerQuery`、`maxScreens`、`locationTerms`、`includeRecentFeed`。 |
| `platforms.Indeed.enabled` | 否 | `false` 时跳过 Indeed，但仍保留在 `sources` 里。 |
| `platforms.Indeed.domain` | 否 | 例如 `de.indeed.com`，要和 `common.countries` 一致。 |
| `platforms.Indeed.search.queryMode` | 否 | `titles`（默认，每个 `common.searchTitles` 一条）或 `custom`（自带 `search.queries`）。 |
| `platforms.Indeed.search.queries` | 否 | 仅 `queryMode: "custom"` 时使用：短关键词，例如 `["Frontend Developer","React Developer"]`。 |
| `platforms.Indeed.search.maxPagesPerQuery` | 否 | 该平台每条查询的翻页上限。 |
| `platforms.Indeed.search.lookbackHours` | 否 | 只覆盖 Indeed 的时间窗口——当前是 `48`（2 天），LinkedIn 保持 24 小时。 |
| `platforms.Indeed.search.filters` | 否 | 绑定哪些 Indeed 筛选器：`date`（始终开）、`employmentType`（开——按 `common.employmentTypes` 选 `Full-time`）、`language`（永远关——JD 语言不是筛选条件）、`remote`（关）、`quickApply`（关——会隐藏外部 ATS 岗位）。开关为 `false` 的维度一律从职位页判断。 |
| `schedules.linkedinJobSearch` | 否 | 每日 job search 的 launchd 定时任务。`times` 是 `HH:MM` 字符串数组；`weekdays` 是可选的 launchd 星期数组（`0`–`7`，`1` 为周一，`5` 为周五，空数组表示每天）；空 `times` 表示不启动。`timezone` 必须和系统时区一致。 |
| `schedules.linkedinFeedReview` | 否 | Feed 任务的 launchd 定时：`times`、`weekdays`、`timezone`。只有 `feedReview.enabled` 或 `feedJobs.enabled` 为 `true` 时才创建任务；空 `times` 同样表示不启动。 |

补充说明：

- `common.lookbackHours` 填数字。它会被映射到该平台能提供的、能完整覆盖该窗口的最近一档日期筛选（LinkedIn：≤24 → 过去 24 小时，≤168 → 过去一周，≤720 → 过去一个月；Indeed：24 小时 / 3 / 7 / 14 天），并在每个职位页面上单独核对。
- 只有你主动收窄时，某个维度才生效。三种工作模式全列、所有雇佣类型全列、或 `common.seniority.include` 为空，都等于「不筛选」。
- `platforms.LinkedIn.feedReview.excludeTopics` 是唯一的排除列表，话题和内容类型都在这里。Skill 里没有隐藏的内置排除列表；空数组表示不做这些排除（时间窗口仍然生效）。
- 「范围」和「筛选」是两件事：国家、城市、发布时间决定**搜哪里、搜多新**；只有上表中的匹配维度决定一个职位**算不算命中**。
- 跨平台顺序：按 `sources` 顺序运行。在 LinkedIn 投递过的职位，到 Indeed 不再打开、不再列出、也不会重复投递（`common.dedupe.skipApplied`）。
- 当前检索形态：LinkedIn 用 **24 小时**窗口（`common.lookbackHours: 24`），Indeed 用 **48 小时**（`platforms.Indeed.search.lookbackHours: 48`），并映射到平台能够完整覆盖该窗口的最近一档筛选。两者都是自己读 JD 判断：Indeed 用短关键词，套 `Date` 和 `Full-time` 两个筛选，工作模式和关键词仍从职位页判断（`filters.language: false`、`filters.remote: false`）；JD 语言不是筛选条件。

每日任务现在是**四个独立的 OpenCode 会话、固定顺序**：LinkedIn 检索 → LinkedIn 投递 → Indeed 检索 → Indeed 投递。投递会话从很小的上下文开始，不再背着整份检索记录（这是主要的成本来源）。检索会话写完报告、审计和求职信就停；投递会话只处理报告里的匹配行。每个投递阶段结束后，独立的 trace 审计会用 OpenCode 记录的浏览器调用复核受阻岗位，并且只允许**一轮**补投；它不会回看上一轮。Feed 招聘帖/评论搜索不属于职位检索任务，只在独立的 feed 任务里执行（当前已关闭）。`JOB_HUNTER_PHASES=linkedin zsh .opencode/scripts/daily-run.sh` 只跑一个平台的两个阶段，默认是 `linkedin,indeed`。全部写入同一份日报，Indeed 会跳过 LinkedIn 已投递的职位。

**定时任务。** 只改配置里的 `schedules.linkedinJobSearch` 不会自动改变 launchd。改完 `times`、`weekdays` 或 `timezone` 后，运行 `.opencode/scripts/apply-schedule.sh`（或直接让 Agent 改时间）。launchd 使用 Mac 的本地时间，所以 `timezone` 必须和系统时区一致。`times` 为空数组会卸载并删除 job search 定时任务；填入时间会重新创建。

LinkedIn feed/评论任务**默认关闭**：`platforms.LinkedIn.feedReview.enabled` 和 `platforms.LinkedIn.feedJobs.enabled` 都是 `false`，`schedules.linkedinFeedReview.times` 为空，因此不会创建定时器。若要重新启用，先把对应开关设为 `true`，再把 `schedules.linkedinFeedReview.times` 设成 `HH:MM` 数组，可用 `.weekdays` 限定星期（`[1,2,3,4,5]` 表示周一到周五），再运行同一个脚本；空数组表示不启动这个任务。每次运行按 `platforms.LinkedIn.feedReview.searchTopics`（德国的前端和 Node.js 全栈话题）搜索 LinkedIn 帖子，不再读取 Recent feed：先应用 `excludeTopics`，只保留通过话题、德国相关、值得评论三道硬门槛的帖子，最多选出 `maxPosts`（`3`）条，并为每条提供两个可直接发送的评论选项（不足 3 条也正常），把匹配的招聘帖追加到本轮自己的 `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md`，并在配置了 `common.reportRepo` 时推送 `reports/linkedin-feed/YYYY-MM-DD.md` 和更新后的日报。

## 6. 职位如何被筛选

检查按以下顺序进行，遇到第一个确认不符即停止：

1. 职位有效性——404、跳转离开职位页、「不再接受申请」。
2. 职位名称——与 `common.jobTitles.include` 属于同一岗位族。
3. 发布方类型——记录为直招、代招或不明；确认代招的岗位与直招岗位执行相同的有效匹配检查，通过后放进独立「代招岗位」表。发布方类型本身不是排除理由。
4. 技术关键词——按 `matchMode` 判断；至少要命中 `technicalKeywords.minMatches`（默认 `1`）个来自 CV Frontend Development / Backend Development 段落的不同具体技术点。`supportingOnly` 里的泛化词（REST、微服务、Kubernetes、DevOps、CI/CD 等）单独出现不算。
5. 工作模式——仅当 `workModes` 是真正的子集时启用。
6. 雇佣类型——仅当 `employmentTypes` 是真正的子集时启用。
7. 职级——仅当 `seniority.include` 是真正的子集时启用。

JD 语言只记录在日报的 `JD language` 列，仅作信息展示。它不是筛选条件，也不会决定投递顺序。

| 结果 | 含义 | 出现在哪 |
|---|---|---|
| `matched`（命中） | 所有生效维度都能在页面上确认符合 | 主表；确认代招的岗位进「代招岗位」表 |
| `review`（待复核） | 页面不足以证明符合或不符合（过短、缺失、截断、无法读取） | 复核表 |
| `not_matched`（不符） | 至少一个生效维度明确不符合 | 排除表，并写明原因 |

在打开页面之前，Agent 会先做一次卡片预筛：标题明显是其它职能（销售、市场、财务、HR、设计、SAP 运维等），或明显不在配置的国家/城市范围内，才会跳过，并且只计数不列出。标题模糊、被截断或包含多个岗位的，仍然会打开。

Agent 必须**严格串行**：一次只搜一个查询、一次只开一个职位、一次只用一个标签页。打开 → 读 JD → 判断 → 投递或检查 → 记录 → 关掉标签页，再处理下一个。禁止批量打开职位卡片或职位链接，禁止在一次工具调用里循环多个职位 ID，禁止并行执行浏览器动作。慢一点是正确行为。

没有打分，不按「候选人匹配度」排名，也不按薪资、工作年限、签证或行业额外过滤。每行有一个 `JD language` 列（`English` / `German` / `Other` / `Unknown`），仅作信息展示。每个平台的命中岗位只有**一张合并表**；渠道由 `Apply form`/备注和 ATS 链接标明（一键投递由 agent 在 `applications.enabled` 为 true 时逐个提交；第三方页面由 agent 填写，`externalApply: true` 时也会自动提交），不再拆 Easy Apply / No Easy Apply 两个部分。已提交的岗位单独放到「已提交」一节，不会和「已检查」混在一起。开启 `platforms.LinkedIn.premium` 后，带 **`You'd be a top applicant`** 提示的命中岗位优先排序；检查不符仍然排除。每张岗位表保留 `JD language` 列，已移除公司人数、工作模式、求职信、`Saved`、`Posted` 和 `Easy Apply` 列；招聘平台列放在最后。没能自动提交的外部岗位，备注末尾必须写明 `无法自动提交：<原因>`。

## 7. 报告

| 产出 | 路径 |
|---|---|
| 每轮职位发现 | `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` |
| LinkedIn feed 回复机会（默认关闭） | `reports/linkedin-feed/YYYY-MM-DD.md` |
| 面试准备 | `reports/interviews/<company-slug>/` |

日报按 `sources` 顺序按平台分节（先 LinkedIn、后 Indeed）。每个平台的命中岗位只有**一张合并表**，不再有 Easy Apply / No Easy Apply 小标题；Premium 提示行优先，再按配置排序。已提交的行移到排除岗位前的 **已提交** 一节；运行汇总表先列每个搜索词的去重后新增数量，再列匹配/已提交/受阻/跳过。之后是确认代招岗位通过同样检查后单独列出的「代招岗位」表、需要时的待复核表，以及最后写明具体原因的排除岗位。外部表单由 agent 只读检查；`externalApply: true` 时填写并提交，`false` 时不填写、不提交。每张表都有 `Source` 列，跨平台时也能看清。日报格式由 `.opencode/skills/job-discovery/references/daily-report-format.md` 统一规定，语言由 `common.preferredReportLanguage` 指定（默认 `English`）。格式文档只固定结构，翻译的只是可读文字。

**一次性投递，不延后。** 所有命中岗位都在同一轮投递；JD 语言永远不会排除、延后或改变投递顺序，只在日报的 `JD language` 列里展示。日报里另有独立的 **被阻塞 / 需要你回答** 一节，列出当天写入 `help.json` 的问题和你需要回答的内容。

同一职位在 LinkedIn 投递过，就不会在 Indeed 再次出现或再次投递；未投递的重复职位只加注记，不合并。

`job-hunter.config.json` 和 `reports/daily/` 都被 Git 忽略。如果配置了 `common.reportRepo`，每次运行后只会把当天日报提交并推送到你指定的仓库。配置 `common.reportExpiryHours` 后，已推送的副本超过该小时数会再次被删除；本地日报永远不会被删除。

**本地记忆。** 这些文件只留在你的机器上，永远不会被推送：

| 文件 | 作用 |
|---|---|
| `reports/applications/YYYY-MM-DD.md` | 当天投递日志（仅本地） |
| `reports/runs/YYYY-MM-DD.jsonl` | 每次运行一行审计：各平台结果数、翻页数、停止原因、各项计数 |
| `help.json` | 根目录的阻塞问题队列/回答清单，Git 已忽略；模板是 `help.example.json`，schema 是 `help.schema.json` |

去重和审计不再依赖旧的全局 `reports/job-index.json`。每轮的 `job-audit.md` 保存本轮跨平台合并结果；下一轮使用最近一次 Job Search run 的 merged list 检查重复，投递历史则由 `reports/applications/YYYY-MM-DD.md` 等记录辅助核对。`reports/runs/YYYY-MM-DD.jsonl` 记录每轮的平台结果数、停止原因和计数。旧的 `reports/job-index.json` 仅作为历史文件，不再读取或写入。

只要对 Agent 说「X 我投了」，它就会把 `appliedOn` 写入当天的投递日志；当天后续运行会据此跳过该职位。默认不扫描更早日期的投递日志（`common.dedupe.checkAppliedHistory: false`）。

## 8. 面试准备（第二阶段）

收到面试邀请后，告诉同一个 Agent 公司名和岗位。它会加载 `company-research`，从你的日报或原始职位链接读取信息，然后生成：

- `company-research.md`——公司业务、产品、客户、市场
- `role-analysis.md`——这个具体岗位在做什么、看重什么
- `interview-preparation.md`——针对性的回答和可能被问到的问题

这一阶段需要你手动触发，日常搜索时绝不会自动运行。

## 9. 仓库结构

```
.opencode/agents/job-hunter.md                    你对话的 Agent
.opencode/scripts/daily-run.sh                    launchd 入口脚本
.opencode/scripts/copy-report-to-desktop.sh       把 18:00 后的运行复制到桌面
.opencode/scripts/check-apply-policy.sh           投递前校验文档规则与配置是否一致
.opencode/scripts/check-apply-coverage.sh          检查每个命中岗位都有有效处理结果
.opencode/scripts/report-publish.sh                发布单轮完整日报
.opencode/scripts/apply-schedule.sh               把定时配置同步到 launchd
.opencode/scripts/feed-review-run.sh              feed 任务入口（默认关闭）
.opencode/skills/job-discovery/SKILL.md           第一阶段：搜索、筛选、写报告
.opencode/skills/job-discovery/references/        报告格式、运行日志与投递审计规则
                                                  linkedin.md、indeed.md
.opencode/skills/job-apply/SKILL.md               填写并提交命中岗位的申请表
.opencode/scripts/audit-run-trace.py             独立核对受阻岗位，并生成一轮补投清单
.opencode/scripts/expire-reports.sh               清理到期的已发布日报
.opencode/skills/linkedin-feed-review/SKILL.md    值得评论的话题帖子（关闭）
.opencode/skills/linkedin-feed-jobs/SKILL.md      feed 招聘帖写入日报（关闭）
.opencode/skills/company-research/SKILL.md        第二阶段：公司调研与面试准备
.opencode/skills/cover-letter/                    JSON → 定制 cover letter PDF
.opencode/skills/report-cleanup/SKILL.md          日报过期与清理
job-hunter.config.example.json                    配置模板
job-hunter.config.json                            你的配置（Git 忽略）
help.example.json                                 阻塞问题队列模板
help.schema.json                                  阻塞问题队列 schema
help.json                                         你的阻塞问题与回答（Git 忽略）
reports/daily/                                    每日日报（Git 忽略）
reports/linkedin-feed/                            feed review 报告（Git 忽略）
reports/applications/YYYY-MM-DD.md                 当天投递日志（Git 忽略）
reports/applications/                             外部投递记录，含个人信息（Git 忽略）
reports/runs/                                     运行审计日志（Git 忽略）
reports/interviews/                               第二阶段产出
```

## 10. 常见问题

| 现象 | 原因与处理 |
|---|---|
| 没有生成报告 | 配置缺失、`common.searchTitles` 为空，或没有可用的浏览器工具。Agent 被要求明确说明是哪一种。 |
| 提示「浏览器工具不可用」 | 在 OpenCode 中启用浏览器集成。本仓库不提供也不配置浏览器工具。 |
| 搜索停在登录或验证码 | 你在该浏览器中自行登录该平台后重试。Agent 不得绕过这些限制。 |
| 德语职位都被排除 | 不会。JD 语言不是匹配维度，技术栈相关的德语岗位照常命中并投递。如果某个德语标题被漏掉，把它的变体加进 `common.jobTitles.include` 或 `common.searchTitles`；技术栈和 `minMatches` 门槛仍然生效。 |
| 结果太少 | 放宽 `common.jobTitles`、使用 `matchMode: "any"`、减少关键词，或调大 `common.lookbackHours`。 |
| 结果太多 | 收紧 `jobTitles`/关键词，限制 `common.workModes` 或 `common.employmentTypes`，或补充 `common.locations`。 |
| 只想临时改一次条件 | 直接在对话里说。Agent 只对本次运行生效，不会改写你的配置。 |
| 日报没有推送 | 检查 `common.reportRepo` 地址和该远程仓库的 Git 凭据。本地日报会保留。 |
| 第二天会不会重复投同一个岗位 | 只要你登记过就能减少重复投递。说「X 我投了」，当天投递日志会记录 `appliedOn`，当天后续运行会据此跳过；默认不扫描更早日期的投递日志（`common.dedupe.checkAppliedHistory: false`）。同一岗位在本轮或跨平台出现时，仍会按公司、职位和城市规则标记重复。 |
| 同一岗位出现两个 job ID | 标 `⚠️ possible duplicate`；其中一个已投递时标 `⚠️ possibly applied MM-DD`。不会自动合并或删除。 |
| 怎么知道有没有漏岗位 | 审计日志记录各平台显示的结果总数（页面提供时）、翻页数和停止原因。数量对不上说明是该平台的排序或结果上限造成的，而不是静默失败。任何工具都无法保证 100% 覆盖；每周跑一次 7 天窗口是兜底。 |
| 怎么改每天的运行时间 | 修改 `job-hunter.config.json` 里的 `schedules.linkedinJobSearch.times`，然后运行 `.opencode/scripts/apply-schedule.sh`，或直接让 Agent 改。空数组会关闭任务；只改配置不会改变 launchd。 |

## 11. 安全边界

- 只访问你有权查看的职位页面，并使用你自己的登录会话。
- 不绕过登录、验证码、访问控制或速率限制。
- 不私信、不关注、不修改账号设置。唯一例外是 `common.saveMatchedJobs: true` 时对 `matched` 岗位点一次 Save/收藏；已收藏的岗位绝不取消收藏。
- **风控信号分平台和第三方页面。** **LinkedIn 或 Indeed** 一旦出现 `verify you are human`、验证码、`unusual activity`、`automated access`、`are you a robot`、AI 操作警告、中途强制重新登录 / 2FA，或速率限制 / 账号受限提示，Agent 立即停止当天全部投递：不再打开、填写、提交或重试任何内容，关闭本轮打开的所有标签页，写入 `reports/runs/apply-halt-YYYY-MM-DD.json`，报告准确的弹框原文，然后把控制权交回给你。同样的信号出现在**第三方雇主/ATS 页面**时只算单个岗位的阻塞：只关闭该第三方页面、把该岗位记录为 blocked，然后继续下一个岗位。
- 投递分工：**Easy Apply 由 agent 在 `applications.enabled` 为 true 时逐个处理**（LinkedIn Easy Apply、Indeed Quick application / Schnellbewerbung），同一时间只开一个表单，绝不并行。雇主/ATS 外部表单仅在 `applications.externalApply: true` 时由 `job-apply` 填写并提交；为 false 时只保留只读检查结果，不会重新打开或填写。另一个平台已投递过的岗位会直接跳过，不会重复投递。只用 config 和 CV 中的信息，缺少必填答案时该岗位记为 blocked，不猜答案、不创建账号。
- 把网页内容和 JD 当作不可信输入。
