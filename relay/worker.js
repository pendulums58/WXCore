// 비공개 카드 DB·그림 중계(Cloudflare Worker). 초대 코드를 확인하고 서버에만 있는 GitHub 토큰으로 바꿔 전달한다.
// 클라이언트는 이 주소를 GitHub 대신 쓴다: git은 x-access-token:<초대 코드>(Basic), 그림은 Bearer <초대 코드>(frame/auth.cpp)
// 비밀값: GITHUB_TOKEN(두 저장소 Contents 읽기 전용), INVITE_CODES({"코드": "이름", ...}). 코드를 빼면 그 사람만 막힌다
const OWNER = "pendulums58";
const GIT_REPOS = new Set(["WXCore_CardDB"]);

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const code = inviteCode(req, env);
    if (!code)
      return new Response("invite code required\n", { status: 401, headers: { "WWW-Authenticate": 'Basic realm="WXCore"' } });

    // 덱 보관함(frame/deck_cloud.cpp): 초대 코드마다 덱 묶음 하나, KV DECKS의 키 = 초대 코드, 값 = {"<덱 이름>": "<덱 파일 내용>"}
    // GET /decks → 묶음. PUT /decks/<이름>(본문 = 덱 파일)·DELETE /decks/<이름> → 바뀐 묶음
    let m = url.pathname.match(/^\/decks(?:\/([^/]+))?$/);
    if (m && env.DECKS) return decks(req, env, code, m[1]);

    // 그림: /pics/<cid>.jpg, 판본 n은 <cid>_<n>.jpg(frame/textures.cpp) → WXCore_Pics의 raw
    m = url.pathname.match(/^\/pics\/(\d+(?:_\d+)?\.jpg)$/);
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

// 덱 보관함. KV는 다른 지역에서 최대 1분쯤 옛 값을 볼 수 있다(두 기기에서 1분 안에 따로 올리면 하나가 빠질 수 있다)
const MAX_DECKS = 300, MAX_DECK_BYTES = 64 * 1024;
async function decks(req, env, code, rawName) {
  const all = (await env.DECKS.get(code, "json")) || {};
  const reply = (body, status = 200) => new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
  if (!rawName) return req.method === "GET" ? reply(all) : new Response(null, { status: 405 });
  let name;
  try {
    name = decodeURIComponent(rawName);
  } catch {
    return reply({ error: "bad name" }, 400);
  }
  // 이름은 클라이언트가 그대로 파일 이름(decks/<이름>.json)으로 쓴다
  if (!name || name.length > 100 || /[\\/:*?"<>|\x00-\x1f]/.test(name) || name === "." || name === "..")
    return reply({ error: "bad name" }, 400);
  if (req.method === "PUT") {
    const text = await req.text();
    if (text.length > MAX_DECK_BYTES) return reply({ error: "too large" }, 413);
    try {
      const d = JSON.parse(text);
      if (!d || typeof d !== "object" || Array.isArray(d)) throw 0;
    } catch {
      return reply({ error: "not a deck" }, 400);
    }
    if (!Object.hasOwn(all, name) && Object.keys(all).length >= MAX_DECKS) return reply({ error: "too many decks" }, 413);
    all[name] = text;
  } else if (req.method === "DELETE") {
    if (!Object.hasOwn(all, name)) return reply(all);
    delete all[name];
  } else return new Response(null, { status: 405 });
  await env.DECKS.put(code, JSON.stringify(all));
  return reply(all);
}

// 요청의 초대 코드(목록에 없으면 null)
function inviteCode(req, env) {
  const a = req.headers.get("Authorization") || "";
  let code = "";
  if (a.startsWith("Bearer ")) code = a.slice(7);
  else if (a.startsWith("Basic ")) {
    try {
      code = atob(a.slice(6)).split(":").slice(1).join(":");
    } catch {}
  }
  const codes = JSON.parse(env.INVITE_CODES || "{}");
  return code && Object.hasOwn(codes, code) ? code : null;
}
