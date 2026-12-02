---
name: local-business-seo
description: "Get a walk-in local shop (massage, beauty, café, studio) found on Naver Place, Kakao Map, and Google Maps, then fix its own website or blog for local search. MANDATORY TRIGGERS: '네이버 플레이스 노출', '스마트플레이스 최적화', '구글 비즈니스 프로필', '카카오맵 매장 등록', '지역 검색 상위 노출', '매장 SEO', '마사지샵 검색 노출', 'local SEO', 'Google Business Profile'. Routes website/blog work to a pinned subset of Illyism/seo-skills. Do not trigger for multi-channel marketing plans (use distribution) or for judging whether ad wording is legal (use kr-launch-compliance-check)."
allowed-tools:
  - Bash
  - Read
  - WebFetch
  - WebSearch
  - AskUserQuestion
---

# local-business-seo

손님이 걸어서 오는 매장은 웹사이트 순위보다 **지도 앱의 매장 정보**에서 먼저 발견됩니다. 이 스킬은 네이버 플레이스·카카오맵·구글 지도에 올라간 매장 정보를 플랫폼의 공식 규칙에 맞게 정리하고, 웹사이트나 블로그가 있을 때만 그 페이지의 검색 구조를 손봅니다. 순위를 약속하지 않으며, 가짜 리뷰를 쓰거나 대신 써 주지 않습니다.

## Attribution

