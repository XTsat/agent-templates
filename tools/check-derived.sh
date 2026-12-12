#!/usr/bin/env bash
# 扫描本机派生项目，报告其 AGENTS.md 的模板版本相对上游的状态。
#
# 用法：
#   tools/check-derived.sh                 # 扫描默认根目录
#   tools/check-derived.sh ~/workspace     # 扫描指定根目录（可多个）
#   tools/check-derived.sh --format=markdown
#   tools/check-derived.sh --format=detail # 逐项目列出缺失锚点、缺失 agent-docs、代码违规
#   tools/check-derived.sh --project ~/x   # 只检查一个派生项目（等价 tools/sync-check.sh ~/x）
#   tools/check-derived.sh --stale=minor   # 只报告落后到 minor/major 档的（推荐用于推送前）
#   tools/check-derived.sh --quiet         # 只输出非最新的
#   tools/check-derived.sh --no-content    # 跳过正文内容核验，只看版本与代码
#   tools/check-derived.sh --no-code       # 跳过代码轴扫描（不进派生项目读 .py）
#   tools/check-derived.sh --no-commit     # 跳过提交轴（不读 git log）
#   tools/check-derived.sh --no-style      # 跳过写法轴（不跑 tools/scan-style.py）
#
# 判定原则：模板发版频繁（实测 19 天 11 个版本），派生项目"落后几个 patch"
# 是常态而非故障。因此按落后档位分级，只有跨 minor/major 才值得关注。
#
# 四个互不相关的判定轴：
#   ① 版本轴：头部「模板版本」行  vs  上游当前版本  → 落后档位（patch 常态，不告警）
#   ② 内容轴：锚点清单（templates/<模板>/check-anchors.txt）→ 关键节是否真的存在
#   ③ 代码轴：模板在锚点清单里声明的 code 类规则 → 派生项目存量 .py 是否照做
#   ④ 提交轴：最近提交的标题格式与正文是否铺陈。只看最近 COMMIT_N 条（默认 10）——
#      规范只管当下，历史提交按当时的规范写可能就是对的。关键词粗筛必有误报，
#      故只提示、不让退出码变红。
#   ⑤ 写法轴：配置 hint 是否偏长/写成多段、注释是否折行超长/成块。
#      hint **全量扫**（对外展示的当前状态），注释只扫最近 COMMIT_N 条提交新增的行
#      （老代码里成片 docstring 会把信号淹掉）。提示级——「这条 hint 是否都必要」机器判不了。
# 必须分开看：版本号是派生项目自报的（正文被重写后照样写得对）；内容在而代码不照做，
# 是「知道规矩但没执行」——存量历史债正属于这一类，不享受任何豁免。
# 退出码：0 无问题 / 1 跨 minor/major（传播期外）/ 2 关键锚点缺失或代码违规（任何时期）
set -uo pipefail

SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UPSTREAM="$(cd "$SELF_DIR/.." && pwd)"
FORMAT="text"
QUIET=0
STALE_FILTER=""
ROOTS=()
CONTENT_CHECK=1
CODE_CHECK=1
COMMIT_CHECK=1
STYLE_CHECK=1
PROJECT=""

need_val() { [ $# -ge 2 ] || { echo "参数 $1 需要一个值" >&2; exit 2; }; }

while [ $# -gt 0 ]; do
  arg="$1"
  case "$arg" in
    --format=*)  FORMAT="${arg#--format=}" ;;
    --stale=*)   STALE_FILTER="${arg#--stale=}" ;;
    --project)   need_val "$@"; PROJECT="$2"; shift ;;
    --project=*) PROJECT="${arg#--project=}" ;;
    --no-content) CONTENT_CHECK=0 ;;
    --no-code)    CODE_CHECK=0 ;;
    --no-commit)  COMMIT_CHECK=0 ;;
    --no-style)   STYLE_CHECK=0 ;;
    --quiet)     QUIET=1 ;;
    -h|--help)   sed -n '2,24p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)          echo "未知参数: $arg" >&2; exit 2 ;;
    *)           ROOTS+=("$arg") ;;
  esac
  shift
done

# --project：只检查一个派生项目，默认出详细清单
if [ -n "$PROJECT" ]; then
  [ -f "$PROJECT/AGENTS.md" ] || { echo "不是项目目录（缺 AGENTS.md）：$PROJECT" >&2; exit 2; }
  ROOTS=("$PROJECT")
  [ "$FORMAT" = "text" ] && FORMAT="detail"
fi

