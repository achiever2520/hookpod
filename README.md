# HOOKPOD · 훅팟 — 외부 웹(PWA) 배포판

**라이브: https://achiever2520.github.io/hookpod/** (GitHub Pages, `gh-pages` 브랜치 루트, HTTPS)
저장소: https://github.com/achiever2520/hookpod (`main`·`gh-pages` 같은 내용)

피클 미니앱(`mini-apps/hookpod/index.html`)을 일반 브라우저에서 단독 실행할 수 있게 정리한 배포용 페이지. 빌드·번들러 없이 정적 파일만으로 동작한다.

## 구성

| 파일 | 역할 |
| --- | --- |
| `index.html` | 앱 전체(HTML·CSS·JS 인라인). 미니앱과 기능 동일 |
| `manifest.webmanifest` | PWA 설치 정보(이름·아이콘·테마색·standalone) |
| `sw.js` | 서비스 워커. 앱 껍데기 캐시 + 네트워크 우선 화면 로드 |
| `icon.svg`, `icon-192.png`, `icon-512.png`, `icon-maskable-512.png`, `apple-touch-icon-180.png`, `favicon-32.png` | 아이콘 |
| `make_icons.py` | 아이콘 재생성 스크립트(PIL) |
| `.nojekyll` | GitHub Pages에서 Jekyll 처리 없이 그대로 서빙 |

## 미니앱과 다른 점

- `<title>`을 `HOOKPOD · 훅팟 — 크리에이터 실행 팟`으로, `data-wide`(미니앱 전용 속성) 제거.
- `href="prompt:…"`(피클에게 피드백 요청) 링크 제거 → `📋 기획본 텍스트 복사하기` 버튼으로 대체. 외부 방문자에게는 피클이 없으므로.
- `localStorage` 직접 호출을 전부 안전 래퍼(`store`)로 교체. 시크릿 모드·저장소 차단·`file://`에서도 에러 없이 메모리 폴백으로 동작하고, 그럴 때만 안내 토스트를 띄운다.
- PWA 메타(theme-color, apple-mobile-web-app-*, manifest, og/twitter)와 서비스 워커 등록 추가(HTTPS·localhost에서만).
- 웹폰트 CDN 미사용: `Pretendard → Apple SD Gothic Neo → Malgun Gothic → Noto Sans KR` 시스템 폰트 스택. 네트워크 없이도 동일하게 보이도록.
- 한국어 시스템 폰트 스택, 탭 ARIA(`role=tab`, `aria-selected`), `<noscript>` 안내 추가.

## 배포 (GitHub Pages)

```bash
cd projects/hookpod-web
git add -A
git commit -m "..."
git push origin main
git push origin main:gh-pages
```

`gh-pages` 브랜치를 처음 푸시할 때 GitHub이 Pages를 자동으로 켰다(소스 `gh-pages` / 루트, `https_enforced: true`). 이후에는 `gh-pages` 푸시만으로 30초 안에 재배포된다.

참고: 이 작업 환경의 GitHub 연결(App)에는 Pages 설정 권한이 없어 `POST /repos/…/pages`는 403이었다. Pages 설정을 바꿔야 한다면 저장소 Settings → Pages에서 직접 해야 한다.

## 갱신

미니앱을 고치면 이 폴더의 `index.html`에도 같은 수정을 반영하고 `git push origin main:gh-pages`로 다시 올린다. 반영 여부는 `curl -s https://achiever2520.github.io/hookpod/ | md5sum`을 로컬 파일 해시와 비교해 확인한다. `sw.js`의 `CACHE` 이름을 올리면 방문자 캐시가 확실히 갈린다.
