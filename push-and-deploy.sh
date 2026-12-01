#!/bin/sh
# 빤푸투 비서실 — GitHub Pages 배포 스크립트 (2026-12-01 실제 동작 기준으로 수정)
#
# 저장소: https://github.com/moondelight24-afk/pickle-office (공개)
# 사이트: https://moondelight24-afk.github.io/pickle-office/
#
# 중요한 점: Pickle의 GitHub 앱 권한으로는 Pages API(POST/PUT /pages)가
# 403 "Resource not accessible by integration" 으로 막혀 있다.
# 그래서 이 저장소의 Pages는 `gh-pages` 브랜치를 소스로 쓰고 있고
# (gh-pages 브랜치를 처음 push 했을 때 GitHub이 자동으로 활성화했다),
# 업데이트는 main 과 gh-pages 양쪽에 push 해야 사이트에 반영된다.
#
# 하는 일: 원격 연결 → main push → gh-pages push(사이트 반영) → HTTP 200 확인.
set -e
OWNER=moondelight24-afk
REPO=pickle-office
URL="https://$OWNER.github.io/$REPO/"

cd "$(dirname "$0")"

echo "== 저장소 확인: $OWNER/$REPO"
gh api "repos/$OWNER/$REPO" --jq '{full_name, private, default_branch, has_pages}'

git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/$OWNER/$REPO.git"

echo "== push (main)"
git push -u origin main

echo "== push (gh-pages: 실제 사이트가 서비스되는 브랜치)"
git push origin main:gh-pages

echo "== Pages 설정 (읽기 전용 확인)"
gh api "repos/$OWNER/$REPO/pages" \
  --jq '{status, html_url, branch: .source.branch, path: .source.path}' || true

echo "== HTTP 확인: $URL"
i=0
while [ $i -lt 24 ]; do
  code=$(curl -s -o /dev/null -w '%{http_code}' -L "$URL" || echo 000)
  echo "  $code"
  [ "$code" = "200" ] && { echo "LIVE: $URL"; exit 0; }
  i=$((i+1)); sleep 5
done

echo "아직 200이 아닙니다. 저장소 Settings → Pages 에서 Source가 'Deploy from a branch: gh-pages / (root)'인지 확인하세요."
exit 1
