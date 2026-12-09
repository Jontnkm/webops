#!/usr/bin/env bash
# Oracle Cloud (Ubuntu 24.04) 서버에서 WebOps를 처음 띄우는 스크립트.
# 사용: 저장소를 받은 폴더에서   sudo bash deploy/setup.sh <서버 공인 IP>
#   예) sudo bash deploy/setup.sh 140.238.12.34
# 다시 실행해도 됨 (코드를 받아 온 뒤 다시 실행하면 새 버전으로 다시 만들어 띄움).
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then echo "sudo로 실행해 주세요: sudo bash deploy/setup.sh <공인 IP>"; exit 1; fi
IP="${1:-}"
if ! [[ "$IP" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "서버 공인 IP를 넣어 주세요. 예) sudo bash deploy/setup.sh 140.238.12.34"; exit 1
fi
cd "$(dirname "$0")/.."
REPO_DIR="$(pwd)"

echo "== 1/5 웹 포트(80, 443) 열기 =="
# Oracle Ubuntu 이미지는 기본으로 22번 말고는 막혀 있다 (클라우드 콘솔 보안 목록에서도 따로 열어야 함)
iptables -C INPUT -p tcp -m multiport --dports 80,443 -m conntrack --ctstate NEW -j ACCEPT 2>/dev/null \
  || iptables -I INPUT 1 -p tcp -m multiport --dports 80,443 -m conntrack --ctstate NEW -j ACCEPT
if command -v netfilter-persistent >/dev/null; then netfilter-persistent save; fi

echo "== 2/5 Docker 설치 (Ubuntu 공식 저장소) =="
if ! command -v docker >/dev/null; then
  apt-get update
  apt-get install -y docker.io docker-compose-v2
  systemctl enable --now docker
fi

echo "== 3/5 컨테이너 바깥 연결 제한 (내부 주소 차단) =="
install -m 755 deploy/firewall.sh /usr/local/sbin/webops-firewall.sh
cat > /etc/systemd/system/webops-firewall.service <<UNIT
[Unit]
Description=WebOps container egress firewall
After=docker.service
Requires=docker.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/webops-firewall.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable webops-firewall.service
systemctl restart webops-firewall.service

echo "== 4/5 주소 정하기 =="
SITE_HOST="${IP//./-}.sslip.io"
echo "SITE_HOST=${SITE_HOST}" > deploy/.env
echo "주소: https://${SITE_HOST}"

echo "== 5/5 이미지 만들고 띄우기 (처음엔 10분 넘게 걸릴 수 있음) =="
docker compose -f deploy/docker-compose.yml --env-file deploy/.env up -d --build
# 네트워크(br-webops)가 새로 생겼을 수 있으니 방화벽 규칙 다시 확인
/usr/local/sbin/webops-firewall.sh

echo
echo "완료: https://${SITE_HOST}"
echo "상태 보기: docker compose -f ${REPO_DIR}/deploy/docker-compose.yml logs -f webops"
