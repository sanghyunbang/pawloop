# AWS staging 배포 절차 — IAM 부터 apply 까지 (살아 있는 문서)

> 2026-12-10 에 깃헙 이슈 [#600](https://github.com/sanghyunbang/pawloop/issues/600) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

> AWS 에 처음 띄우는 절차를 처음부터 끝까지 적어 둔 살아 있는 문서입니다. 다시 할 때, 두 번째 환경을 만들 때, 혹은 "그때 왜 그랬더라" 할 때 여기를 봅니다.
>
> 실제 작업은 [#598](https://github.com/sanghyunbang/pawloop/issues/598) 에서 하고, 절차와 이유는 여기에 남깁니다.

---

## 0. 지금 어디까지 왔나

- [x] **IAM 사용자 + 액세스 키** — 콘솔에서 만들고 `.csv` 보관
- [x] **EC2 키페어** — `pawloop-staging`, `.pem` 보관
- [x] **VPC ID · 서브넷 ID** 확인
- [x] **도구 설치** — 맥에 `awscli` · `terraform`, `aws configure` 까지
- [x] **저장소 최신화** — 맥 클론을 `main` 으로
- [ ] **`.env` 를 SSM 에**
- [ ] **배포 키** — 만들기 → 깃헙 등록 → SSM
- [ ] `terraform.tfvars` 작성
- [ ] `terraform init` → `plan` → `apply`

작업은 **맥북**에서 합니다. AWS 자격과 `.pem` 이 거기 있습니다.

---

## 1. 무엇을 만드나

테라폼 코드를 읽고 확인한 것입니다(`backend/infra/terraform/envs/staging/backend`).

**만드는 것**

| 리소스 | 무엇 |
|:---|:---|
| EC2 한 대 | Amazon Linux 2023 + Docker. 여기에 앱·MySQL 이 컨테이너로 올라갑니다 |
| 보안그룹 | 그 서버의 방화벽. 22(SSH)와 8080(앱)만 엽니다 |
| IAM 역할 + 인스턴스 프로파일 | **그 서버가 SSM 금고를 읽을 권한** 하나뿐입니다 |

**만들지 않는 것** — 나중에 놀라지 않으시게 적어 둡니다.

| 없는 것 | 그래서 |
|:---|:---|
| RDS | MySQL 이 **그 서버 안의 컨테이너**입니다. 서버가 죽으면 DB 도 같이 죽습니다 |
| 로드밸런서 · https | `http://<공인IP>:8080` 으로 답합니다 |
| **Elastic IP** | **껐다 켜면 공인 IP 가 바뀝니다** |
| VPC · 서브넷 · 키페어 | 만들지 않고 **이미 있는 것**을 가져다 씁니다 |

---

## 2. 열쇠가 네 개다 — 여기서 제일 헷갈립니다

| 열쇠 | 누구 것 | 어디에 두나 | 쓰는 때 |
|:---|:---|:---|:---|
| IAM 액세스 키 (`.csv`) | **사람 손** | 맥의 `aws configure` | 사람이 AWS 에 명령할 때 |
| EC2 키페어 (`.pem`) | **사람 손** | 맥에 파일로 | 사람이 서버에 SSH 로 들어갈 때 |
| **배포 키**(개인키) | **서버** | AWS 금고(SSM) | 서버가 깃헙에서 코드 받을 때 |
| **`.env`** | **서버** | AWS 금고(SSM) | 서버가 앱을 띄울 때 |

앞의 둘은 **사람이 쓰는 열쇠**, 뒤의 둘은 **서버가 쓰는 열쇠**입니다.

서버는 켜지는 순간 **혼자**입니다. 사람이 로그인해서 뭘 넣어 주지 않습니다. 그래서 서버가 쓸 것은 미리 금고에 넣어 두고, 서버에게는 **금고를 읽을 권한만** 줍니다.

---

## 3. 사람이 하는 일 (준비)

```mermaid
sequenceDiagram
    autonumber
    actor 나 as 운영자 (맥북)
    participant AWS as AWS 콘솔
    participant GH as 깃헙
    participant SSM as AWS 금고 (SSM)

    나->>AWS: IAM 사용자 만들기 + 액세스 키 발급
    AWS-->>나: .csv (액세스 키)
    Note over 나: aws configure 로 맥에 넣는다

    나->>AWS: EC2 키페어 만들기
    AWS-->>나: .pem (서버 들어갈 열쇠)

    나->>AWS: 기본 VPC 의 VPC ID · 퍼블릭 서브넷 ID 확인

    Note over 나: ssh-keygen 한 번 →<br/>개인키 + 공개키 두 파일
    나->>GH: 공개키를 Deploy keys 에 등록
    나->>SSM: 개인키를 SecureString 으로 저장
    나->>SSM: .env 를 SecureString 으로 저장
```

---

## 4. 서버가 켜질 때 (자동, 사람 없음)

```mermaid
sequenceDiagram
    autonumber
    participant TF as terraform (맥북)
    participant EC2 as EC2 서버
    participant SSM as AWS 금고
    participant GH as 깃헙

    TF->>EC2: 서버 생성 + IAM 역할 부착
    Note over EC2: 역할 = "이 금고 두 칸을 읽어도 된다"

    EC2->>EC2: 부팅 — docker · git · awscli 설치
    EC2->>SSM: 배포 키 주세요
    Note over EC2,SSM: 비밀번호를 안 댄다.<br/>역할이 붙어 있어 AWS 가 알아서 허락
    SSM-->>EC2: 개인키
    EC2->>EC2: /root/.ssh/deploy_key 에 쓰고 권한 600

    EC2->>GH: 그 열쇠로 git clone
    Note over GH: 등록된 공개키와 맞춰 본다
    GH-->>EC2: 코드

    EC2->>SSM: .env 주세요
    SSM-->>EC2: .env
    EC2->>EC2: docker compose up -d --build
    Note over EC2: 앱 + MySQL 컨테이너가 뜬다<br/>Flyway 가 빈 DB 에 스키마를 만든다
```

**깃헙과 AWS 는 서로 모릅니다.** 통신하지도 않습니다. 둘을 잇는 것은 **열쇠 한 쌍**뿐입니다 — 자물쇠는 깃헙에, 열쇠는 금고에.

---

## 5. 단계별

### 5-1. IAM 사용자 + 액세스 키

**왜** — 루트 계정으로 매일 작업하지 않습니다. 그리고 terraform 이 AWS 에 명령하려면 자격이 필요합니다.

1. `IAM → 사용자 → 사용자 생성`
2. 이름: `terraform-pawloop`
3. **"AWS Management Console 에 대한 사용자 액세스 권한 제공" 은 체크하지 않습니다** — 콘솔 로그인용이 아니라 CLI 전용입니다
4. 권한: `직접 정책 연결` → `AdministratorAccess` (처음엔 넓게, 나중에 좁힙니다)
5. 만든 뒤 → `보안 자격 증명` 탭 → `액세스 키 만들기` → 사용 사례 `명령줄 인터페이스(CLI)`
6. **비밀 액세스 키는 그 화면에서만 보입니다.** `.csv` 를 받아 두세요

확인:

```
aws sts get-caller-identity
```

### 5-2. EC2 키페어

**왜** — 나중에 서버 안을 들여다볼 때 SSH 로 들어가야 합니다. 로그를 보거나 손으로 고칠 때.

1. `EC2 → 네트워크 및 보안 → 키 페어 → 키 페어 생성`
2. 이름 `pawloop-staging`, 유형 `RSA`, 형식 `.pem`
3. 파일이 자동으로 내려받아집니다. **다시 못 받습니다**

terraform 에는 **이름만** 들어갑니다. 파일 내용은 안 씁니다.

### 5-3. VPC · 서브넷

**개념**

- **VPC** — AWS 안의 내 전용 사설 네트워크. 아파트 **단지**. 계정마다 **기본 VPC 가 이미 있습니다**
- **서브넷** — 단지 안의 **동**. 인터넷으로 나가는 길이 있으면 퍼블릭, 없으면 프라이빗

우리는 EC2 를 **퍼블릭 서브넷**에 둡니다 — 그래야 SSH 로 들어가고 브라우저로 열 수 있습니다.

1. `VPC → VPC` → `기본 VPC = 예` 인 것의 **VPC ID**
2. `VPC → 서브넷` → 그 VPC 의 것 중 **`퍼블릭 IPv4 주소 자동 할당 = 예`** 인 것의 **서브넷 ID`**

둘 다 비밀이 아닙니다.

### 5-4. 도구 설치

맥:

```
brew install awscli
brew tap hashicorp/tap && brew install hashicorp/tap/terraform
```

윈도우:

```
winget install --id Amazon.AWSCLI -e
winget install --id HashiCorp.Terraform -e
```

그다음 `aws configure` 로 `.csv` 값을 **직접** 넣습니다. 리전은 `ap-northeast-2`.

### 5-5. `.env` 를 SSM 에

**왜** — 서버가 앱을 띄우려면 DB 비번·API 키가 필요합니다. 저장소에 넣을 수 없고(비밀), 서버에 손으로 넣을 수도 없습니다(자동으로 떠야 하니까). 그래서 금고에 두고 서버가 꺼내 씁니다.

**개발용을 그대로 올리면 안 됩니다.** 사본을 만들어 고칩니다.

```
cd ~/Projects/heattrip
rm -f /tmp/staging.env
grep -vE '^[[:space:]]*(#|$)' backend/.env > /tmp/staging.env

echo 'APP_PUBLISHED_HOST=0.0.0.0' >> /tmp/staging.env
sed -i '' 's|^APP_BASE_URL=.*|APP_BASE_URL=http://localhost:8080|' /tmp/staging.env
sed -i '' "s|^MYSQL_PASSWORD=.*|MYSQL_PASSWORD=$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | cut -c1-24)|" /tmp/staging.env
sed -i '' "s|^MYSQL_ROOT_PASSWORD=.*|MYSQL_ROOT_PASSWORD=$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | cut -c1-24)|" /tmp/staging.env
sed -i '' "s|^JWT_SECRET=.*|JWT_SECRET=$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | cut -c1-48)|" /tmp/staging.env
```

| 고치는 값 | 왜 |
|:---|:---|
| `APP_PUBLISHED_HOST=0.0.0.0` | 기본값이 `127.0.0.1` 이라 **앱 포트가 서버 안쪽에만 열립니다.** 서버는 떠 있는데 브라우저로 못 엽니다 |
| `APP_BASE_URL` | 서버 IP 를 아직 모르니 임시. 뜬 뒤에 고칩니다 |
| `MYSQL_PASSWORD` · `MYSQL_ROOT_PASSWORD` · `JWT_SECRET` | **개발 비번을 서버에 재사용하지 않습니다** |

확인 — **개수를 셉니다**(이름만 나열하면 빠진 걸 놓칩니다):

```
grep -cE '^APP_PUBLISHED_HOST=|^APP_BASE_URL=|^MYSQL_PASSWORD=|^MYSQL_ROOT_PASSWORD=|^JWT_SECRET=' /tmp/staging.env
wc -c /tmp/staging.env
echo "원본: $(grep -cE '^[A-Z_]+=' backend/.env) / 서버용: $(grep -cE '^[A-Z_]+=' /tmp/staging.env)"
```

`5` · `4096 미만` · `서버용이 원본보다 1 많음` 이면 됩니다.

올리기:

```
aws ssm put-parameter --name "/heat-trip/staging/backend/env" --type SecureString --value "file:///tmp/staging.env" --region ap-northeast-2
```

확인하고 지우기:

```
aws ssm get-parameter --name "/heat-trip/staging/backend/env" --with-decryption --query 'Parameter.Value' --output text --region ap-northeast-2 | grep -c '^'
rm /tmp/staging.env
```

`SecureString` = 암호화 보관. `file://` = 값을 타이핑하지 말고 파일에서 읽으라는 뜻 — **터미널 기록에 비밀이 안 남습니다.**

### 5-6. 배포 키

**왜** — 이 저장소는 **비공개**입니다. 서버가 켜지면서 스스로 코드를 받아야 하는데, 아무나 받을 수 없으니 열쇠가 필요합니다.

깃헙의 deploy key 는 **그 저장소 하나에만** 통하고 **읽기 전용**으로 만들 수 있습니다. 개인 계정 토큰과 달리 다른 저장소·계정 설정에는 아무 권한이 없습니다.

**① 열쇠 한 쌍 만들기** — 명령 하나가 파일 **두 개**를 만듭니다

```
ssh-keygen -t ed25519 -C "pawloop-staging-deploy" -f ~/.ssh/pawloop_deploy -N ""
```

| 파일 | 뭐냐 | 어디로 |
|:---|:---|:---|
| `pawloop_deploy` | **개인키** = 열쇠 | AWS 금고. 절대 공개 금지 |
| `pawloop_deploy.pub` | **공개키** = 자물쇠 | 깃헙. 공개돼도 안전 |

수학적으로 짝이라 **자물쇠로는 문을 못 엽니다.** 열쇠만 엽니다.

`-N ""` 는 열쇠에 암호를 걸지 않는다는 뜻입니다 — 서버가 자동으로 써야 해서 암호를 물으면 안 됩니다.

**② 자물쇠를 깃헙에**

```
cat ~/.ssh/pawloop_deploy.pub
```

저장소 → `Settings` → `Deploy keys` → `Add deploy key`

| 칸 | 넣을 것 |
|:---|:---|
| **Title** | `pawloop-staging` — 사람이 알아보는 이름표. 아무거나 됩니다 |
| **Key** | 위 출력 **한 줄 전체** (`ssh-ed25519` 로 시작) |
| **Allow write access** | **체크하지 않습니다** |

**③ 열쇠를 금고에**

```
aws ssm put-parameter --name "/heat-trip/staging/backend/deploy-key" --type SecureString --value "file://$HOME/.ssh/pawloop_deploy" --region ap-northeast-2
```

**②만 하면** 서버가 열쇠를 구할 데가 없어 코드를 못 받습니다.
**③만 하면** 깃헙에 맞는 자물쇠가 없어 거절당합니다. **둘 다** 해야 합니다.

금고 상태 확인 — 이름만 나옵니다:

```
aws ssm describe-parameters --region ap-northeast-2 --query "Parameters[].Name" --output text
```

### 5-7. `terraform.tfvars`

`terraform.tfvars.example` 을 복사해 값을 채웁니다. **이 파일은 커밋하지 않습니다**(`.gitignore` 에 있습니다).

| 값 | 어디서 |
|:---|:---|
| `vpc_id` · `subnet_id` | 5-3 |
| `key_name` | 5-2 의 키페어 **이름** |
| `allowed_ssh_cidr_blocks` | 내 공인 IP + `/32` — `https://checkip.amazonaws.com` 에서 확인 |
| `backend_app_allowed_cidr_blocks` | 브라우저로만 볼 거면 같은 IP + `/32` |
| `repo_url` | **SSH 형식** `git@github.com:소유자/저장소.git` — https 로 적으면 코드를 못 받습니다 |
| `repo_deploy_key_ssm_parameter_name` | `/heat-trip/staging/backend/deploy-key` |
| `app_env_ssm_parameter_name` | `/heat-trip/staging/backend/env` |
| `instance_type` | `t3.medium`. **그 서버에서 Gradle 빌드까지 돌아서** 너무 작으면 빌드가 죽습니다 |
| `enable_observability` | 첫 확인이면 `false` (Prometheus·Grafana 를 끕니다) |

> **집 인터넷 IP 는 바뀝니다.** 어느 날 SSH 가 안 되면 고장이 아니라 IP 가 바뀐 것입니다. 보안그룹 규칙의 IP 만 고치면 됩니다.

### 5-8. `init` → `plan` → `apply`

```
cd backend/infra/terraform/envs/staging/backend
terraform init
terraform plan
```

**`plan` 은 무엇을 만들지 보여만 주고 아무것도 만들지 않습니다.** 여기서 목록을 확인합니다.

이상 없으면:

```
terraform apply
```

여기서 **실제로 AWS 에 서버가 생기고 요금이 시작됩니다.**

> `backend.tf` 를 만들지 않으면 테라폼 상태가 **그 기계의 파일**로 남습니다. 혼자 처음 띄울 때는 그게 간단합니다. 둘째 사람이 붙거나 여러 기계에서 돌릴 때 S3 + DynamoDB 로 옮깁니다.

### 5-9. 뜬 뒤에 할 일

```
terraform output backend_public_ip
```

1. 브라우저로 `http://<공인IP>:8080/actuator/health` 를 엽니다
2. `APP_BASE_URL` 을 실제 주소로 고쳐 SSM 을 갱신합니다
3. 안 뜨면 SSH 로 들어가 로그를 봅니다

```
ssh -i ~/.ssh/pawloop-staging.pem ec2-user@<공인IP>
sudo cat /var/log/cloud-init-output.log
sudo docker compose -f /opt/heattrip-backend/repo/backend/docker-compose.yml logs
```

부팅 스크립트의 실패는 **그 서버 안 로그에만 남습니다.** 밖에서는 "안 뜬다" 로만 보입니다.

---

## 6. 겪은 에러와 원인 (기록)

| 에러 | 원인 | 고친 법 |
|:---|:---|:---|
| `ValidationException: maximum parameter value of 4096 characters` | `.env` 가 6,579자. SSM 기본 칸은 4,096자까지 | 주석·빈 줄을 걷어내 2,133자로 |
| `APP_PUBLISHED_HOST` 가 파일에 안 들어감 | 원본 `.env` 마지막 줄에 **줄바꿈이 없어서** `>>` 로 덧붙인 줄이 마지막 값 뒤에 달라붙음 (`TOUR_API_SECRET=xxxAPP_PUBLISHED_HOST=0.0.0.0`) | `grep` 으로 다시 쓰면 줄 단위로 정리됨 |
| `ParameterNotFound` | 앞 단계가 실패해서 애초에 안 올라감 | 앞 에러부터 |

---

## 7. 요금

- **EC2 는 끄면 컴퓨팅 요금이 멈춥니다**(디스크 요금은 남습니다). 확인할 때만 켜는 게 제일 쌉니다
- `t3.medium` 24시간 단가는 **아직 확인하지 않았습니다**
- SSM 기본 칸은 무료입니다. 4,096자를 넘겨 `Advanced` 를 쓰면 **월 $0.05 정도**가 붙습니다
- 예산 알림(`Billing → Budgets`)을 걸어 두시길 권합니다

---

## 8. 관련

- [#598](https://github.com/sanghyunbang/pawloop/issues/598) — 실제 작업
- [#599](https://github.com/sanghyunbang/pawloop/issues/599) — 부팅을 막던 다섯을 고친 PR
- `backend/infra/terraform/envs/staging/backend/README.md` — 저장소 안의 같은 절차
- [#597](https://github.com/sanghyunbang/pawloop/issues/597) — 패키지명을 Pawloop 으로 (지금은 보류. SSM 경로·태그의 `heat-trip` 은 나중에 바꿔도 쌉니다)