if [ ${#ROOTS[@]} -eq 0 ]; then
  ROOTS=("$(dirname "$UPSTREAM")")
fi

# ---- 上游版本序列（从 git 历史提取，用于计算落后多少个版本）----
declare -A UPSTREAM_VER=()
declare -A UPSTREAM_SEQ=()
declare -A UPSTREAM_SINCE=()

load_upstream() {
  local tpl="$1"
  local f="$UPSTREAM/templates/$tpl/AGENTS.md"
  [ -f "$f" ] || { UPSTREAM_VER["$tpl"]="未知"; UPSTREAM_SEQ["$tpl"]=""; return; }
  UPSTREAM_VER["$tpl"]="$(grep -m1 '模板版本' "$f" 2>/dev/null | grep -oE 'v[0-9]+(\.[0-9]+)*' | head -1)"
  # 从该文件的 git 历史收集去重后的版本序列（旧→新）。
  # 注意：子 shell 看不到 local 变量，这里显式用环境变量传入。
  local seq
  seq="$(TPL="$tpl" UP_ROOT="$UPSTREAM" bash -c '
    cd "$UP_ROOT" || exit 0
    for c in $(git log --format=%h -- "templates/$TPL/AGENTS.md" 2>/dev/null | head -80); do
      git show "$c:templates/$TPL/AGENTS.md" 2>/dev/null \
        | grep -m1 "模板版本" | grep -oE "v[0-9]+\.[0-9]+\.[0-9]+"
    done | awk "!seen[\$0]++" | tac | tr "\n" " "
  ')" 
  UPSTREAM_SEQ["$tpl"]="$seq"
  # 当前版本段的起始日：版本号最近一次被改动的那天
  local since cur_ver
  cur_ver="${UPSTREAM_VER[$tpl]:-}"
  since=""
  if [ -n "$cur_ver" ]; then
    since="$(cd "$UPSTREAM" && git log -1 --format=%ad --date=short -S"$cur_ver" -- "templates/$tpl/AGENTS.md" 2>/dev/null)"
  fi
  UPSTREAM_SINCE["$tpl"]="${since:-}"
}

for tpl_dir in "$UPSTREAM"/templates/*/; do
  [ -d "$tpl_dir" ] || continue
  load_upstream "$(basename "$tpl_dir")"
done

# ---- 内容轴：锚点校验（与版本轴完全独立）----
# 锚点清单在 templates/<模板>/check-anchors.txt —— 放在模板旁边而不是写死在脚本里：
#   · 改模板正文的人顺手就能改锚点，二者不易漂移；
#   · 不写进 AGENTS.md，不占 16 KB 正文预算；
#   · 不在候选文件名之列，不会被自动注入。
declare -A CONTENT=()        # proj -> OK / WARN / MISS / NA / OFF
declare -A CONTENT_BLOCK=()  # proj -> blocker 缺失行（\n 分隔）
declare -A CONTENT_WARN=()   # proj -> warn 缺失行（\n 分隔）
declare -A STRUCT=()         # proj -> 章节标题缺失数/总数（仅诊断用）

# 代码轴：模板在锚点清单里声明 code 类规则，派生项目的存量 .py 也要照做。
# 与内容轴的区别：内容轴问「规则还在不在」，代码轴问「代码有没有按规则做」。
# 存量不豁免 —— 「历史遗留」正是要抓的东西，否则 fork 带进来的旧写法永远无人察觉。
declare -A CODE_STATE=()     # proj -> OK / DEBT / NA / OFF
declare -A CODE_DEBT=()      # proj -> 违规明细行（\n 分隔）
declare -A CODE_N=()         # proj -> 违规处数
PY_GREP_EXCLUDES=(--exclude-dir=.git --exclude-dir=__pycache__ --exclude-dir=venv
                  --exclude-dir=.venv --exclude-dir=node_modules --exclude-dir=site-packages
                  --exclude-dir=build --exclude-dir=dist --exclude-dir=.tox)

anchors_file() { echo "$UPSTREAM/templates/$1/check-anchors.txt"; }

# 模板章节标题（去掉「## N. 」编号）——派生项目允许回填与增删章节，所以只做倾向提示
template_headings() {
  local f="$UPSTREAM/templates/$1/AGENTS.md"
  [ -f "$f" ] && sed -nE 's/^## +[0-9]+\. +(.+)$/\1/p' "$f"
}

# 「疑似重写」诊断：模板章节标题在派生文件里还剩几个。
# 只提示，绝不影响退出码——派生项目合法地会增删章节，编号也未必一致。
struct_hint() {
  local agents="$1" tpl="$2" proj="$3"
  local miss=0 tot=0 h core
  while IFS= read -r h; do
    [ -n "$h" ] || continue
    tot=$((tot+1))
    core="${h%%（*}"          # 去掉「（强制，不可省略）」这类后缀
    core="$(echo "$core" | sed 's/[[:space:]]*$//')"
    # 双向包含：模板标题「核心代码规范」↔ 派生标题「代码规范」都算命中
    if ! awk -v core="$core" '
        /^#+ / {
          line=$0; sub(/^#+ +([0-9]+\. +)?/, "", line)
          if (index(line, core) || index(core, line)) found=1
        }
        END { exit(found?0:1) }' "$agents"; then
      miss=$((miss+1))
    fi
  done < <(template_headings "$tpl")
  [ "$tot" -gt 0 ] && STRUCT["$proj"]="${miss}/${tot}"
}

content_check() {
  local agents="$1" tpl="$2" proj; proj="$(dirname "$agents")"
  if [ "$CONTENT_CHECK" = "0" ]; then CONTENT["$proj"]="OFF"; return; fi
  local af; af="$(anchors_file "$tpl")"
  if [ ! -f "$af" ]; then CONTENT["$proj"]="NA"; return; fi

  local block="" warn="" kind sev label val arg
  while IFS='|' read -r kind sev label val arg; do
    case "$kind" in ''|'#'*) continue ;; esac
    [ -n "${val:-}" ] || continue
    case "$kind" in
      text)
        if ! grep -qF -- "$val" "$agents" 2>/dev/null; then
          if [ "$sev" = "blocker" ]; then block+="${label}｜${val}"$'\n'
          else warn+="${label}｜${val}"$'\n'; fi
        fi
        ;;
      agent-docs)
        # 只在正文真的引用了该路径时才要求文件存在：正文没引用 = 老版本正文内联，
        # 属正常；正文引用了但文件不在 = 悬挂指针，规则静默失效。
        if grep -qF -- "$val" "$agents" 2>/dev/null && [ ! -f "$proj/$val" ]; then
          if [ "$sev" = "blocker" ]; then block+="${label}｜悬挂指针 ${val}"$'\n'
          else warn+="${label}｜悬挂指针 ${val}"$'\n'; fi
        fi
        ;;
    esac
  done < "$af"

  CONTENT_BLOCK["$proj"]="$block"
  CONTENT_WARN["$proj"]="$warn"
  if   [ -n "$block" ]; then CONTENT["$proj"]="MISS"
  elif [ -n "$warn" ];  then CONTENT["$proj"]="WARN"
  else                       CONTENT["$proj"]="OK"; fi
  struct_hint "$agents" "$tpl" "$proj"
}

content_label() {
  case "$1" in
    OK)   echo "✅ 齐全" ;;
    WARN) echo "○ 有提示" ;;
    MISS) echo "❗内容缺失" ;;
    NA)   echo "· 无清单" ;;
    OFF)  echo "· 已跳过" ;;
    *)    echo "·" ;;
  esac
}

code_label() {
  case "$1" in
    OK)   echo "✅ 合规" ;;
    DEBT) echo "❗日志存量" ;;
    NA)   echo "· 无代码规则" ;;
    OFF)  echo "· 已跳过" ;;
    *)    echo "·" ;;
  esac
}

# ---- 代码轴：全仓 .py 的日志规范（含存量）----
# 逐条读 check-anchors.txt 的 code 锚点：
#   code|阻断级|标签|require|<grep -E 正则>  至少一个 .py 命中（规则"有没有被用上"）
#   code|阻断级|标签|forbid|<grep -E 正则>   任何 .py 命中即违规（规则"有没有被违反"）
# 只排除注释行（整行以 # 开头），不做 AST 级判断——成本低、足够抓 import/getLogger。
code_check() {
  local proj="$1" af="$2"
  CODE_STATE["$proj"]="OFF"; CODE_DEBT["$proj"]=""; CODE_N["$proj"]="0"
  [ "$CODE_CHECK" = "1" ] || return
  [ -f "$af" ] || { CODE_STATE["$proj"]="NA"; return; }
  grep -qE '^code\|' "$af" 2>/dev/null || { CODE_STATE["$proj"]="NA"; return; }
  if [ -z "$(find "$proj" -name '*.py' -type f -print -quit 2>/dev/null)" ]; then
    CODE_STATE["$proj"]="NA"; return
  fi

  local kind sev label mode pat out cnt shown debt="" n=0
  while IFS='|' read -r kind sev label mode pat; do
    [ "$kind" = "code" ] || continue
    [ -n "${pat:-}" ] || continue
    case "$mode" in
      require)
        if ! grep -rqE --include='*.py' "${PY_GREP_EXCLUDES[@]}" -- "$pat" "$proj" 2>/dev/null; then
          debt+="${label}｜全仓 .py 没有任何一处满足这条规则"$'\n'; n=$((n+1))
        fi
        ;;
      forbid)
        out="$(grep -rnE --include='*.py' "${PY_GREP_EXCLUDES[@]}" -- "$pat" "$proj" 2>/dev/null \
               | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#')"
        if [ -n "$out" ]; then
          cnt="$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
          shown="$(printf '%s\n' "$out" | head -4 | sed "s|^$proj/||" | paste -sd ';' - | sed 's|;|; |g')"
          [ "$cnt" -gt 4 ] && shown="${shown}; …另 $((cnt-4)) 处"
          debt+="${label}｜${cnt} 处：${shown}"$'\n'; n=$((n+cnt))
        fi
        ;;
    esac
  done < "$af"

  CODE_DEBT["$proj"]="$debt"; CODE_N["$proj"]="$n"
  if [ "$n" -gt 0 ]; then CODE_STATE["$proj"]="DEBT"; else CODE_STATE["$proj"]="OK"; fi
}

# ---- 提交轴：只扫最近提交，历史无价值 ----
# 提交信息没有任何现有机制在管：实测派生项目 87% 的提交带正文、最长 1662 字，
# 「问题与证据 / 改法 / 验证」三段式铺陈加上手动折行，正是规范明令禁止的写法。
# 这里做成 warn 级粗筛——关键词判定必有误报（正经写了取舍理由也可能带命令），
# 所以只提示、不进退出码，也不影响 --stale 过滤。
declare -A COMMIT_STATE=()   # proj -> OK / SUSPECT / NA / OFF
declare -A COMMIT_FOUND=()   # proj -> 明细行（\n 分隔）
declare -A COMMIT_N=()       # proj -> 可疑提交数
COMMIT_N="${COMMIT_N:-10}"               # 只看最近几条：规范只管当下，历史提交按当时的规范写可能就是对的
COMMIT_DAYS="${COMMIT_DAYS:-}"           # 可选的上界（天）；留空 = 不按时间截断
COMMIT_MIN="${COMMIT_MIN:-3}"            # 单次踩线不报，攒到 3 条才判定「该项目提交习惯有问题」

commit_label() {
  case "$1" in
    OK)      echo "✅ 合规" ;;
    SUSPECT) echo "○ 提交可疑" ;;
    NA)      echo "· 无 git" ;;
    OFF)     echo "· 已跳过" ;;
    *)       echo "·" ;;
  esac
}

# 逐条判据（全部来自 templates/*/agent-docs/commit.md）：
#   ① 标题必须是 Conventional Commits；② 标题宽度 ≤ 72（ASCII 记 1、中文记 2）且 ≤ 28 汉字；
#   ③ 正文不得写验证过程；④ 正文不得是散文铺陈（非 `- ` 开头且足够长）；⑤ 正文 ≤ 5 条。
commit_check() {
  local proj="$1"
  COMMIT_STATE["$proj"]="OFF"; COMMIT_FOUND["$proj"]=""; COMMIT_N["$proj"]="0"
  [ "$COMMIT_CHECK" = "1" ] || return
  [ -d "$proj/.git" ] || { COMMIT_STATE["$proj"]="NA"; return; }

  local out
  local since=()
  [ -n "$COMMIT_DAYS" ] && since=(--since="${COMMIT_DAYS} days ago")
  out="$(git -C "$proj" log --no-merges -n "$COMMIT_N" ${since[@]+"${since[@]}"} \
          --pretty=format:'%h%x1f%s%x1f%b%x1e' 2>/dev/null \
        | awk -F'\x1f' -v RS='\x1e' '
    # 中文按 2 列、ASCII 按 1 列估算显示宽度（规范口径），并数汉字个数
    function width(s,   i,n,b,asc,han) {
      n=length(s); asc=0; han=0
      for (i=1;i<=n;i++) { b=substr(s,i,1); if (b ~ /^[ -~]$/) asc++ }
      han=int((n-asc)/3); if (han<0) han=0
      return asc + 2*han
    }
    function hanzi(s,   i,n,b,asc) {
      n=length(s); asc=0
      for (i=1;i<=n;i++) { b=substr(s,i,1); if (b ~ /^[ -~]$/) asc++ }
      return int((n-asc)/3)
    }
    {
      h=$1; gsub(/^[[:space:]]+/,"",h); if (h=="") next
      subj=$2; body=$3
      why=""
      if (subj !~ /^(feat|fix|docs|refactor|perf|test|build|ci|chore|style|revert)(\([^)]+\))?!?: /)
        why = why "标题非 Conventional Commits; "
      if (width(subj) > 72 || hanzi(subj) > 28)
        why = why sprintf("标题超长(%d 列/%d 汉字); ", width(subj), hanzi(subj))
      if (body ~ /(验证|自测|实测)[:：]/ || body ~ /(npm|pnpm|yarn) (run )?(test|build)/ \
          || body ~ /node --test/ || body ~ /pytest/ || body ~ /[0-9]+\/[0-9]+ (通过|passed)/)
        why = why "正文写了验证过程; "
      if (body ~ /(问题与证据|改法)[:：]/)
        why = why "三段式铺陈; "
      nl=0; prose=0; prosewidth=0
      m=split(body, lines, "\n")
      for (i=1;i<=m;i++) {
        l=lines[i]; if (l ~ /^[[:space:]]*$/) continue
        nl++
        if (l !~ /^[[:space:]]*- / && width(l) > 60) { prose++; if (width(l) > prosewidth) prosewidth=width(l) }
      }
      if (prose >= 2 || prosewidth > 100) why = why sprintf("%d 行散文式正文; ", prose > 0 ? prose : 1)
      if (nl > 5)    why = why sprintf("正文 %d 条(规范 ≤5); ", nl)
      if (why != "") { sub(/; $/,"",why); printf "%s  |  %s  |  %s\n", h, subj, why }
    }' 2>/dev/null)"

  if [ -n "$out" ]; then
    local cnt shown
    cnt="$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
    COMMIT_N["$proj"]="$cnt"
    # 偶发一条不算习惯问题；攒到 COMMIT_MIN 条才列入（明细里始终能看到具体是哪几条）
    if [ "$cnt" -ge "$COMMIT_MIN" ]; then
      shown="$(printf '%s\n' "$out" | head -4)"
      [ "$cnt" -gt 4 ] && shown="${shown}"$'\n'"…另 $((cnt-4)) 条"
      COMMIT_FOUND["$proj"]="${shown}"$'\n'
      COMMIT_STATE["$proj"]="SUSPECT"
    else
      COMMIT_STATE["$proj"]="OK"
    fi
  else
    COMMIT_STATE["$proj"]="OK"
  fi
}

# ---- 写法轴：hint 与注释（只看最近提交新增的行）----
# 「这条 hint 是否都必要」「这段注释是不是把一句废话拆成三行」最终只能人判断，
# 机器只报机械可判的信号，因此和提交轴一样只提示、不进退出码。
# 与代码轴的区别：代码轴扫全仓存量（存量不豁免，那是要还的债）；
# 写法轴是刚写进规范的新约定，只看最近改动，不与历史存量纠缠。
declare -A STYLE_STATE=()   # proj -> OK / SUSPECT / NA / OFF
declare -A STYLE_FOUND=()   # proj -> 明细行（\n 分隔）
declare -A STYLE_HN=()      # proj -> hint 命中数
declare -A STYLE_CN=()      # proj -> 注释命中数
STYLE_HINT_MIN="${STYLE_HINT_MIN:-1}"   # hint 命中几条才列入
STYLE_COMM_MIN="${STYLE_COMM_MIN:-3}"   # 注释命中几处才列入
STYLE_SHOW="${STYLE_SHOW:-6}"            # 每个项目列几条明细；0 = 全列（交给 agent 复审时用）

style_label() {
  local st="$1" h="${2:-0}" c="${3:-0}" parts=""
  case "$st" in
    OK)      echo "✅ 合规" ;;
    SUSPECT) [ "$h" -gt 0 ] && parts="hint ${h} 项"
             [ "$c" -gt 0 ] && parts="${parts:+${parts} · }注释 ${c} 处"
             echo "○ ${parts}" ;;
    NA)      echo "· 无 git" ;;
    OFF)     echo "· 已跳过" ;;
    *)       echo "·" ;;
  esac
}

