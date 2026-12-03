# HOOKPOD · 훅팟 — 외부 웹(PWA) 배포판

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
git init -b main
git add .
git commit -m "HOOKPOD 훅팟 웹 배포판 v1"
git remote add origin https://github.com/achiever2520/hookpod.git
git push -u origin main
git subtree push --prefix=. origin gh-pages   # 또는 gh-pages 브랜치에 동일 내용 푸시
```

GitHub → Settings → Pages에서 브랜치를 `gh-pages`(root)로 지정하면 `https://achiever2520.github.io/hookpod/` 로 열린다.

## 갱신

미니앱을 고치면 이 폴더의 `index.html`에도 같은 수정을 반영하고 다시 푸시한다. `sw.js`의 `CACHE` 이름을 올리면 방문자 캐시가 확실히 갈린다.
