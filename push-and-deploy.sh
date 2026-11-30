#!/bin/sh
# 빤푸투 비서실 — GitHub Pages 배포 마무리 스크립트
#
# 전제: 애린님이 GitHub에 빈 공개 저장소 `pickle-office`를 만들어 두었을 것.
#   https://github.com/new?name=pickle-office&visibility=public
#   (Pickle GitHub 앱이 "선택한 저장소만" 접근이면 그 저장소도 체크되어 있어야 함)
#
# 하는 일: 원격 연결 → push(main) → Pages 활성화 → HTTP 200 될 때까지 확인.
set -e
OWNER=moondelight24-afk
REPO=pickle-office
URL="https://$OWNER.github.io/$REPO/"

cd "$(dirname "$0")"

echo "== 저장소 확인: $OWNER/$REPO"
gh api "repos/$OWNER/$REPO" --jq '.full_name + " (private=" + (.private|tostring) + ", default=" + .default_branch)'

git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/$OWNER/$REPO.git"

echo "== push (main)"
git push -u origin main --force

echo "== Pages 활성화"
if gh api "repos/$OWNER/$REPO/pages" >/dev/null 2>&1; then
  echo "Pages 이미 활성화됨"
else
  gh api -X POST "repos/$OWNER/$REPO/pages" \
    -f "source[branch]=main" -f "source[path]=/" --jq '.html_url' \
    || gh api -X POST "repos/$OWNER/$REPO/pages" \
         -f "build_type=legacy" -f "source[branch]=main" -f "source[path]=/" --jq '.html_url'
fi

echo "== 상태가 built 가 될 때까지 대기 (최대 3분)"
i=0
while [ $i -lt 36 ]; do
  st=$(gh api "repos/$OWNER/$REPO/pages" --jq '.status' 2>/dev/null || echo pending)
  echo "  pages status: $st"
  [ "$st" = "built" ] && break
  i=$((i+1)); sleep 5
done

echo "== HTTP 확인: $URL"
i=0
while [ $i -lt 24 ]; do
  code=$(curl -s -o /dev/null -w '%{http_code}' -L "$URL" || echo 000)
  echo "  $code"
  [ "$code" = "200" ] && { echo "LIVE: $URL"; exit 0; }
  i=$((i+1)); sleep 5
done

echo "아직 200이 아닙니다. 저장소 Settings → Pages 에서 Source가 'Deploy from a branch: main / (root)'인지 확인하세요."
exit 1