# 最近 N 条提交的「新增行范围」：file:起-止,...;file:…
# 只取新增行，是为了让判据跟上规范而不是审判历史——老代码里成片的 docstring 不在射程内。
added_ranges() {
  local proj="$1" base
  base="$(git -C "$proj" rev-list -n 1 "HEAD~${COMMIT_N}" 2>/dev/null)"
  [ -z "$base" ] && base="$(git -C "$proj" rev-list --max-parents=0 HEAD 2>/dev/null | head -1)"
  [ -z "$base" ] && return 1
  git -C "$proj" diff -U0 "$base" HEAD 2>/dev/null | awk '
    /^\+\+\+ b\//{f=substr($0,7)}
    /^@@ /{split($3,a,","); s=substr(a[1],2); c=(a[2]==""?1:a[2]);
           if (c>0) printf "%s%s:%s-%s", (n++?";":""), f, s, s+c-1}
    END{print ""}'
}

style_check() {
  local proj="$1"
  STYLE_STATE["$proj"]="OFF"; STYLE_FOUND["$proj"]=""; STYLE_HN["$proj"]="0"; STYLE_CN["$proj"]="0"
  [ "$STYLE_CHECK" = "1" ] || return
  [ -d "$proj/.git" ] || { STYLE_STATE["$proj"]="NA"; return; }
  [ -f "$UPSTREAM/tools/scan-style.py" ] || { STYLE_STATE["$proj"]="NA"; return; }
  command -v python3 >/dev/null 2>&1 || { STYLE_STATE["$proj"]="NA"; return; }

  local rf out hn cn
  # 新增行范围只用来限定「注释」；hint 全量扫——它是对外展示的当前状态，
  # 半年前写的长 hint 今天还在用户眼前，跟改没改过无关。
  rf="$(mktemp)"
  added_ranges "$proj" > "$rf" 2>/dev/null   # 为空也算数：说明注释部分没东西可看
  out="$(SCAN_RANGES_FILE="$rf" python3 "$UPSTREAM/tools/scan-style.py" "$proj" 2>/dev/null)"
  rm -f "$rf"
  [ -n "$out" ] || { STYLE_STATE["$proj"]="OK"; return; }

  hn="$(printf '%s\n' "$out" | grep -c '^HINT' || true)"
  cn="$(printf '%s\n' "$out" | grep -c '^COMM' || true)"
  STYLE_HN["$proj"]="${hn:-0}"; STYLE_CN["$proj"]="${cn:-0}"
  if [ "${hn:-0}" -ge "$STYLE_HINT_MIN" ] || [ "${cn:-0}" -ge "$STYLE_COMM_MIN" ]; then
    STYLE_FOUND["$proj"]="$(printf '%s\n' "$out" | sed 's/^HINT|/hint /; s/^COMM|//' \
      | { if [ "$STYLE_SHOW" -gt 0 ]; then head -"$STYLE_SHOW"; else cat; fi; })"$'\n'
    STYLE_STATE["$proj"]="SUSPECT"
  else
    STYLE_STATE["$proj"]="OK"
  fi
}

