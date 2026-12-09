# WebOps 외부 공개 (Oracle Cloud 무료 서버)

로그인 없이 인터넷에 여는 **공개 데모 모드**로 띄웁니다.
첫 화면 주소는 GitHub Pages(`https://jontnkm.github.io/webops/index.html`)이고, 그 페이지가 이 서버로 넘겨 줍니다.

```
방문자 → jontnkm.github.io/webops (안내 페이지) → https://<공인IP>.sslip.io (Caddy: https) → WebOps 컨테이너
```

## 공개 모드에서 달라지는 것 (`server/src/main/resources/application-public.properties`)

| 항목 | 공개 모드 |
|---|---|
| 검사 기록 삭제 | 막음 (버튼도 숨김) |
| 정기 검사 화면 | 막음 (메뉴 숨김) |
| 검사 시작 | 한 사람(IP)당 1시간에 6번 |
| 동시 검사 | 1건 (나머지는 대기) |
| 사이트 전체 점검 | 최대 30페이지 |
| 내부망·서버 자신·클라우드 메타데이터 주소 | 검사 금지 + 방화벽으로 컨테이너의 내부 주소 연결 차단(리다이렉트 포함) |
| DB 관리 화면(`/h2-console`) | 꺼짐 |
| CSS·글꼴 | 주소에 내용 해시가 붙어 디자인을 바꾸면 바로 새 파일을 받음 |

## 1. Oracle Cloud 가입

1. https://www.oracle.com/cloud/free/ → **Start for free**
2. 나라: 대한민국, 이메일 인증
3. **홈 지역(Home Region)은 나중에 바꿀 수 없습니다.** 무료 서버는 홈 지역에서만 만들 수 있어요.
   **`Japan Central (Osaka)`** 추천 (`Japan East (Tokyo)`도 가능). 서울은 2026년 신규 가입 목록에 없고, 춘천(South Korea North)은 무료 ARM 서버를 만들 수 없습니다.
   서버가 일본에 있으면 검사도 일본 IP로 나가서, 해외 접속을 막아 둔 국내 공공기관 사이트는 "접속 불가"로 나올 수 있습니다.
4. 카드 인증 (확인용으로 소액이 잠깐 잡혔다가 취소됩니다. 무료 범위 안에서는 돈이 나가지 않음)
5. 가입 완료 메일이 오고 콘솔에 들어갈 수 있으면 끝 (몇 분~길면 하루)

> 계정을 유료(Pay As You Go)로 바꾸지 않으면 무료 범위를 넘는 자원은 아예 만들 수 없어 안전합니다.

## 2. 서버 만들기

콘솔 왼쪽 메뉴 → **Compute → Instances → Create instance**

| 항목 | 고를 것 |
|---|---|
| Image | **Canonical Ubuntu 24.04** |
| Shape | **Ampere → VM.Standard.A1.Flex**, OCPU **2**, 메모리 **12GB** (Always Free 표시 확인) |
| Networking | 새 VCN + 공용 서브넷, **Assign a public IPv4 address** 켜기 |
| SSH keys | **Generate a key pair for me** → 개인 키(.key) 내려받아 잘 보관 |
| Boot volume | 기본값 (무료 범위 200GB 안) |

"Out of capacity"(자리 없음)가 나오면 다른 Availability Domain을 고르거나 몇 시간 뒤 다시 시도합니다.
만들어지면 인스턴스 화면의 **Public IP address**를 적어 두세요.

## 3. 웹 포트 열기 (콘솔)

인스턴스 화면 → Subnet 이름 → **Security Lists** → Default Security List → **Add Ingress Rules**

| Source CIDR | IP Protocol | Destination Port |
|---|---|---|
| `0.0.0.0/0` | TCP | `80` |
| `0.0.0.0/0` | TCP | `443` |

(서버 안의 방화벽은 아래 setup.sh가 엽니다.)

## 4. 서버에 접속해서 띄우기

Windows PowerShell에서:

```powershell
ssh -i C:\경로\ssh-key.key ubuntu@<공인 IP>
```

서버 안에서:

```bash
sudo apt-get update && sudo apt-get install -y git
git clone https://github.com/Jontnkm/webops.git
cd webops
sudo bash deploy/setup.sh <공인 IP>
```

처음엔 이미지를 만드느라 10분 넘게 걸립니다. 끝나면 `https://<공인IP를 -로 바꾼 것>.sslip.io` 주소가 나옵니다.
(예: 140.238.12.34 → `https://140-238-12-34.sslip.io`. sslip.io는 IP를 주소로 바꿔 주는 무료 서비스이고, 인증서는 Caddy가 자동으로 받습니다.)

## 5. 운영

```bash
cd ~/webops
# 새 버전 받기 (코드를 GitHub에 푸시한 뒤)
git pull && sudo bash deploy/setup.sh <공인 IP>
# 서버 기록 보기
sudo docker compose -f deploy/docker-compose.yml logs -f webops
# 다시 시작 / 멈추기
sudo docker compose -f deploy/docker-compose.yml restart webops
sudo docker compose -f deploy/docker-compose.yml down
```

- 검사 기록(DB)과 결과·캡처·PDF는 Docker 볼륨(`webops-data`, `webops-output`)에 남아 다시 띄워도 유지됩니다.
- 서버를 다시 켜면 이전에 만든 PDF는 지우고 요청할 때 새로 만듭니다 (보고서 디자인을 바꾼 뒤 예전 PDF가 나오지 않게).
- 서버가 재부팅되면 Docker와 방화벽 규칙(`webops-firewall.service`)이 자동으로 다시 뜹니다.

## 주의

- 로그인이 없으므로 **주소를 아는 사람은 누구나 검사를 돌리고 결과를 볼 수 있습니다.** 고객사 실제 사이트 결과가 남지 않게 주의하세요.
- Oracle은 오래 거의 쓰지 않는 무료 서버를 회수할 수 있다고 알려져 있습니다(공식 정책 확인 필요). 회수되면 2번부터 다시 하면 됩니다.
