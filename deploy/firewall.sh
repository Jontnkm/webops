#!/bin/sh
# WebOps 컨테이너가 내부 주소로 나가지 못하게 막는다 (서버 자신·클라우드 메타데이터·같은 망의 다른 서버).
# 검사할 사이트가 내부 주소로 넘겨 보내는(리다이렉트) 경우까지 네트워크 단에서 막힌다.
# webops-firewall.service가 Docker가 뜬 뒤 실행한다. 여러 번 실행해도 규칙이 중복되지 않는다.
set -e
BR=br-webops

iptables -N DOCKER-USER 2>/dev/null || true
for net in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 169.254.0.0/16 100.64.0.0/10 127.0.0.0/8 0.0.0.0/8; do
  iptables -C DOCKER-USER -i "$BR" ! -o "$BR" -d "$net" -j DROP 2>/dev/null \
    || iptables -I DOCKER-USER -i "$BR" ! -o "$BR" -d "$net" -j DROP
done

# 컨테이너에서 이 서버(호스트) 자체로 새로 연결하는 것도 막음 (ssh 등)
iptables -C INPUT -i "$BR" -m conntrack --ctstate NEW -j DROP 2>/dev/null \
  || iptables -I INPUT -i "$BR" -m conntrack --ctstate NEW -j DROP

echo "webops firewall rules applied"