# ---- 清单自检：锚点必须真实存在于模板自己的正文里 ----
# 否则「清单」会变成第二份真源：改了模板措辞却忘改清单时，
# 所有派生项目都会被误报缺失，告警可信度立刻归零。只写 stderr，不污染表格。
manifest_audit() {
  local d t af tplf kind sev label val arg
  for d in "$UPSTREAM"/templates/*/; do
    [ -d "$d" ] || continue
    t="$(basename "$d")"; af="$d/check-anchors.txt"; tplf="$d/AGENTS.md"
    if [ ! -f "$af" ]; then
      echo "⚠️  templates/$t/ 缺 check-anchors.txt —— 该模板跳过内容核验" >&2; continue
    fi
    [ -f "$tplf" ] || continue
    while IFS='|' read -r kind sev label val arg; do
      case "$kind" in ''|'#'*) continue ;; esac
      [ -n "${val:-}" ] || continue
      case "$kind" in
        text)
          grep -qF -- "$val" "$tplf" 2>/dev/null \
            || echo "⚠️  锚点清单失配：templates/$t 的「$label」= $val 在模板正文中找不到，请同步核对" >&2 ;;
        agent-docs)
          [ -f "$d/$val" ] || echo "⚠️  锚点清单失配：templates/$t/$val 不存在（正文却可能引用它）" >&2 ;;
        code)
          # code 锚点的正则作用于派生项目的代码，模板正文里自然找不到，所以不查「是否存在」，
          # 只校验写法：必须四段齐、模式必须是 require / forbid。
          case "$val" in
            require|forbid) ;;
            *) echo "⚠️  锚点清单格式错误：templates/$t 的「$label」模式应为 require/forbid，实际是 $val" >&2 ;;
          esac
          [ -n "${arg:-}" ] || echo "⚠️  锚点清单格式错误：templates/$t 的「$label」缺 grep 正则（code|级别|标签|模式|正则）" >&2 ;;
      esac
    done < "$af"
  done
}

[ "$CONTENT_CHECK" = "1" ] && manifest_audit

# ---- 版本比较：0 相同 / 1 落后 / 2 领先 ----
compare_ver() {
  local a="$1" b="$2"
  [ "$a" = "$b" ] && return 0
  local IFS=. ; local -a A=(${a#v}) B=(${b#v}) ; unset IFS
  local i n=${#A[@]}; [ ${#B[@]} -gt $n ] && n=${#B[@]}
  for ((i=0;i<n;i++)); do
    local x="${A[i]:-0}" y="${B[i]:-0}"
    [[ "$x" =~ ^[0-9]+$ ]] || return 2
    [[ "$y" =~ ^[0-9]+$ ]] || return 2
    ((10#$x < 10#$y)) && return 1
    ((10#$x > 10#$y)) && return 2
  done
  return 0
}

# ---- 落后档位：patch / minor / major ----
gap_level() {
  local local_v="$1" up_v="$2"
  local IFS=. ; local -a A=(${local_v#v}) B=(${up_v#v}) ; unset IFS
  if [ "${A[0]:-0}" != "${B[0]:-0}" ]; then echo "major"
  elif [ "${A[1]:-0}" != "${B[1]:-0}" ]; then echo "minor"
  else echo "patch"; fi
}

# ---- 落后多少个版本（在版本序列里数）----
gap_count() {
  local tpl="$1" local_v="$2"
  local seq="${UPSTREAM_SEQ[$tpl]:-}"
  [ -z "$seq" ] && { echo "?"; return; }
  local n=0 found=0
  for v in $seq; do
    if [ "$found" = "1" ]; then n=$((n+1)); fi
    [ "$v" = "$local_v" ] && found=1
  done
  [ "$found" = "0" ] && { echo "?"; return; }
  echo "$n"
}

# ---- 检查单个项目 ----
# 按锚点命中数猜模板：正文被重写时「来源」行常被一起丢掉，
# 但头部「模板版本」行多半留着——此时仍应按派生项目检查，不能静默跳过。
infer_template() {
  local agents="$1" best="" bestn=0 d t af n kind sev label val
  for d in "$UPSTREAM"/templates/*/; do
    [ -d "$d" ] || continue
    t="$(basename "$d")"; af="$d/check-anchors.txt"
    [ -f "$af" ] || continue
    n=0
    while IFS='|' read -r kind sev label val; do
      case "$kind" in
        text) [ -n "${val:-}" ] && grep -qF -- "$val" "$agents" 2>/dev/null && n=$((n+1)) ;;
      esac
    done < "$af"
    [ "$n" -gt "$bestn" ] && { bestn="$n"; best="$t"; }
  done
  [ "$bestn" -ge 2 ] && echo "$best"
}

