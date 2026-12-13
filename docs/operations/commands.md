# 자주 쓰는 운영 명령 — 장소를 옮겼을 때·서버 확인·배포·로그 (살아 있는 문서)

> 2026-12-10 에 깃헙 이슈 [#607](https://github.com/sanghyunbang/pawloop/issues/607) 에서 옮겨 왔습니다([#894](https://github.com/sanghyunbang/pawloop/issues/894)). 이제 이 파일이 정본입니다.

복붙해서 쓰는 명령 모음입니다. 명령마다 `cd` 가 들어 있어서 어디서 치든 됩니다.

처음 만든 절차(IAM → 키페어 → SSM → terraform)는 [스테이징 배포 절차](staging-deploy.md) 에 있습니다. 여기는 **만든 뒤에 반복해서 쓰는 것**만 모읍니다.

맥북 기준입니다. 저장소는 `~/Projects/heattrip`, terraform 폴더는 `~/Projects/heattrip/backend/infra/terraform/envs/staging/backend` 입니다.

---

## 1. 장소를 옮겼다 — 서버에 못 붙는다

### 증상

```
Read from remote host <스테이징 공인 IP>: Can't assign requested address
client_loop: send disconnect: Broken pipe
```

또는 `curl` 이 계속 `000` 인데 서버는 멀쩡한 경우.

### 왜

보안그룹이 **IP 하나만** 열어 둔 화이트리스트입니다.

```hcl
allowed_ssh_cidr_blocks         = ["203.0.113.10/32"]   # 실제로는 내 공인 IP
backend_app_allowed_cidr_blocks = ["203.0.113.10/32"]   # 위와 같은 주소
```

`/32` 는 **딱 그 주소 하나**라는 뜻입니다. 집·카페·회사를 옮기면 공인 IP 가 바뀌고, 그 순간부터 방화벽이 문 앞에서 막습니다. 서버는 돌고 있습니다.

### 고치기

**① 지금 IP 확인**

```
curl -s https://checkip.amazonaws.com
```

**② tfvars 의 IP 를 지금 것으로 바꾸기** — 원본은 `.bak` 으로 남습니다

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && NEWIP=$(curl -s https://checkip.amazonaws.com) && echo "새 IP: $NEWIP" && cp terraform.tfvars terraform.tfvars.bak && sed -i '' -E "s|[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/32|$NEWIP/32|g" terraform.tfvars && grep -n '/32' terraform.tfvars
```

`/32` 줄 **두 개**가 새 IP 로 보여야 합니다.

**③ 무엇이 바뀌는지 보기**

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && terraform plan
```

```
# aws_security_group.this will be updated in-place
Plan: 0 to add, 1 to change, 0 to destroy
```

**보안그룹만 바뀌면 인스턴스는 그대로입니다.** 서버도 DB 도 안 죽습니다.

`must be replaced` 가 같이 나오면 부팅 스크립트가 바뀐 것입니다 — 그때는 4번을 읽으세요.

**④ 적용**

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && terraform apply
```

`yes` 를 칩니다. 몇 초면 끝납니다.

### 매번 하기 싫으면

자주 가는 곳들을 목록에 다 넣어 둡니다.

```hcl
allowed_ssh_cidr_blocks = [
  "203.0.113.10/32",   # 집
  "1.2.3.4/32",          # 사무실
]
```

예시의 `203.0.113.10` 은 문서용으로 비워 둔 대역(RFC 5737)입니다. **진짜 IP 는 여기에도 저장소에도 적지 않습니다** — `terraform.tfvars` 는 깃이 무시하는 파일이고, 그게 그 값이 사는 유일한 자리입니다.

**`0.0.0.0/0` 으로 열지 마세요.** 8080 에는 인증 없이 열린 경로가 있고, 22 는 전 세계 스캔 대상입니다.

---

## 2. 서버가 살아 있나

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && curl -s -o /dev/null -w '%{http_code}\n' --max-time 5 "http://$(terraform output -raw backend_public_ip):8080/actuator/health"
```

| 숫자 | 뜻 |
|:---|:---|
| `200` | 제대로 돈다 |
| `000` | 못 붙는다 — 아직 부팅 중이거나, **IP 가 바뀌어 막혔거나**(1번), 앱이 죽었거나 |
| `503` | 앱은 떴는데 스스로 아프다고 한다 (DB 연결 등) |

지금 주소만 알고 싶으면:

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && terraform output -raw backend_public_ip
```

---

## 3. 서버 안에 들어가기

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && ssh -i ~/.ssh/pawloop-staging.pem ec2-user@$(terraform output -raw backend_public_ip)
```

`.pem` 을 다른 데 두셨으면 그 경로로 바꾸세요. 처음 한 번은 `chmod 400 <경로>` 가 필요합니다 — ssh 는 남이 읽을 수 있는 열쇠 파일을 거부합니다.

인스턴스를 새로 만들면 지문을 다시 묻습니다. `yes`.

**나올 때는 `exit` 또는 `Ctrl` + `D`.**

### 서버 안에서 — 컨테이너 상태

```
cd /opt/heattrip-backend/repo/backend && sudo docker compose -f docker-compose.yml ps
```

| 보이는 것 | 뜻 |
|:---|:---|
| `Up 2 minutes (healthy)` | 제대로 돈다 |
| `Up 2 minutes (health: starting)` | 아직 부팅 중 (최대 90초) |
| `Up 2 minutes (unhealthy)` | 살아는 있는데 응답을 못 한다 |
| `Up 13 seconds` 인데 `CREATED` 는 한참 전 | **죽었다 살아나기를 반복 중** |

### 서버 안에서 — 로그

앱 로그:

```
sudo docker logs --tail 50 heattrip-backend
```

자바 스택은 길지만 **읽을 것은 맨 마지막 `Caused by` 하나**입니다. 위쪽은 "그것 때문에 이것도 못 만들었다" 의 연쇄입니다.

부팅 스크립트 로그 (서버가 켜질 때 딱 한 번 도는 것):

```
sudo tail -100 /var/log/cloud-init-output.log
```

**부팅 스크립트의 실패는 이 로그에만 남습니다.** 밖에서는 "안 뜬다" 로만 보입니다.

내가 고친 부팅 스크립트가 실제로 이 서버까지 갔는지:

```
sudo grep -c BUILDX_VERSION /var/lib/cloud/instance/user-data.txt
```

cloud-init 은 받은 부팅 스크립트를 그 파일에 그대로 남깁니다. `0` 이면 옛 스크립트가 간 것이고, `1` 이상이면 갔는데도 안 되는 것입니다. **"내 수정이 갔는가" 와 "갔는데도 안 되는가" 를 가르는 자리입니다.**

---

## 4. 코드를 고쳐서 다시 배포

**terraform 을 쓰지 않습니다.** terraform 은 상자를 만드는 도구이지 코드를 올리는 도구가 아닙니다.

서버에 들어간 뒤:

```
cd /opt/heattrip-backend/repo && sudo git pull
```

```
cd /opt/heattrip-backend/repo/backend && sudo docker compose -f docker-compose.yml up -d --build
```

`sudo` 를 붙이는 이유는 깃헙 열쇠가 `/root/.ssh/deploy_key` 에 있어서 `ec2-user` 로는 못 읽기 때문입니다.

**Gradle 이 다시 돌아 4~5분 걸립니다.** 화면이 멈춘 것처럼 보여도 기다리세요.

이 방법은 **DB 를 안 건드립니다.** 앱 컨테이너만 새로 만들고 MySQL 컨테이너는 그대로 둡니다.

### ⚠️ 부팅 스크립트를 고쳤을 때는 다르다

`user_data*.tftpl` 을 고치고 `terraform apply` 하면 `user_data_replace_on_change = true` 때문에 **인스턴스가 통째로 교체됩니다.** MySQL 이 그 서버 안의 컨테이너라 **데이터가 같이 사라집니다.**

`plan` 에 이 줄이 보이면 그 뜻입니다.

```
# aws_instance.this must be replaced
      ~ user_data = ... # forces replacement
```

**Elastic IP 가 없어서 교체하면 공인 IP 도 바뀝니다.**

---

## 5. 안 쓸 때 꺼 두기 (요금)

`t3.medium` 은 프리 티어가 아닙니다. 중지하면 시간 요금은 멈추고 디스크 요금만 남습니다.

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && aws ec2 stop-instances --instance-ids $(terraform output -raw backend_instance_id) --region ap-northeast-2
```

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && aws ec2 start-instances --instance-ids $(terraform output -raw backend_instance_id) --region ap-northeast-2
```

**중지·시작은 교체가 아닙니다.** 디스크가 그대로라 DB 데이터가 살아 있습니다.

다만 두 가지 주의:

- **공인 IP 가 바뀝니다** (Elastic IP 없음). 그리고 terraform 은 그걸 모릅니다 — `terraform output` 은 상태 파일에 적힌 옛 IP 를 그대로 말합니다. 새로 켠 뒤에는 이걸 먼저 돌려 상태를 갱신하세요.

  ```
  cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend && terraform apply -refresh-only
  ```

- 컨테이너가 부팅 때 자동으로 다시 뜨는지는 **아직 확인 안 했습니다.** compose 에 `restart: unless-stopped` 가 있고 도커 서비스가 enable 돼 있어 뜰 것으로 보이지만, 실제로 껐다 켜 본 적이 없습니다. 처음 해 보실 때 확인하고 이 줄을 고쳐 주세요.

---

## 6. terraform 명령

| 하려는 것 | 명령 |
|:---|:---|
| 무엇이 바뀔지 보기 (아무것도 안 만듦) | `terraform plan` |
| 적용 | `terraform apply` → `yes` |
| 지금 주소 등 출력값 | `terraform output` |
| 실제 상태를 읽어 상태 파일 갱신 | `terraform apply -refresh-only` |
| **전부 삭제** | `terraform destroy` |

전부 이 폴더에서 칩니다.

```
cd ~/Projects/heattrip/backend/infra/terraform/envs/staging/backend
```

### ⚠️ 상태 파일

`terraform.tfstate` 가 그 폴더에, **맥북에만** 있습니다. 깃헙에 안 올라갑니다(`backend/.gitignore:74`).

이 파일을 잃으면 terraform 이 "내가 만든 게 없다" 고 판단해서 **같은 것을 또 만듭니다.** 진짜 서버는 살아남아 요금만 나갑니다.

**당분간 terraform 은 맥북에서만 돌립니다.**

---

## 7. 하지 말 것

| | 왜 |
|:---|:---|
| 보안그룹을 `0.0.0.0/0` 으로 열기 | 8080 에 인증 없는 경로가 있고 22 는 스캔 대상 |
| 코드 배포를 `terraform apply` 로 하기 | 부팅 스크립트가 바뀌면 인스턴스가 교체되고 DB 가 사라짐 |
| `terraform.tfstate` 가 든 폴더 지우기 | 위 참조 |
| 윈도우 기기에서 `terraform apply` | 상태 파일이 거기 없어서 또 만듦 |
| SSM 에 올린 `backend/.env` 를 터미널에 출력 | 비밀값이 셸 기록에 남음. 확인은 줄 수만 세기 |



---

## 8. 도메인 관리 (Route 53)

`pawloop.app` — 2026-09-17 등록, 만료 2027-09-17.

**경로**: AWS 콘솔 → Route 53 → **Registered domains** → `pawloop.app`

### 켜 둬야 하는 것 둘

| 설정 | 있어야 할 값 | 없으면 |
|:---|:---|:---|
| **자동 갱신** | **활성** | 만료일에 도메인을 잃는다. 그러면 **로그인이 통째로 죽는다** — 구글·카카오·애플의 리다이렉트 주소가 전부 이 도메인이다 |
| **이전 잠금** (transfer lock) | **활성** | 계정이 털렸을 때 도메인째로 다른 등록기관에 넘어갈 수 있다 |

이전 잠금은 **작업 ▼** 에서 켭니다. 무료이고, 진짜로 옮길 일이 생기면 그때 끄면 됩니다.

> 등록 직후에는 ICANN 규칙으로 60일간 이전이 막혀 있습니다. 그 뒤부터 이 설정이 실제로 일합니다.

### 건드리지 않는 것

- **DNSSEC** — 지금은 구성하지 않습니다. 관리 부담이 늘고, 키 교체를 잘못하면 **도메인이 통째로 안 잡힙니다.** 나중에 따로 판단할 일입니다.
- **이름 서버** — Route 53 이 자동으로 잡아 둔 `awsdns-*` 넷을 그대로 둡니다. 여기를 바꾸면 DNS 가 통째로 끊깁니다.

### 개인정보

연락처 넷(등록·관리·기술·결제)에 **실제 이름·주소·전화번호**가 들어갑니다. 허위 정보는 등록기관이 도메인을 정지시킬 수 있어 진짜 값을 넣어야 합니다.

**개인 정보 보호(Privacy protection)가 켜져 있으면** 그 값들이 공개 whois 조회에서 가려집니다 — 현재 넷 다 켜져 있습니다. 이 화면은 스크린샷으로 공유할 때 조심해야 합니다.

### 갱신 전에 확인할 것 (매년)

- 결제 수단이 살아 있는가 — 카드 만료로 자동 갱신이 실패하는 것이 도메인을 잃는 가장 흔한 경로다
- 등록 연락처 이메일이 아직 받아지는 이메일인가 — 갱신·이전 경고가 그리로 간다

/home/nobody/planted-by-908 — 검증용 한 줄. 이 PR 은 머지하지 않습니다(#908)
