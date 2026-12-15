# prod 배포 절차 — .env 부터 apply·확인까지 (살아 있는 문서)

> 2026-12-10 에 깃헙 이슈 [#615](https://github.com/sanghyunbang/pawloop/issues/615) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

prod 서버를 실제로 띄우는 절차를 처음부터 끝까지 적습니다. 명령만이 아니라 **그게 뭘 하는 건지**를 같이 적습니다 — 반년 뒤에 다시 읽을 사람은 저를 포함해 아무도 기억 못 합니다.

| | |
|:---|:---|
| staging 을 처음 띄운 기록 | [스테이징 배포 절차](staging-deploy.md) |
| 반복해서 쓰는 명령 | [자주 쓰는 운영 명령](commands.md) |
| 전체 계획 | [#609](https://github.com/sanghyunbang/pawloop/issues/609) |
| 외부 콘솔 등록 | [외부 콘솔 설정](external-consoles.md) |

**비밀값과 내 공인 IP 는 여기 안 적습니다.**

---

## staging([스테이징 배포 절차](staging-deploy.md))과 무엇이 다른가

같은 모양의 상자지만 성격이 셋 다릅니다.

| | staging | **prod** |
|:---|:---|:---|
| 누가 닿을 수 있나 | 내 IP 하나 | **전 세계** (443·80). 22 만 내 IP |
| 주소 | 서버를 새로 만들 때마다 바뀜 | **고정** — `api.pawloop.app` |
| 통신 | http | **https** (인증서 자동) |
| DB | 서버와 같은 디스크 — 교체하면 사라짐 | **별도 디스크** — 교체해도 남음 |

staging 에서는 하루에 IP 가 세 번 바뀌고 DB 를 세 번 날렸습니다. prod 에서는 둘 다 안 됩니다 — 소셜 로그인 리다이렉트 주소가 이 도메인이고, DB 에는 사람들의 기록이 쌓입니다.

---

## 여기 나오는 이름들

처음 보는 것들입니다. **뭘 해결하려고 있는지**부터 적습니다.

### SSM 파라미터 스토어

AWS 가 주는 **금고**입니다. 비밀번호·키 같은 것을 암호화해 넣어 두면, **서버가 켜질 때 스스로 꺼내 갑니다.**

왜 필요한가 — 서버는 켜지는 순간 혼자입니다. 사람이 로그인해서 `.env` 를 넣어 주지 않습니다. 그렇다고 `.env` 를 저장소에 커밋하면 비밀이 깃헙에 남습니다. 그 사이를 메우는 것이 이 금고입니다.

`SecureString` 은 "암호화해서 보관" 이라는 뜻입니다.
→ [문서](https://docs.aws.amazon.com/ko_kr/systems-manager/latest/userguide/systems-manager-parameter-store.html)

### 호스팅 영역 (Hosted zone)

**한 도메인의 DNS 설정을 담는 서랍**입니다. `pawloop.app` 을 Route 53 에서 등록하면 자동으로 하나 생깁니다.

DNS 는 *"이름 → 주소"* 를 알려 주는 전화번호부이고, 호스팅 영역은 우리 도메인에 대한 그 전화번호부 페이지입니다. `Z` 로 시작하는 ID 가 붙습니다.

우리가 여기 넣을 것은 **A 레코드** 하나입니다 — *"`api.pawloop.app` 은 이 IP 다"*.
→ [호스팅 영역](https://docs.aws.amazon.com/ko_kr/Route53/latest/DeveloperGuide/hosted-zones-working-with.html) · [레코드 종류](https://docs.aws.amazon.com/ko_kr/Route53/latest/DeveloperGuide/ResourceRecordTypes.html)

**우리는 콘솔에서 이 레코드를 손으로 만들지 않습니다.** terraform 이 만듭니다 — 그래서 호스팅 영역 ID 를 terraform 에 알려 줘야 합니다.

### `terraform.tfvars`

terraform 에 넘기는 **값 목록**입니다. 코드(`.tf`)는 *"무엇을 만들지"* 를 적고, 이 파일은 *"내 경우의 값"* 을 적습니다 — 내 VPC ID, 내 IP, 내 도메인.

**깃이 무시합니다**(`backend/.gitignore:76`). 내 공인 IP 가 들어가서입니다.
→ [문서](https://developer.hashicorp.com/terraform/language/values/variables)

### Elastic IP

AWS 에서 **고정으로 잡아 두는 공인 IP**. 안 쓰면 서버를 새로 만들 때마다 주소가 바뀝니다.

---

## 준비물 — 무엇이 이미 있고 무엇이 새로 필요한가

| | 상태 |
|:---|:---|
| AWS 계정 · IAM 사용자 · 액세스 키 | ✅ staging 때 ([스테이징 배포 절차](staging-deploy.md)) |
| EC2 키페어 | ✅ staging 때 — **같은 것을 씁니다** |
| VPC ID · 서브넷 ID | ✅ staging 때 — 같은 것 |
| terraform · aws CLI | ✅ 맥북에 설치됨 |
| 깃헙 배포 키 | ✅ staging 때 — **같은 것을 씁니다** (같은 저장소, 읽기 전용) |
| **도메인 `pawloop.app`** | ✅ 2026-09-17 등록 ([외부 콘솔 설정](external-consoles.md)) |
| **prod 용 `.env`** | ⬜ 새로 만듭니다 |
| **호스팅 영역 ID** | ⬜ 조회합니다 |

**`.env` 만 새로 만듭니다.** MySQL 비밀번호와 JWT 시크릿을 staging 것과 같이 쓰면, staging 이 털렸을 때 prod 도 같이 털립니다.

---

## 절차

### 전체 흐름

```mermaid
sequenceDiagram
    autonumber
    participant 나 as 맥북
    participant SSM as AWS 금고
    participant TF as terraform
    participant AWS
    participant 서버 as 새 EC2

    나->>나: prod .env 만들기 (비밀번호 새로)
    나->>SSM: .env 와 배포 키를 넣는다
    나->>나: terraform.tfvars 에 내 값 적기
    나->>TF: terraform apply
    TF->>AWS: Elastic IP · DB 볼륨 · A 레코드 · EC2
    AWS-->>서버: 켜짐
    서버->>서버: DB 볼륨을 찾아 붙인다
    서버->>SSM: 배포 키 주세요
    SSM-->>서버: 개인키
    서버->>서버: git clone → .env 받기 → 빌드
    서버->>서버: Caddy 가 인증서를 받는다
    Note over 서버: https://api.pawloop.app 가 열린다
```

### 1. 새 코드 받기

```
cd ~/Projects/heattrip && git pull
```

prod terraform 은 PR [#614](https://github.com/sanghyunbang/pawloop/issues/614) 로 main 에 들어갔습니다. 이걸 안 받으면 만들 것이 없습니다.

### 2. prod `.env` 만들기

```
cd ~/Projects/heattrip
rm -f /tmp/prod.env
grep -vE '^[[:space:]]*(#|$)' backend/.env > /tmp/prod.env
wc -l /tmp/prod.env
```

주석과 빈 줄을 걷어내며 복사합니다. **그냥 `cp` 하면 안 됩니다** — SSM 의 기본 칸은 4,096자까지인데 주석 때문에 원본이 그보다 큽니다. staging 에서 이 에러를 겪었습니다([스테이징 배포 절차](staging-deploy.md)).

```
Standard tier parameters support a maximum parameter value of 4096 characters
```

### 3. prod 값으로 바꾸기

```
sed -i '' 's|^APP_BASE_URL=.*|APP_BASE_URL=https://api.pawloop.app|' /tmp/prod.env
sed -i '' "s|^MYSQL_PASSWORD=.*|MYSQL_PASSWORD=$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | cut -c1-24)|" /tmp/prod.env
sed -i '' "s|^MYSQL_ROOT_PASSWORD=.*|MYSQL_ROOT_PASSWORD=$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | cut -c1-24)|" /tmp/prod.env
sed -i '' "s|^JWT_SECRET=.*|JWT_SECRET=$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | cut -c1-48)|" /tmp/prod.env
```

- `APP_BASE_URL` 은 **소셜 로그인 리다이렉트 주소를 만드는 값**입니다([애플 로그인의 구성 요소](apple-sign-in.md)). https 여야 합니다.
- 나머지 셋은 새로 만듭니다. 값을 외울 필요 없습니다 — 서버 안에서만 쓰고, 필요하면 SSM 에서 다시 읽습니다.
- `tr -dc 'A-Za-z0-9'` 로 기호를 빼는 이유는 `sed` 가 `/` 나 `&` 를 특수문자로 읽어 명령이 깨지는 것을 막기 위해서입니다.
- `sed -i ''` 의 따옴표 둘은 **맥 전용**입니다. 리눅스에서는 `sed -i` 만 씁니다.

`APP_PUBLISHED_HOST` 는 손대지 않습니다 — 부팅 스크립트가 `127.0.0.1` 로 덮습니다([#613](https://github.com/sanghyunbang/pawloop/issues/613)).

### 4. 확인 셋 — 숫자로

```
grep -cE '^APP_BASE_URL=|^MYSQL_PASSWORD=|^MYSQL_ROOT_PASSWORD=|^JWT_SECRET=' /tmp/prod.env   # 4
wc -c /tmp/prod.env                                                                            # 4096 미만
echo "원본 $(grep -cE '^[A-Z_]+=' backend/.env) / prod용 $(grep -cE '^[A-Z_]+=' /tmp/prod.env)"  # 같아야 함
```

**이름을 나열하지 않고 세는** 이유가 있습니다 — staging 에서 키 하나가 빠진 것을 눈으로 놓칠 뻔했습니다. 숫자는 틀리면 바로 보입니다.

세 번째는 "크기가 줄어든 건 주석 때문이지 값이 사라진 게 아니다" 를 증명합니다.

### 5. 금고에 넣기

```
aws ssm put-parameter --name "/pawloop/prod/backend/env" --type SecureString --value "file:///tmp/prod.env" --region ap-northeast-2
aws ssm put-parameter --name "/pawloop/prod/backend/deploy-key" --type SecureString --value "file://$HOME/.ssh/pawloop_deploy" --region ap-northeast-2
```

`file://` 로 넘기면 **비밀값이 터미널 기록에 안 남습니다.** 슬래시가 셋인 건 `file://` 뒤에 절대경로 `/tmp/...` 가 붙어서입니다.

배포 키는 staging 때 만든 것을 그대로 씁니다 — 같은 저장소이고 공개키가 이미 깃헙에 등록돼 있습니다.

> 나중에 staging 과 prod 를 따로 폐기할 수 있게 키를 나누는 편이 낫습니다. 지금은 staging 을 곧 지울 거라 나누지 않습니다.

확인은 **이름만** 봅니다.

```
aws ssm describe-parameters --region ap-northeast-2 --query "Parameters[?starts_with(Name,'/pawloop/prod/')].Name" --output text
```

들어간 것을 확인한 **뒤에** 지웁니다.

```
rm /tmp/prod.env
```

### 6. terraform 에 넘길 값 둘 뽑기

```
aws route53 list-hosted-zones-by-name --dns-name pawloop.app --query 'HostedZones[0].Id' --output text
```

`/hostedzone/Z...` 로 나옵니다. **앞의 `/hostedzone/` 은 떼고** 씁니다 — terraform 은 ID 만 받습니다.

```
curl -s https://checkip.amazonaws.com
```

SSH 를 열어 줄 내 공인 IP 입니다. 장소를 옮기면 바뀌고, 그때는 [자주 쓰는 운영 명령](commands.md) 1절의 절차를 따릅니다.

### 7. `terraform.tfvars` 만들기

`backend/infra/terraform/envs/prod/backend/terraform.tfvars.example` 을 복사해 값을 채웁니다. 각 칸의 설명은 그 파일 안 주석에 있습니다.

**이 파일은 깃이 무시합니다.** 내 IP 가 들어가므로 저장소에 올리지 않습니다.

### 8. 무엇이 만들어질지 먼저 본다

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/prod/backend
terraform init
terraform plan
```

`plan` 은 **아무것도 만들지 않습니다.** 보여만 줍니다. 처음이면 이런 것들이 나옵니다.

| 만들어지는 것 | 무엇 |
|:---|:---|
| `aws_eip` | 고정 공인 IP |
| `aws_ebs_volume` | DB 전용 디스크 |
| `aws_route53_record` | `api.pawloop.app` → 그 IP |
| `aws_instance` | 서버 본체 |
| `aws_volume_attachment` | 디스크를 서버에 붙임 |
| `aws_eip_association` | 고정 IP 를 서버에 붙임 |
| IAM 역할 · 정책 · 프로파일 | 서버가 금고를 열 수 있게 하는 신분증 |
| 보안그룹 | 방화벽 — 443·80 은 전 세계, 22 는 내 IP |

### 9. 만든다

```
terraform apply
```

`yes` 를 칩니다. 서버가 켜진 뒤 **10~15분** 동안 스스로 합니다 — 도커 설치, 코드 받기, Gradle 빌드, 컨테이너 기동, **인증서 발급**.

### 10. 확인 — 밖에서 찔러 본다

```
curl -s -o /dev/null -w '%{http_code}\n' https://api.pawloop.app/actuator/health
```

`200` 이면 떴습니다. `https` 인 것이 중요합니다 — 인증서까지 받았다는 뜻입니다.

```
curl -s -o /dev/null -w '%{http_code}\n' https://api.pawloop.app/actuator/prometheus
```

**`404` 여야 합니다.** 200 이 나오면 actuator 차단이 안 걸린 것입니다([#613](https://github.com/sanghyunbang/pawloop/issues/613)). 그 경로는 서버 내부 지표를 전부 내놓습니다.

안 뜨면 서버 안에 들어가 봅니다 — **부팅 스크립트의 실패는 그 서버 안 로그에만 남습니다.**

```
ssh -i <키페어 .pem> ec2-user@api.pawloop.app
sudo tail -100 /var/log/cloud-init-output.log
sudo grep -c BUILDX_VERSION /var/lib/cloud/instance/user-data.txt   # 내 수정이 갔는지
```

---

## 그다음

서버가 뜨면 **소셜 로그인 셋을 붙입니다**([외부 콘솔 설정](external-consoles.md)). 전부 `https://api.pawloop.app` 을 요구해서 지금까지 막혀 있던 것들입니다.

| | 등록할 주소 |
|:---|:---|
| 구글 | `https://api.pawloop.app/login/oauth2/code/google` |
| 카카오 | `https://api.pawloop.app/login/oauth2/code/kakao` |
| 애플 (Services ID) | `https://api.pawloop.app/login/oauth2/code/apple` |

애플은 **도메인 소유 확인**이 추가로 필요하다고 여기 적었었습니다. 2026-12-15 에 확인해 보니, 서버가 그 파일을 내보내지 않는데도 애플은 우리 돌아올 주소를 받아 줍니다. 예전에 한 번 확인을 거쳤는지는 기록이 없어 모릅니다([외부 콘솔 설정 3장](external-consoles.md#3-apple)).

그다음 앱을 그 주소로 빌드해 실기기에서 걸어 봅니다.

---

## 값 하나 바꾸기 — 신고 슬랙 알림 켜기 ([#707](https://github.com/sanghyunbang/pawloop/issues/707))

서버가 뜬 뒤 `.env` 에 줄을 더하는 절차입니다. 처음 만들 때(위 2~5)와 다른 점은 **지금 금고에 있는 것을 받아서 고친다**는 것 하나입니다. terraform 은 안 씁니다.

### 1. 웹훅 받기 (슬랙, 5분)

1. https://api.slack.com/apps → `Create New App` → `From scratch` → 이름 `Pawloop 신고`, 워크스페이스 고르기
2. 왼쪽 `Incoming Webhooks` → 토글 `On` → 맨 아래 `Add New Webhook to Workspace`
3. 채널은 **에러 알림과 다른 채널**(예 `#pawloop-신고`, 미리 만들어 두세요) → `Allow`
4. 나온 `https://hooks.slack.com/services/…` 를 복사합니다. **이 줄은 비밀번호입니다** — 아는 사람은 누구나 그 채널에 글을 씁니다. 채팅에 붙이지 마세요
5. 폰 슬랙에서 그 채널 알림을 켭니다. 이게 "24시간 안에 알아차린다" 의 실체입니다

### 2. 금고에서 받아 한 줄 더하기 (맥에서)

```
rm -f /tmp/prod.env && aws ssm get-parameter --name "/pawloop/prod/backend/env" --with-decryption --query Parameter.Value --output text --region ap-northeast-2 > /tmp/prod.env && wc -l /tmp/prod.env
```

줄 수만 나오고 내용은 화면에 안 찍힙니다. 그다음 줄을 치면 **커서만 깜빡입니다** — 복사한 URL 을 붙여 넣고 엔터. `read -s` 라 화면에도 셸 기록에도 안 남습니다.

```
read -rs URL && printf 'SLACK_REPORT_WEBHOOK_URL=%s\n' "$URL" >> /tmp/prod.env && unset URL && grep -c '^SLACK_REPORT_WEBHOOK_URL=' /tmp/prod.env && wc -c /tmp/prod.env
```

결과는 `1` 과 **4096 미만**이어야 합니다. `2` 가 나오면 이미 그 줄이 있던 것이니 파일을 열어 하나만 남기세요.

### 3. 금고에 다시 넣고 지우기

```
aws ssm put-parameter --name "/pawloop/prod/backend/env" --type SecureString --overwrite --value "file:///tmp/prod.env" --region ap-northeast-2 && rm /tmp/prod.env
```

### 4. 서버에서 코드와 `.env` 를 같이 갈아 끼우기

서버에 들어간 뒤([자주 쓰는 운영 명령](commands.md) §3). **빌드를 먼저** 하고 마지막에 갈아 끼우는 순서라 재시작이 한 번입니다.

```
cd /opt/pawloop-backend/repo && sudo git pull && cd backend && sudo docker compose -f docker-compose.yml -f docker-compose.prod.yml build && sudo bash scripts/refresh-prod-env.sh
```

`refresh-prod-env.sh` 가 금고를 다시 받으면서 `PAWLOOP_DOMAIN`·`ACME_EMAIL` 을 지키고, 키가 줄면 멈추고, 옛 `.env` 를 백업한 뒤 `up -d` 로 새 이미지와 새 `.env` 를 한 번에 물립니다. **손으로 `.env` 를 덮으면 Caddy 가 도메인을 못 읽고 죽어 API 도 같이 죽습니다.** Gradle 이 4~5분 돌고(그동안은 옛 컨테이너가 계속 응답합니다), 그 뒤 컨테이너가 바뀌는 **1~2분 동안 `api.pawloop.app` 이 안 됩니다** — 무중단이 아닙니다.

### 5. 확인

앱에서 아무 글이나 신고하고 슬랙에 한 줄이 오는지 봅니다. 안 오면:

```
sudo docker logs heattrip-backend 2>&1 | grep -E '\[SLACK\]|신고 알림'
```

| 보이는 줄 | 뜻 |
|:---|:---|
| `신고 알림이 안 나갔다` | 2~4 가 안 먹었습니다. `.env` 에 줄이 있는지 `grep -c '^SLACK_REPORT_WEBHOOK_URL=' .env` 로만 세어 보세요(값은 안 찍힙니다) |
| `[SLACK] send failed` | URL 이 틀렸거나 슬랙이 거절했습니다. 1 부터 다시 |
| 아무 줄도 없음 | 신고 자체가 안 들어왔습니다 — 앱이 `api.pawloop.app` 을 보는지부터 |

에러 알림(`SLACK_WEBHOOK_URL`·`OBSERVABILITY_SLACK_ENABLED`)과는 **별개**입니다 — 그쪽을 안 켜도 신고 알림은 옵니다. 에러 알림 켜는 절차는 [#716](https://github.com/sanghyunbang/pawloop/issues/716) 에서 문서로 옮깁니다.

---

## 진행 기록

여기 아래에 그때그때 댓글로 남깁니다.