inspect_project() {
  local agents="$1"
  local local_ver tpl_name

  local_ver="$(grep -m1 '模板版本' "$agents" 2>/dev/null | grep -oE 'v[0-9]+(\.[0-9]+)*' | head -1)"

  tpl_name="$(grep -m3 -E '来源|派生' "$agents" 2>/dev/null \
    | grep -oE 'templates/[a-z0-9-]+' | head -1 | sed 's|templates/||')"

  if [ -z "$tpl_name" ]; then
    if grep -qm1 'agent-templates' "$agents" 2>/dev/null; then
      case "$(basename "$(dirname "$agents")")" in
        astrbot_plugin_*) tpl_name="astrbot-plugin" ;;
        *)                tpl_name="generic" ;;
      esac
    elif [ -n "$local_ver" ]; then
      # 有模板版本行却没了来源行 = 正文多半被重写过：按锚点反推模板，继续检查而不是跳过
      tpl_name="$(infer_template "$agents")"
      [ -n "$tpl_name" ] || tpl_name="未知"
    else
      echo "||NOT_DERIVED||"; return
    fi
  fi

  local up_ver="${UPSTREAM_VER[$tpl_name]:-未知}"

  if [ -z "$local_ver" ]; then
    echo "${tpl_name}|(无版本行)|PRE_VERSION|${up_ver}|0"; return
  fi

  compare_ver "$local_ver" "$up_ver"
  local rc=$?
  if [ $rc -eq 0 ]; then
    echo "${tpl_name}|${local_ver}|CURRENT|${up_ver}|0"
  elif [ $rc -eq 2 ]; then
    echo "${tpl_name}|${local_ver}|AHEAD|${up_ver}|0"
  else
    local lvl cnt
    lvl="$(gap_level "$local_ver" "$up_ver")"
    cnt="$(gap_count "$tpl_name" "$local_ver")"
    echo "${tpl_name}|${local_ver}|${lvl}|${up_ver}|${cnt}"
  fi
}

