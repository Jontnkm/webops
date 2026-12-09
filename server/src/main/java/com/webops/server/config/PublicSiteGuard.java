package com.webops.server.config;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.HandlerInterceptor;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 외부 공개 모드 (webops.public-site.enabled=true).
 * 로그인 없이 인터넷에 열 때 다른 사람이 기록을 지우거나 정기 검사를 걸지 못하게 막고,
 * 한 사람(IP)이 1시간에 시작할 수 있는 검사 수를 제한한다.
 * 화면에는 모델 값 publicSite(true/false)로 삭제 버튼·정기 검사 메뉴를 숨긴다.
 */
@ControllerAdvice
public class PublicSiteGuard implements HandlerInterceptor, WebMvcConfigurer {

    private static final long HOUR_MS = 60L * 60 * 1000;

    private final WebOpsProperties.PublicSite settings;
    /** IP별 최근 1시간 안에 검사를 시작한 시각들 */
    private final Map<String, Deque<Long>> starts = new ConcurrentHashMap<>();

    public PublicSiteGuard(WebOpsProperties properties) {
        this.settings = properties.publicSite();
    }

    @ModelAttribute("publicSite")
    public boolean publicSite() {
        return settings.enabled();
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        if (settings.enabled()) registry.addInterceptor(this);
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        String method = request.getMethod();

        // 정기 검사(사이트 등록·수정·지금 검사·삭제)는 화면째 막는다
        if (path.equals("/sites") || path.startsWith("/sites/")) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "공개 데모에서는 정기 검사를 쓸 수 없습니다.");
        }
        // 검사 기록 삭제
        if ("POST".equals(method) && path.matches("/scans/[^/]+/delete")) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "공개 데모에서는 검사 기록을 지울 수 없습니다.");
        }
        // 검사 시작: IP별 1시간 제한 (실제로 시작된 검사만 셈 → afterCompletion)
        if ("POST".equals(method) && path.equals("/scans") && !canStart(request.getRemoteAddr())) {
            throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,
                    "검사는 1시간에 " + settings.scansPerHour() + "번까지 시작할 수 있습니다. 잠시 뒤에 다시 시도해 주세요.");
        }
        return true;
    }

    /** 검사가 실제로 시작되면(결과·진행 화면으로 넘어가는 302) 그때 한 번으로 센다. 주소가 잘못돼 거절된 요청은 세지 않음 */
    @Override
    public void afterCompletion(HttpServletRequest request, HttpServletResponse response, Object handler, Exception ex) {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        if ("POST".equals(request.getMethod()) && path.equals("/scans") && ex == null && response.getStatus() == 302) {
            recordStart(request.getRemoteAddr());
        }
    }

    private boolean canStart(String ip) {
        Deque<Long> times = starts.get(ip);
        if (times == null) return true;
        long now = System.currentTimeMillis();
        synchronized (times) {
            while (!times.isEmpty() && now - times.peekFirst() > HOUR_MS) times.pollFirst();
            return times.size() < settings.scansPerHour();
        }
    }

    private void recordStart(String ip) {
        long now = System.currentTimeMillis();
        Deque<Long> times = starts.computeIfAbsent(ip, k -> new ArrayDeque<>());
        synchronized (times) {
            times.addLast(now);
        }
        // 오래된 IP 기록 정리 (메모리가 계속 늘지 않게)
        if (starts.size() > 10_000) {
            starts.entrySet().removeIf(e -> {
                synchronized (e.getValue()) {
                    return e.getValue().isEmpty() || now - e.getValue().peekLast() > HOUR_MS;
                }
            });
        }
    }
}
