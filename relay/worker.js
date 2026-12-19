// 비공개 카드 DB·그림 중계(Cloudflare Worker). 초대 코드를 확인하고 서버에만 있는 GitHub 토큰으로 바꿔 전달한다.
// 클라이언트는 이 주소를 GitHub 대신 쓴다: git은 x-access-token:<초대 코드>(Basic), 그림은 Bearer <초대 코드>(frame/auth.cpp)
// 비밀값: GITHUB_TOKEN(두 저장소 Contents 읽기 전용), INVITE_CODES({"코드": "이름", ...}). 코드를 빼면 그 사람만 막힌다
// ADMIN_CODE: 덱 게시판 관리자 비밀번호(아무 글이나 고치고 지운다)
const OWNER = "pendulums58";
const GIT_REPOS = new Set(["WXCore_CardDB"]);

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const code = inviteCode(req, env);
    if (!code)
      return new Response("invite code required\n", { status: 401, headers: { "WWW-Authenticate": 'Basic realm="WXCore"' } });

    // 덱 게시판(frame/deck_board.cpp, 표는 schema.sql). 초대 코드를 가진 사람은 모두 같은 게시판을 본다
    let m = url.pathname.match(/^\/board(?:\/(\d+)(\/like)?)?$/);
    if (m && env.BOARD) {
      try {
        return await board(req, env, url, m[1] ? Number(m[1]) : 0, !!m[2]);
      } catch (e) {
        return reply({ error: "server: " + e.message }, 500);
      }
    }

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

// 덱 게시판
//   GET /board?format=&q=&sort=new|likes&page=N → {"posts": [{id, title, author, format, likes, created}], "more": bool}
//   GET /board/<id> → 글 전체(body·deck 포함)
//   POST /board {title, author, format, body, deck, password} → {id}
//   PUT /board/<id> {password, title, author, format, body, deck} → {id}   DELETE /board/<id> {password} → {ok}
//   POST /board/<id>/like {voter} → {likes}  (voter: 기기마다 무작위 id, 글마다 한 번)
// 비밀번호가 비밀값 ADMIN_CODE와 같으면 어느 글이든 고치고 지울 수 있다(관리자)
const PAGE = 20;
const FORMATS = new Set(["diva", "key", "allstar"]);
const reply = (body, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json; charset=utf-8" } });

async function board(req, env, url, id, like) {
  const db = env.BOARD;
  if (req.method === "GET" && !id) {
    const q = (url.searchParams.get("q") || "").slice(0, 50);
    const format = url.searchParams.get("format") || "";
    const page = Math.max(0, Math.min(1000, Number(url.searchParams.get("page")) || 0));
    const order = url.searchParams.get("sort") === "likes" ? "likes DESC, id DESC" : "id DESC";
    const where = [], args = [];
    if (FORMATS.has(format)) where.push("format = ?"), args.push(format);
    if (q) where.push("instr(title || ' ' || author || ' ' || body, ?) > 0"), args.push(q);
    const sql = `SELECT id, title, author, format, likes, created FROM posts ${where.length ? "WHERE " + where.join(" AND ") : ""}
                 ORDER BY ${order} LIMIT ? OFFSET ?`;
    const { results } = await db.prepare(sql).bind(...args, PAGE + 1, page * PAGE).all();
    return reply({ posts: results.slice(0, PAGE), more: results.length > PAGE });
  }
  if (req.method === "GET") {
    const row = await db.prepare("SELECT id, title, author, format, body, deck, likes, created, updated FROM posts WHERE id = ?").bind(id).first();
    return row ? reply(row) : reply({ error: "없는 글" }, 404);
  }
  let input;
  try {
    input = await req.json();
  } catch {
    return reply({ error: "요청을 읽지 못함" }, 400);
  }
  const str = (k) => (typeof input[k] === "string" ? input[k].trim() : "");
  if (like) {
    const voter = str("voter");
    if (!id || voter.length < 8 || voter.length > 64) return reply({ error: "잘못된 추천" }, 400);
    const post = await db.prepare("SELECT likes FROM posts WHERE id = ?").bind(id).first();
    if (!post) return reply({ error: "없는 글" }, 404);
    const r = await db.prepare("INSERT OR IGNORE INTO likes (post_id, voter) VALUES (?, ?)").bind(id, voter).run();
    if (r.meta.changes) await db.prepare("UPDATE posts SET likes = likes + 1 WHERE id = ?").bind(id).run();
    return reply({ likes: post.likes + (r.meta.changes ? 1 : 0) });
  }
  const password = typeof input.password === "string" ? input.password : "";
  if (id) {
    const post = await db.prepare("SELECT pw_salt, pw_hash FROM posts WHERE id = ?").bind(id).first();
    if (!post) return reply({ error: "없는 글" }, 404);
    const admin = env.ADMIN_CODE && password === env.ADMIN_CODE;
    if (!admin && (await hash(post.pw_salt, password)) !== post.pw_hash) return reply({ error: "비밀번호가 틀림" }, 403);
    if (req.method === "DELETE") {
      await db.batch([db.prepare("DELETE FROM posts WHERE id = ?").bind(id), db.prepare("DELETE FROM likes WHERE post_id = ?").bind(id)]);
      return reply({ ok: true });
    }
    if (req.method !== "PUT") return reply({ error: "method" }, 405);
  } else if (req.method !== "POST") return reply({ error: "method" }, 405);

  const post = { title: str("title"), author: str("author"), format: str("format"), body: typeof input.body === "string" ? input.body : "", deck: str("deck") };
  if (!post.title || post.title.length > 60) return reply({ error: "제목은 1~60자" }, 400);
  if (!post.author || post.author.length > 20) return reply({ error: "닉네임은 1~20자" }, 400);
  if (!FORMATS.has(post.format)) return reply({ error: "포맷이 잘못됨" }, 400);
  if (post.body.length > 8000) return reply({ error: "설명은 8000자까지" }, 413);
  if (post.deck.length > 64 * 1024) return reply({ error: "덱이 너무 큼" }, 413);
  try {
    const d = JSON.parse(post.deck);
    if (!d || typeof d !== "object" || Array.isArray(d)) throw 0;
  } catch {
    return reply({ error: "덱 파일이 아님" }, 400);
  }
  const now = Math.floor(Date.now() / 1000);
  if (id) {
    await db.prepare("UPDATE posts SET title = ?, author = ?, format = ?, body = ?, deck = ?, updated = ? WHERE id = ?")
      .bind(post.title, post.author, post.format, post.body, post.deck, now, id).run();
    return reply({ id });
  }
  if (password.length < 4 || password.length > 64) return reply({ error: "비밀번호는 4~64자" }, 400);
  const salt = [...crypto.getRandomValues(new Uint8Array(16))].map((b) => b.toString(16).padStart(2, "0")).join("");
  const r = await db.prepare("INSERT INTO posts (title, author, format, body, deck, pw_salt, pw_hash, created, updated) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)")
    .bind(post.title, post.author, post.format, post.body, post.deck, salt, await hash(salt, password), now, now).run();
  return reply({ id: r.meta.last_row_id });
}

async function hash(salt, password) {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(salt + ":" + password));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, "0")).join("");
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