ROWS=()
for root in "${ROOTS[@]}"; do
  [ -d "$root" ] || continue
  depth=3
  [ -n "$PROJECT" ] && depth=1
  while IFS= read -r agents; do
    proj_dir="$(dirname "$agents")"
    [ "$proj_dir" = "$UPSTREAM" ] && continue
    case "$proj_dir" in *agent-templates*) continue ;; esac
    IFS='|' read -r tpl local_ver status up_ver cnt <<< "$(inspect_project "$agents")"
    [ "$status" = "NOT_DERIVED" ] && continue
    content_check "$agents" "$tpl"
    code_check "$proj_dir" "$(anchors_file "$tpl")"
    commit_check "$proj_dir"
    style_check "$proj_dir"
    ROWS+=("${proj_dir}|${tpl}|${local_ver}|${status}|${up_ver}|${cnt}")
  done < <(find "$root" -maxdepth "$depth" -name AGENTS.md -type f 2>/dev/null | sort)
done

# ---- 分级文案 ----
# CURRENT        最新
# patch          落后几个 patch —— 常态，不告警
# minor          跨 minor —— 值得安排合并
# major          跨 major —— 必须迁移
# PRE_VERSION    早于版本行引入（2026-10-21），合并一次即补齐
# AHEAD          本地比上游新（可能是本地改过版本行）
label_of() {
  case "$1" in
    CURRENT)     echo "✅ 最新" ;;
    patch)       echo "○ 落后 patch" ;;
    minor)       echo "⚠️ 跨 minor" ;;
    major)       echo "❗跨 major" ;;
    PRE_VERSION) echo "◻ 早于版本行" ;;
    AHEAD)       echo "❓ 领先上游" ;;
    *)           echo "$1" ;;
  esac
}

# ---- 过滤 ----
# 内容缺失 / 代码违规的行永不被过滤掉：版本号对得上但正文被重写、或正文在而代码不照做，
# 正是最该看见的情况。
passes() {
  local st="$1" cs="${2:-}" cds="${3:-}"
  [ "$cs" = "MISS" ] && return 0
  [ "$cds" = "DEBT" ] && return 0
  [ "$QUIET" = "1" ] && [ "$st" = "CURRENT" ] && return 1
  case "$STALE_FILTER" in
    "")      return 0 ;;
    minor)   case "$st" in minor|major) return 0 ;; *) return 1 ;; esac ;;
    major)   [ "$st" = "major" ] && return 0 || return 1 ;;
    *)       return 0 ;;
  esac
}

# ---- 输出 ----
c_total=0; c_current=0; c_patch=0; c_minor=0; c_major=0; c_pre=0; c_ahead=0
c_cok=0; c_cwarn=0; c_cmiss=0
c_code_ok=0; c_code_debt=0; c_code_na=0
c_com_ok=0; c_com_sus=0; c_com_na=0
c_sty_ok=0; c_sty_sus=0; c_sty_na=0
for row in "${ROWS[@]}"; do
  IFS='|' read -r proj _ _ st _ _ <<< "$row"
  passes "$st" "${CONTENT[$proj]:-}" "${CODE_STATE[$proj]:-}" || continue
  c_total=$((c_total+1))
  case "${CONTENT[$proj]:-}" in
    OK)   c_cok=$((c_cok+1)) ;;
    WARN) c_cwarn=$((c_cwarn+1)) ;;
    MISS) c_cmiss=$((c_cmiss+1)) ;;
  esac
  case "${CODE_STATE[$proj]:-}" in
    OK)   c_code_ok=$((c_code_ok+1)) ;;
    DEBT) c_code_debt=$((c_code_debt+1)) ;;
    *)    c_code_na=$((c_code_na+1)) ;;
  esac
  case "${COMMIT_STATE[$proj]:-}" in
    OK)      c_com_ok=$((c_com_ok+1)) ;;
    SUSPECT) c_com_sus=$((c_com_sus+1)) ;;
    *)       c_com_na=$((c_com_na+1)) ;;
  esac
  case "${STYLE_STATE[$proj]:-}" in
    OK)      c_sty_ok=$((c_sty_ok+1)) ;;
    SUSPECT) c_sty_sus=$((c_sty_sus+1)) ;;
    *)       c_sty_na=$((c_sty_na+1)) ;;
  esac
  case "$st" in
    CURRENT) c_current=$((c_current+1)) ;;
    patch)   c_patch=$((c_patch+1)) ;;
    minor)   c_minor=$((c_minor+1)) ;;
    major)   c_major=$((c_major+1)) ;;
    PRE_VERSION) c_pre=$((c_pre+1)) ;;
    AHEAD)   c_ahead=$((c_ahead+1)) ;;
  esac
done

if [ "$FORMAT" = "markdown" ]; then
  echo "<!-- 由 tools/check-derived.sh 于 $(date '+%Y-%m-%d %H:%M') 生成，请勿手改 -->"
  echo
  echo "| 派生项目 | 模板 | 本地 | 上游 | 差几版 | 版本 | 内容 | 代码 | 提交 | 写法 |"
  echo "|---|---|---|---|---|---|---|---|---|---|"
  for row in "${ROWS[@]}"; do
    IFS='|' read -r proj tpl local_ver st up_ver cnt <<< "$row"
    passes "$st" "${CONTENT[$proj]:-}" "${CODE_STATE[$proj]:-}" || continue
    echo "| \`$(basename "$proj")\` | ${tpl} | ${local_ver} | ${up_ver} | ${cnt} | $(label_of "$st") | $(content_label "${CONTENT[$proj]:-}") | $(code_label "${CODE_STATE[$proj]:-}") | $(commit_label "${COMMIT_STATE[$proj]:-}") | $(style_label "${STYLE_STATE[$proj]:-}" "${STYLE_HN[$proj]:-0}" "${STYLE_CN[$proj]:-0}") |"
  done