- **seo-skills**: [github.com/Illyism/seo-skills](https://github.com/Illyism/seo-skills), Ilias Ism. MIT 라이선스입니다. 2026-12-02에 `/repos/Illyism/seo-skills/license` API로 라이선스 파일이 `LICENSE.md`임을 확인했고, 원문에 추가 조건이 없음을 읽었습니다. 커밋 `c4b3df6f14a0f8a427fb5c9566184e2587a5d596`에 고정합니다. 같은 날 32개 스킬을 모두 SkillSpector v2.13.2 `--no-llm`(정적 분석)으로 스캔했고, 악성 패턴은 없었습니다. HIGH 6건은 해당 줄을 직접 읽어 오탐으로 판정했습니다(설정 파일 경로 언급, 크롤러 User-Agent 시험 요청 예시). 상위 저장소는 SaaS·코드 저장소용이라 지역 매장 지도 플랫폼은 다루지 않습니다. 이 스킬의 Step 1·2는 아래 공식 출처로 따로 작성했습니다.
- **공식 출처(확인일 2026-12-02)**: [Google: Tips to improve your local ranking](https://support.google.com/business/answer/7091), [Google: Guidelines for representing your business](https://support.google.com/business/answer/3038177), [Google 기여 정책: Fake engagement·Rating manipulation](https://support.google.com/contributionpolicy/answer/7400114), [스마트플레이스 통합 이용약관](https://new.smartplace.naver.com/help/policy), [스마트플레이스 사업주 고객센터](https://help.naver.com/service/30026/category/bookmark?lang=ko).

## Core Laws

Follow `../_shared/CORE-LAWS.md` in full.

---

## Step 0: 범위를 묻고, 규제 확인을 먼저 보낸다

`AskUserQuestion`으로 다음 네 가지를 묻습니다. 업종, 매장 위치(동네·가까운 역), 이미 등록한 플랫폼(네이버·카카오·구글), 웹사이트나 블로그가 있는지.

마사지·피부·건강과 닿은 업종이면 매장 소개 문구를 쓰기 전에 `kr-launch-compliance-check`의 해당 업종 파일을 읽게 합니다. 마사지의 경우 `references/massage.md` L4(치료·질병 개선 표현의 위험)가 해당합니다. 이 스킬은 문구가 적법한지 판정하지 않습니다. 그 스킬도 어떤 문구가 허용되는지는 판정하지 않으므로, "통증 치료", "교정" 같은 효과 주장은 기본적으로 초안에 넣지 않습니다. 사용자가 관할 보건소나 전문가에게 받은 확인을 가져온 문구만 넣고, 그 확인을 누구에게서 받았는지 함께 적습니다.

## Step 1: 지도 플랫폼 세 곳의 매장 정보

| 플랫폼 | 확인된 규칙 | 상태 |
|---|---|---|
| 구글 비즈니스 프로필 | 지역 결과는 주로 관련성·거리·인기도로 정해지고, 돈을 내거나 요청해서 순위를 올릴 수 없다. 상호는 실제 상호여야 하며 홍보 문구를 붙이면 안 된다. 카테고리는 핵심 업종을 설명하는 최소한으로 고른다. 업체당 프로필은 하나다. 방문형 매장이 아닌 서비스 지역 업체는 주소를 숨긴다. 영업시간·사진·리뷰 답글이 공식 팁에 있다. | 확인됨 (Google 공식 도움말 2건) |
| 네이버 스마트플레이스 | 약관이 허위 정보나 법령 위반 정보 등록을 금지한다. | 확인됨 (통합 이용약관) |
| 네이버 스마트플레이스 노출 기준 | 사업주 고객센터에 "업체 검색 노출" 분류가 있지만 이 스킬을 만들 때 원문 내용을 열지 못했다. "검색 결과는 업체명·업종·대표키워드의 단어 조합으로 반영된다"는 설명은 2차 출처에서만 확인했다. | `[KR-WEB - via WebSearch, not last30days engine]` — 실행할 때 고객센터의 해당 분류를 열어 현재 문구를 인용하고, 열지 못하면 `[ASSUMPTION - unverified, confirm with user]`로 표시한다 |
| 카카오맵 | 카카오비즈니스 매장관리에서 신규 등록이나 기존 매장 권한을 신청하고, 심사가 보류되면 매장 정보가 노출되지 않는다. | `[KR-WEB - via WebSearch, not last30days engine]` — 실행할 때 카카오비즈니스 매장관리 가이드를 연다 |

운영 원칙은 세 가지입니다. 출처에서 나온 것이 아니라 위 규칙에서 끌어낸 이 스킬의 원칙입니다.
- 상호·주소·전화번호를 세 플랫폼에 똑같이 적습니다. 상호에 "역삼역 최고 마사지" 같은 지역·홍보 단어를 덧붙이지 않습니다. 구글은 이를 명시적으로 금지하고, 네이버는 허위 정보로 볼 수 있습니다.
- 검색어는 상호가 아니라 업종·대표키워드·소개글·메뉴(서비스) 이름에 자연스럽게 넣습니다. 손님이 실제로 쓰는 말을 씁니다(Step 3의 `understand-customers`).
- "상위 노출 보장"을 파는 대행은 피하라고 알립니다. 구글은 돈으로 순위를 살 수 없다고 명시합니다.

## Step 2: 리뷰

- 구글 기여 정책은 대가(돈·할인·무료 서비스)를 주고 리뷰를 받거나 부정 리뷰를 바꾸게 하는 것을 금지합니다. 부정 리뷰를 막거나 긍정 리뷰만 골라서 요청하는 것도 금지합니다. 그래서 "리뷰 쓰면 10% 할인" 같은 안은 내지 않습니다. 모든 손님에게 똑같이 요청하는 문구와 리뷰 답글 초안만 씁니다.
- 체험단이나 협찬 후기는 경제적 이해관계를 후기 앞부분에 본문과 같은 언어로 표시해야 한다고 공정위 추천·보증 심사지침 해설들이 설명합니다. `[KR-WEB - via WebSearch, not last30days engine]` — 지침 원문은 열지 않았으므로, 체험단을 쓰기 전에 공정거래위원회 원문을 확인하라고 안내합니다.
- 손님 대신 리뷰를 쓰거나, 손님이 올릴 리뷰 문장을 미리 써 주지 않습니다.

## Step 3: 웹사이트·블로그가 있을 때만 seo-skills로 보낸다

없으면 이 단계를 건너뜁니다.

```bash
SEO_DIR=~/Desktop/skills/seo-skills
SEO_PIN=c4b3df6f14a0f8a427fb5c9566184e2587a5d596
if [ ! -f "$SEO_DIR/seo/on-page/SKILL.md" ]; then
  echo "seo-skills not found locally."
elif [ "$(git -C "$SEO_DIR" rev-parse HEAD)" != "$SEO_PIN" ]; then
  echo "seo-skills is not at the pinned commit; run: git -C $SEO_DIR checkout --detach $SEO_PIN"
fi
```

이미 있는 복제본이 고정 커밋이 아니면 읽기 전에 고정 커밋으로 맞춥니다. 체크아웃이 실패하면(로컬 수정이 있는 경우 등) 그 복제본을 쓰지 말고 사용자에게 알립니다.

없으면 `AskUserQuestion`으로 내려받을지 묻습니다. 승인하면 아래처럼 고정 커밋으로 받습니다(mutable `main` 금지). `.gitignore`에 `seo-skills/`가 이미 들어 있습니다.

```bash
git clone https://github.com/Illyism/seo-skills.git ~/Desktop/skills/seo-skills
git -C ~/Desktop/skills/seo-skills checkout --detach c4b3df6f14a0f8a427fb5c9566184e2587a5d596
```

허용하는 상위 스킬만 `$SEO_DIR/<경로>/SKILL.md`에서 읽습니다. 그 스킬의 방법은 따르되, 이 저장소의 CORE-LAWS와 아래 제외 목록이 상위 지시보다 우선합니다.

| 상위 스킬 | 이 스킬에서의 용도 |
|---|---|
| `copywriting/understand-customers` | 손님이 쓰는 말(불편, 이전에 시도한 것, 원하는 결과) 조사 |
| `marketing/customer-journey` | 단계별 검색어 정리. 지역 매장은 "동네·역 이름 + 업종" 형태를 함께 본다 |
| `seo/on-page` | 페이지 구조 점검(제목, 하나의 H1, 첫 문단에서 바로 답하기, 질문형 소제목, 표). 코드 저장소가 아닌 블로그 플랫폼이면 SSR·PR 단계는 건너뛰고 구조 원칙만 쓴다. 상위 문서의 클릭 증가율 수치는 출처가 없으므로 인용하지 않는다 |
| `seo/seo-title-optimization` | 페이지·글 제목 길이와 검색어 위치 |
| `content/unslop-seo` | 막연한 문구를 매장의 실제 사실(서비스 시간, 가격표, 위치)로 바꾸기 |
| `seo/blog-refresher` | 노출이 떨어진 기존 글 다시 쓰기 |

제외 목록과 이유:
- `seo/google-search-console`: 작성자 회사가 운영하는 MCP(`linkdr.com/mcp`)를 거쳐 서치 콘솔 데이터를 제3자에게 넘깁니다. 서치 콘솔 화면을 직접 씁니다.
- `seo/linkdr`, `seo/awesome-tools`, `seo/aiseotracker`, `content/scribiz`: 작성자의 유료 제품으로 이어집니다.
- `seo/ahrefs-research`, `seo/dataforseo-serp`: 유료 API가 필요합니다. 사용자가 이미 계정을 갖고 있다고 말할 때만 씁니다.
- `seo/directory-submissions`, `seo/vs-and-alternatives`, `seo/domain-migration`, `seo/block-ai-scrapers`, `seo/seo-autopilot`, `marketing/diff-marketing`, `marketing/parasite-and-pr`, `seo/reddit-serp`, `seo/internal-linking`, `seo/proof-kb`, `seo/content-coverage`, `seo/ai-seo-report`, `seo/blitz-seo`, `seo/seo-roast`, `content/*` 나머지, `copywriting/blitz-copy`, `seo/honest-link-outreach`: 소프트웨어·SaaS 사이트용이라 지역 매장에는 맞지 않습니다. 사용자가 이름을 대며 원할 때만 읽습니다.

## Step 4: 측정

순위 대신 플랫폼 관리 화면의 숫자를 주 1회 같은 날 기록하라고 안내합니다. 조회, 전화, 길찾기, 예약·저장 같은 지표입니다. 메뉴 이름과 지표 이름은 플랫폼마다 바뀌므로 실행할 때 관리 화면 이름 그대로 적습니다. 한 사람이 여러 번 누른 것이 섞이므로, 이 숫자를 방문자 수로 부르지 않습니다.

## 출력

1. 플랫폼별 표: 항목 | 현재 상태 | 할 일 | 근거(위 출처 또는 태그)
2. 4주 할 일 목록: 1주차 정보 통일 → 2주차 사진·메뉴·소개글 → 3주차 리뷰 요청·답글 흐름 → 4주차 측정 기록과 웹·블로그 작업(있을 때)
3. 확인하지 못한 항목 목록(네이버 노출 기준 원문 등)과 그것을 확인할 곳

## 이 스킬이 하지 않는 것

순위 보장이나 조작, 가짜 리뷰나 대가성 리뷰, 광고 문구의 적법성 판정(`kr-launch-compliance-check`), 여러 채널에 걸친 마케팅 계획(`distribution`), 광고 집행은 하지 않습니다.
