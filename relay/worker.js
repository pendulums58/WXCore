// 비공개 카드 DB·그림 중계(Cloudflare Worker). 초대 코드를 확인하고 서버에만 있는 GitHub 토큰으로 바꿔 전달한다.
// 클라이언트는 이 주소를 GitHub 대신 쓴다: git은 x-access-token:<초대 코드>(Basic), 그림은 Bearer <초대 코드>(frame/auth.cpp)
// 비밀값: GITHUB_TOKEN(두 저장소 Contents 읽기 전용), INVITE_CODES({"코드": "이름", ...}). 코드를 빼면 그 사람만 막힌다
const OWNER = "pendulums58";
const GIT_REPOS = new Set(["WXCore_CardDB"]);

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (!invitee(req, env))
      return new Response("invite code required\n", { status: 401, headers: { "WWW-Authenticate": 'Basic realm="WXCore"' } });

    // 그림: /pics/<cid>.jpg, 판본 n은 <cid>_<n>.jpg(frame/textures.cpp) → WXCore_Pics의 raw
    let m = url.pathname.match(/^\/pics\/(\d+(?:_\d+)?\.jpg)$/);
    if (m && req.method === "GET") {
      const up = await fetch(`https://raw.githubusercontent.com/${OWNER}/WXCore_Pics/main/pics/${m[1]}`, {
        headers: { Authorization: "token " + env.GITHUB_TOKEN, "User-Agent": "wxcore-relay" },
      });
      if (!up.ok) return new Response(null, { status: up.status === 404 ? 404 : 502 });
      return new Response(up.body, { headers: { "Content-Type": "image/jpeg" } });
    }

    // git 받기만(올리기 git-receive-pack은 막는다): /<repo>.git/info/refs?service=git-upload-pack, /<repo>.git/git-upload-pack
    m = url.pathname.match(/^\/([\w.-]+?)(?:\.git)?\/(info\/refs|git-upload-pack)$/);
    const upload = m && (m[2] === "git-upload-pack" ? req.method === "POST" : url.searchParams.get("service") === "git-upload-pack");
    if (upload && GIT_REPOS.has(m[1])) {
      const headers = new Headers({
        Authorization: "Basic " + btoa("x-access-token:" + env.GITHUB_TOKEN),
        "User-Agent": "git/2.0 (wxcore-relay)",
      });
      for (const h of ["Content-Type", "Accept", "Git-Protocol", "Content-Encoding"]) if (req.headers.has(h)) headers.set(h, req.headers.get(h));
      return fetch(`https://github.com/${OWNER}/${m[1]}.git/${m[2]}${url.search}`, {
        method: req.method,
        headers,
        body: req.method === "POST" ? req.body : undefined,
      });
    }
    return new Response("not found\n", { status: 404 });
  },
};

// 초대 코드 → 이름(없으면 null)
function invitee(req, env) {
  const a = req.headers.get("Authorization") || "";
  let code = "";
  if (a.startsWith("Bearer ")) code = a.slice(7);
  else if (a.startsWith("Basic ")) {
    try {
      code = atob(a.slice(6)).split(":").slice(1).join(":");
    } catch {}
  }
  const codes = JSON.parse(env.INVITE_CODES || "{}");
  return code && Object.hasOwn(codes, code) ? codes[code] : null;
}