elif [ "$FORMAT" = "detail" ]; then
  for row in "${ROWS[@]}"; do
    IFS='|' read -r proj tpl local_ver st up_ver cnt <<< "$row"
    passes "$st" "${CONTENT[$proj]:-}" "${CODE_STATE[$proj]:-}" || continue
    cs="${CONTENT[$proj]:-}"; cst="${CODE_STATE[$proj]:-}"
    echo "── $(basename "$proj")  [$proj]"
    echo "   模板：${tpl}  声明版本：${local_ver}  上游：${up_ver}  版本：$(label_of "$st")"
    echo "   内容：$(content_label "$cs")"
    if [ -n "${CONTENT_BLOCK[$proj]:-}" ]; then
      printf '%s' "${CONTENT_BLOCK[$proj]}" | while IFS= read -r l; do [ -n "$l" ] && echo "     ❗缺失（关键，须补）：$l"; done
    fi
    if [ -n "${CONTENT_WARN[$proj]:-}" ]; then
      printf '%s' "${CONTENT_WARN[$proj]}" | while IFS= read -r l; do [ -n "$l" ] && echo "     ○缺失（提示）：$l"; done
    fi
    echo "   代码：$(code_label "$cst")${cst:+$( [ "$cst" = "DEBT" ] && echo "（${CODE_N[$proj]} 处，存量不豁免）" )}"
    if [ -n "${CODE_DEBT[$proj]:-}" ]; then
      printf '%s' "${CODE_DEBT[$proj]}" | while IFS= read -r l; do [ -n "$l" ] && echo "     ❗代码违规：$l"; done
    fi
    echo "   提交：$(commit_label "${COMMIT_STATE[$proj]:-}")$([ "${COMMIT_STATE[$proj]:-}" = "SUSPECT" ] && echo "（最近 ${COMMIT_N} 条提交中 ${COMMIT_N[$proj]} 条踩线）")"
    if [ -n "${COMMIT_FOUND[$proj]:-}" ]; then
      printf '%s' "${COMMIT_FOUND[$proj]}" | while IFS= read -r l; do [ -n "$l" ] && echo "     ○ 可疑：$l"; done
    fi
    echo "   写法：$(style_label "${STYLE_STATE[$proj]:-}" "${STYLE_HN[$proj]:-0}" "${STYLE_CN[$proj]:-0}")（hint 全量 / 注释只看新增行）"
    if [ -n "${STYLE_FOUND[$proj]:-}" ]; then
      printf '%s' "${STYLE_FOUND[$proj]}" | while IFS= read -r l; do [ -n "$l" ] && echo "     ○ $l"; done
    fi
    if [ -n "${STRUCT[$proj]:-}" ]; then
      echo "   结构：章节标题缺 ${STRUCT[$proj]}（仅提示；缺失较多时疑似重写，请确认关键节未被丢弃）"
    fi
    if [ "$CONTENT_CHECK" = "1" ] && [ "$tpl" != "未知" ] && [ -d "$UPSTREAM/templates/$tpl/agent-docs" ]; then
      echo "   上游 agent-docs：$(cd "$UPSTREAM/templates/$tpl/agent-docs" && echo *.md | tr ' ' ',')"
    fi
    echo
  done
else
  printf "%-36s %-16s %-8s %-8s %-5s %-14s %-14s %-14s %-14s %s\n" "派生项目" "模板" "本地" "上游" "差几版" "版本" "内容" "代码" "提交" "写法"
  printf '%.0s─' {1..152}; echo
  for row in "${ROWS[@]}"; do
    IFS='|' read -r proj tpl local_ver st up_ver cnt <<< "$row"
    passes "$st" "${CONTENT[$proj]:-}" "${CODE_STATE[$proj]:-}" || continue
    printf "%-36s %-16s %-8s %-8s %-5s %-14s %-14s %-14s %-14s %s\n" \
      "$(basename "$proj")" "$tpl" "$local_ver" "$up_ver" "$cnt" "$(label_of "$st")" "$(content_label "${CONTENT[$proj]:-}")" "$(code_label "${CODE_STATE[$proj]:-}")" "$(commit_label "${COMMIT_STATE[$proj]:-}")" "$(style_label "${STYLE_STATE[$proj]:-}" "${STYLE_HN[$proj]:-0}" "${STYLE_CN[$proj]:-0}")"
  done
fi

echo
echo "扫描 ${c_total} 个：最新 ${c_current} · 落后patch ${c_patch} · 跨minor ${c_minor} · 跨major ${c_major} · 早于版本行 ${c_pre} · 领先 ${c_ahead}"
if [ "$CONTENT_CHECK" = "1" ]; then
  echo "内容核验：齐全 ${c_cok} · 有提示 ${c_cwarn} · ❗关键锚点缺失 ${c_cmiss}"
fi
if [ "$CODE_CHECK" = "1" ]; then
  echo "代码核验：合规 ${c_code_ok} · ❗存量违规 ${c_code_debt} · 无规则 ${c_code_na}"
fi
if [ "$COMMIT_CHECK" = "1" ]; then
  echo "提交核验：合规 ${c_com_ok} · ○ 可疑 ${c_com_sus} · 无 git ${c_com_na}（只看最近 ${COMMIT_N} 条提交；踩线 ≥${COMMIT_MIN} 条才列入）"
fi
if [ "$STYLE_CHECK" = "1" ]; then
  echo "写法核验：合规 ${c_sty_ok} · ○ 可疑 ${c_sty_sus} · 无 git ${c_sty_na}（hint 全量；注释只看最近 ${COMMIT_N} 条提交新增的行）"
fi

# ---- 内容缺失明细（与「落后版本」分开列，两者含义不同）----
if [ "$c_cmiss" -gt 0 ] && [ "$FORMAT" != "detail" ]; then
  echo
  echo "❗关键锚点缺失（${c_cmiss} 个）——版本号对不对都不影响这条，缺了就是规则失效："
  for row in "${ROWS[@]}"; do
    IFS='|' read -r proj tpl local_ver st up_ver cnt <<< "$row"
    [ "${CONTENT[$proj]:-}" = "MISS" ] || continue
    while IFS= read -r l; do
      [ -n "$l" ] && echo "   $(basename "$proj")  →  $l"
    done <<< "${CONTENT_BLOCK[$proj]:-}"
  done
  echo "   修法：cd 到上游仓库跑 tools/sync-check.sh <该项目路径> 看完整差异，"
  echo "         再按上游同名节逐节补回（禁止整文件覆盖，禁止改已回填内容）。"
