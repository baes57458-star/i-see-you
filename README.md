# I See You — Gomoku

15×15 오목 게임. 단일 HTML 파일 + Google Sign-In + 로컬 통계.

## 로컬 실행

```powershell
# 옵션 A: PowerShell 내장 서버
powershell -ExecutionPolicy Bypass -File serve.ps1
# → http://localhost:8000/gomoku.html
```

또는 `gomoku.html` 을 그대로 더블클릭. (단 Google 로그인은 `file://` 에서 차단됨.)

## 배포 (Cloud Run)

```bash
gcloud run deploy i-see-you \
  --source . \
  --region asia-northeast3 \
  --allow-unauthenticated
```

배포 후 받은 URL 을 Google OAuth 클라이언트의 **승인된 JavaScript 원본**에 추가하세요.

## 기능

- 2인 플레이 / AI 와 대결
- Google 계정 로그인 (클라이언트 측 JWT)
- localStorage 기반 승패 통계
- 한 수 무르기, 새 판
- 한국어 UI

## 구성

- `gomoku.html` — 게임 본체 (single-file)
- `Dockerfile` + `nginx.conf` — Cloud Run 배포용
- `serve.ps1` — 로컬 PowerShell HTTP 서버
- `PRD.md` — 제품 요구사항 문서
