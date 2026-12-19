-- 덱 게시판(worker.js board). 비밀번호는 소금 + SHA-256(무료 요금제 CPU 10ms라 느린 해시를 못 쓴다)
CREATE TABLE IF NOT EXISTS posts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  author TEXT NOT NULL,
  format TEXT NOT NULL,
  body TEXT NOT NULL,
  deck TEXT NOT NULL,
  pw_salt TEXT NOT NULL,
  pw_hash TEXT NOT NULL,
  likes INTEGER NOT NULL DEFAULT 0,
  created INTEGER NOT NULL,
  updated INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS posts_created ON posts(created);
CREATE INDEX IF NOT EXISTS posts_likes ON posts(likes);
-- 추천: 글마다 기기 하나에 한 번(voter = 클라이언트가 만든 무작위 id)
CREATE TABLE IF NOT EXISTS likes (
  post_id INTEGER NOT NULL,
  voter TEXT NOT NULL,
  PRIMARY KEY (post_id, voter)
);