fi

# ---- 代码违规明细（存量不豁免：这是"知道规矩却没执行"，不是版本落后）----
if [ "$c_code_debt" -gt 0 ] && [ "$FORMAT" != "detail" ]; then
  echo
  echo "❗代码违规（${c_code_debt} 个项目）——含存量文件，不因「历史遗留 / fork 带进来的」豁免："
  for row in "${ROWS[@]}"; do
    IFS='|' read -r proj tpl local_ver st up_ver cnt <<< "$row"
    [ "${CODE_STATE[$proj]:-}" = "DEBT" ] || continue
    while IFS= read -r l; do
      [ -n "$l" ] && echo "   $(basename "$proj")  →  $l"
    done <<< "${CODE_DEBT[$proj]:-}"
  done
  echo '   修法：全仓 .py 统一 from astrbot.api import logger；把 import logging /'
  echo '         logging.getLogger(...) / loguru 全部换掉，不要留「SDK 缺失时退回标准库」的降级分支；'
  echo '         改完重跑本脚本，代码栏变 ✅ 才算迁移完成。'
fi

# ---- 提交信息可疑明细（warn 级：粗筛必误报，只提示，不影响退出码）----
if [ "$COMMIT_CHECK" = "1" ] && [ "$c_com_sus" -gt 0 ] && [ "$FORMAT" != "detail" ]; then
  echo
  echo "○ 提交信息可疑（${c_com_sus} 个项目）——只看最近 ${COMMIT_N} 条提交，命中即提示、不作判定："
  for row in "${ROWS[@]}"; do
    IFS='|' read -r proj tpl local_ver st up_ver cnt <<< "$row"
    [ "${COMMIT_STATE[$proj]:-}" = "SUSPECT" ] || continue
    passes "$st" "${CONTENT[$proj]:-}" "${CODE_STATE[$proj]:-}" || continue
    echo "   $(basename "$proj")  →  ${COMMIT_N[$proj]} 条"
    while IFS= read -r l; do
      [ -n "$l" ] && echo "      $l"
    done <<< "${COMMIT_FOUND[$proj]:-}"
  done
  echo '   修法：正文只留「为什么这么改」一句，验证命令与结果、证据推演、影响面盘点移到 PR 描述；'
  echo '         标题按 Conventional Commits 写、宽度 ≤72 列。用 COMMIT_N=<条数> 调整扫描范围。'
fi

# ---- 写法可疑明细（warn 级：只看最近提交新增的行，老代码不翻旧账）----
if [ "$STYLE_CHECK" = "1" ] && [ "$c_sty_sus" -gt 0 ] && [ "$FORMAT" != "detail" ]; then
  echo
  echo "○ 写法可疑（${c_sty_sus} 个项目）——hint 全量、注释只看最近 ${COMMIT_N} 条提交新增的行，命中即提示、不作判定："
  for row in "${ROWS[@]}"; do
    IFS='|' read -r proj tpl local_ver st up_ver cnt <<< "$row"
    [ "${STYLE_STATE[$proj]:-}" = "SUSPECT" ] || continue
    passes "$st" "${CONTENT[$proj]:-}" "${CODE_STATE[$proj]:-}" || continue
    echo "   $(basename "$proj")  →  $(style_label SUSPECT "${STYLE_HN[$proj]:-0}" "${STYLE_CN[$proj]:-0}" | sed 's/^○ //')"
    while IFS= read -r l; do
      [ -n "$l" ] && echo "      $l"
    done <<< "${STYLE_FOUND[$proj]:-}"
  done
  echo '   判据：hint 只写填对值必须知道的事（偏长/多段时自查是否都必要），注释不按列宽折行、'
  echo '         docstring 正文 ≤3 行（不含 Args/Returns）、连续行内注释 ≤4 行。'
  echo '         阈值可调：HINT_WARN=200 DOCSTRING_PROSE_MAX=3 COMMENT_BLOCK_MAX=4；--no-style 跳过本轴。'
  echo '         以上只是候选：是否保留由 agent 复审（STYLE_SHOW=0 拿全量明细；第三方目录写 .scan-ignore 排除）。'
fi

# ---- 传播期：上游刚发版时，派生项目来不及跟进是正常的 ----
# 实测上游 19 天发 11 个版本，若一升版就要求全部派生项目同步，告警会永远满屏。
# 因此当前版本段发布不足 GRACE_DAYS 天时，所有落后项降级为"传播期内"。
GRACE_DAYS="${GRACE_DAYS:-7}"
today_ts=$(date +%s)
in_grace=0
newest_since=""
for tpl in "${!UPSTREAM_SINCE[@]}"; do
  s="${UPSTREAM_SINCE[$tpl]}"
  [ -z "$s" ] && continue
  s_ts=$(date -d "$s" +%s 2>/dev/null) || continue
  age=$(( (today_ts - s_ts) / 86400 ))
  if [ "$age" -lt "$GRACE_DAYS" ]; then in_grace=1; newest_since="$s"; fi
done

if [ "$in_grace" = "1" ]; then
  echo
  echo "ℹ️  上游 ${newest_since} 刚发版（不足 ${GRACE_DAYS} 天），派生项目处于传播期；"
  echo "    此期间落后不计为异常。用 GRACE_DAYS=0 tools/check-derived.sh 可查看全部差距。"
  if [ "$c_cmiss" -gt 0 ]; then
    echo "    注意：内容缺失不享受传播期豁免——刚发版也不会让已有章节凭空补上。"
  fi
  if [ "$c_code_debt" -gt 0 ]; then
    echo "    注意：代码违规更不享受传播期豁免——存量代码不会因为上游发版自己变合规。"
  fi
fi

# ---- 退出码 ----
# 2 = 关键锚点缺失或代码违规（任何时期都算，不受传播期与 --stale 过滤影响）
# 1 = 传播期外且跨 minor/major
# 0 = 无问题（落后几个 patch 恒为 0）
if [ "$CONTENT_CHECK" = "1" ] && [ "$c_cmiss" -gt 0 ]; then exit 2; fi
if [ "$CODE_CHECK" = "1" ] && [ "$c_code_debt" -gt 0 ]; then exit 2; fi
if [ "$in_grace" = "1" ]; then exit 0; fi
[ $((c_minor + c_major)) -eq 0 ]
