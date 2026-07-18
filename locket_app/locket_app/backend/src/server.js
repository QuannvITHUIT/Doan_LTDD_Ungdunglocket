import cors from 'cors';
import express from 'express';
import fs from 'node:fs';
import path from 'node:path';
import sqlite3 from 'sqlite3';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const dataDir = path.join(__dirname, '..', 'data');
const dbPath = path.join(dataDir, 'locket.sqlite');
const port = Number(process.env.PORT || 3000);

fs.mkdirSync(dataDir, { recursive: true });

sqlite3.verbose();
const db = new sqlite3.Database(dbPath);

const run = (sql, params = []) =>
  new Promise((resolve, reject) => {
    db.run(sql, params, function onRun(error) {
      if (error) reject(error);
      else resolve(this);
    });
  });

const get = (sql, params = []) =>
  new Promise((resolve, reject) => {
    db.get(sql, params, (error, row) => {
      if (error) reject(error);
      else resolve(row);
    });
  });

const all = (sql, params = []) =>
  new Promise((resolve, reject) => {
    db.all(sql, params, (error, rows) => {
      if (error) reject(error);
      else resolve(rows);
    });
  });

async function migrate() {
  await run('PRAGMA foreign_keys = ON');

  await run(`
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password TEXT NOT NULL,
      avatar TEXT NOT NULL,
      locket_url TEXT NOT NULL,
      friend_limit INTEGER NOT NULL DEFAULT 20
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS friends (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      name TEXT NOT NULL,
      avatar TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS friendships (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      friend_user_id INTEGER NOT NULL,
      created_at TEXT NOT NULL,
      UNIQUE(user_id, friend_user_id),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (friend_user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS friend_requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      sender_id INTEGER NOT NULL,
      receiver_id INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending',
      created_at TEXT NOT NULL,
      UNIQUE(sender_id, receiver_id),
      FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (receiver_id) REFERENCES users(id) ON DELETE CASCADE
    )
  `);

  await run(`
    CREATE TABLE IF NOT EXISTS posts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      author_name TEXT NOT NULL,
      author_avatar TEXT NOT NULL,
      image_url TEXT NOT NULL,
      media_type TEXT NOT NULL DEFAULT 'image',
      caption TEXT NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  `);
  await ensureColumn('posts', 'media_type', "TEXT NOT NULL DEFAULT 'image'");

  await migrateMessagesTable();
}

async function migrateMessagesTable() {
  await run(`
    CREATE TABLE IF NOT EXISTS messages (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      sender_id INTEGER NOT NULL,
      receiver_id INTEGER NOT NULL,
      body TEXT NOT NULL,
      post_id INTEGER,
      sent_at TEXT NOT NULL,
      FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (receiver_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE SET NULL
    )
  `);

  const columns = await all('PRAGMA table_info(messages)');
  const hasSenderId = columns.some((column) => column.name === 'sender_id');
  const hasReceiverId = columns.some((column) => column.name === 'receiver_id');

  if (hasSenderId && hasReceiverId) return;

  await run('DROP TABLE messages');
  await run(`
    CREATE TABLE messages (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      sender_id INTEGER NOT NULL,
      receiver_id INTEGER NOT NULL,
      body TEXT NOT NULL,
      post_id INTEGER,
      sent_at TEXT NOT NULL,
      FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (receiver_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE SET NULL
    )
  `);
}

async function ensureColumn(table, column, definition) {
  const columns = await all(`PRAGMA table_info(${table})`);
  if (columns.some((item) => item.name === column)) return;
  await run(`ALTER TABLE ${table} ADD COLUMN ${column} ${definition}`);
}

async function seed() {
  const existing = await get('SELECT id FROM users WHERE email = ?', [
    'giap@example.com',
  ]);

  if (existing) return;

  const user = await run(
    `
      INSERT INTO users (name, email, password, avatar, locket_url, friend_limit)
      VALUES (?, ?, ?, ?, ?, ?)
    `,
    [
      'giap dq',
      'giap@example.com',
      '123456',
      'https://i.pravatar.cc/200?img=12',
      'locket.cam/quocgiap',
      20,
    ],
  );

  const userId = user.lastID;

  const friends = [
    ['Wxrdie 🍓', 'https://i.pravatar.cc/150?img=11'],
    ['Low G', 'https://i.pravatar.cc/150?img=12'],
    ['Minh Khang', 'https://i.pravatar.cc/150?img=21'],
    ['Thảo Vy', 'https://i.pravatar.cc/150?img=32'],
    ['Gia Hân', 'https://i.pravatar.cc/150?img=41'],
    ['Hải Đăng', 'https://i.pravatar.cc/150?img=15'],
    ['Phương Linh', 'https://i.pravatar.cc/150?img=47'],
    ['Trung Quân', 'https://i.pravatar.cc/150?img=53'],
    ['Bảo Ngọc', 'https://i.pravatar.cc/150?img=25'],
    ['An Nhiên', 'https://i.pravatar.cc/150?img=36'],
  ];

  for (const [name, avatar] of friends) {
    await run('INSERT INTO friends (user_id, name, avatar) VALUES (?, ?, ?)', [
      userId,
      name,
      avatar,
    ]);
  }

}

async function cleanupSamplePosts() {
  await run("DELETE FROM posts WHERE image_url LIKE 'https://picsum.photos/%'");
}

function serializeUser(user) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    avatar: user.avatar,
    locketUrl: user.locket_url,
    friendLimit: user.friend_limit,
  };
}

function authMiddleware(req, res, next) {
  const authorization = req.get('authorization') || '';
  const match = authorization.match(/^Bearer dev-token-(\d+)$/);

  if (!match) {
    res.status(401).json({ message: 'Missing or invalid token' });
    return;
  }

  req.userId = Number(match[1]);
  next();
}

const app = express();
app.use(cors());
app.use(express.json({ limit: '50mb' }));

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok' });
});

app.post('/api/auth/register', async (req, res, next) => {
  try {
    const name = String(req.body.name || '').trim();
    const email = String(req.body.email || '').trim().toLowerCase();
    const password = String(req.body.password || '');

    if (!name || !email || !password) {
      res.status(400).json({ message: 'Vui lòng nhập đầy đủ thông tin' });
      return;
    }

    if (password.length < 6) {
      res.status(400).json({ message: 'Mật khẩu phải có ít nhất 6 ký tự' });
      return;
    }

    const existing = await get('SELECT id FROM users WHERE email = ?', [email]);
    if (existing) {
      res.status(409).json({ message: 'Email đã được sử dụng' });
      return;
    }

    const avatarId = Math.floor(Math.random() * 60) + 1;
    const result = await run(
      `
        INSERT INTO users (name, email, password, avatar, locket_url, friend_limit)
        VALUES (?, ?, ?, ?, ?, ?)
      `,
      [
        name,
        email,
        password,
        `https://i.pravatar.cc/200?img=${avatarId}`,
        `locket.cam/${name.toLowerCase().replaceAll(' ', '')}`,
        20,
      ],
    );

    const user = await get('SELECT * FROM users WHERE id = ?', [result.lastID]);
    res.status(201).json({
      token: `dev-token-${user.id}`,
      user: serializeUser(user),
    });
  } catch (error) {
    next(error);
  }
});

app.post('/api/auth/login', async (req, res, next) => {
  try {
    const { email, password } = req.body;
    const user = await get('SELECT * FROM users WHERE email = ?', [
      String(email || '').trim().toLowerCase(),
    ]);

    if (!user || user.password !== String(password || '')) {
      res.status(401).json({ message: 'Email hoặc mật khẩu không đúng' });
      return;
    }

    res.json({
      token: `dev-token-${user.id}`,
      user: serializeUser(user),
    });
  } catch (error) {
    next(error);
  }
});

app.get('/api/me', authMiddleware, async (req, res, next) => {
  try {
    const user = await get('SELECT * FROM users WHERE id = ?', [req.userId]);
    if (!user) {
      res.status(404).json({ message: 'User not found' });
      return;
    }

    const friendCount = await get(
      'SELECT COUNT(*) AS total FROM friendships WHERE user_id = ?',
      [req.userId],
    );

    res.json({
      ...serializeUser(user),
      friendCount: friendCount.total,
    });
  } catch (error) {
    next(error);
  }
});

app.patch('/api/me/avatar', authMiddleware, async (req, res, next) => {
  try {
    const avatar = String(req.body.avatar || '').trim();
    if (!avatar) {
      res.status(400).json({ message: 'Vui lòng chọn ảnh đại diện' });
      return;
    }

    await run('UPDATE users SET avatar = ? WHERE id = ?', [avatar, req.userId]);
    await run('UPDATE posts SET author_avatar = ? WHERE user_id = ?', [
      avatar,
      req.userId,
    ]);

    const user = await get('SELECT * FROM users WHERE id = ?', [req.userId]);
    const friendCount = await get(
      'SELECT COUNT(*) AS total FROM friendships WHERE user_id = ?',
      [req.userId],
    );

    res.json({
      ...serializeUser(user),
      friendCount: friendCount.total,
    });
  } catch (error) {
    next(error);
  }
});

app.get('/api/friends', authMiddleware, async (req, res, next) => {
  try {
    const friends = await all(
      `
        SELECT
          users.id,
          users.name,
          users.email,
          users.avatar
        FROM friendships
        INNER JOIN users ON users.id = friendships.friend_user_id
        WHERE friendships.user_id = ?
        ORDER BY users.name COLLATE NOCASE
      `,
      [req.userId],
    );
    res.json(friends);
  } catch (error) {
    next(error);
  }
});

app.get('/api/users/search', authMiddleware, async (req, res, next) => {
  try {
    const email = String(req.query.email || '').trim().toLowerCase();
    if (!email) {
      res.status(400).json({ message: 'Vui lòng nhập email' });
      return;
    }

    const user = await get(
      'SELECT id, name, email, avatar FROM users WHERE email = ?',
      [email],
    );

    if (!user) {
      res.status(404).json({ message: 'Không tìm thấy tài khoản' });
      return;
    }

    if (user.id === req.userId) {
      res.status(400).json({ message: 'Bạn không thể tự kết bạn với mình' });
      return;
    }

    const friendship = await get(
      'SELECT id FROM friendships WHERE user_id = ? AND friend_user_id = ?',
      [req.userId, user.id],
    );

    res.json({
      ...user,
      isFriend: Boolean(friendship),
    });
  } catch (error) {
    next(error);
  }
});

app.post('/api/friends', authMiddleware, async (req, res, next) => {
  try {
    const email = String(req.body.email || '').trim().toLowerCase();
    if (!email) {
      res.status(400).json({ message: 'Vui lòng nhập email' });
      return;
    }

    const friend = await get(
      'SELECT id, name, email, avatar FROM users WHERE email = ?',
      [email],
    );

    if (!friend) {
      res.status(404).json({ message: 'Không tìm thấy tài khoản' });
      return;
    }

    if (friend.id === req.userId) {
      res.status(400).json({ message: 'Bạn không thể tự kết bạn với mình' });
      return;
    }

    const friendship = await get(
      'SELECT id FROM friendships WHERE user_id = ? AND friend_user_id = ?',
      [req.userId, friend.id],
    );
    if (friendship) {
      res.status(409).json({ message: 'Hai bạn đã là bạn bè' });
      return;
    }

    const reverseRequest = await get(
      `
        SELECT id FROM friend_requests
        WHERE sender_id = ? AND receiver_id = ? AND status = 'pending'
      `,
      [friend.id, req.userId],
    );
    if (reverseRequest) {
      res.status(409).json({
        message: 'Người này đã gửi lời mời cho bạn. Hãy đồng ý lời mời đó.',
      });
      return;
    }

    const result = await run(
      `
        INSERT OR IGNORE INTO friend_requests
          (sender_id, receiver_id, status, created_at)
        VALUES (?, ?, 'pending', ?)
      `,
      [req.userId, friend.id, new Date().toISOString()],
    );

    if (result.changes === 0) {
      res.status(409).json({ message: 'Bạn đã gửi lời mời trước đó' });
      return;
    }

    res.status(201).json(friend);
  } catch (error) {
    next(error);
  }
});

app.get('/api/friend-requests', authMiddleware, async (req, res, next) => {
  try {
    const incoming = await all(
      `
        SELECT
          friend_requests.id,
          users.id AS userId,
          users.name,
          users.email,
          users.avatar,
          friend_requests.created_at AS createdAt
        FROM friend_requests
        INNER JOIN users ON users.id = friend_requests.sender_id
        WHERE friend_requests.receiver_id = ?
          AND friend_requests.status = 'pending'
        ORDER BY datetime(friend_requests.created_at) DESC
      `,
      [req.userId],
    );
    const outgoing = await all(
      `
        SELECT
          friend_requests.id,
          users.id AS userId,
          users.name,
          users.email,
          users.avatar,
          friend_requests.created_at AS createdAt
        FROM friend_requests
        INNER JOIN users ON users.id = friend_requests.receiver_id
        WHERE friend_requests.sender_id = ?
          AND friend_requests.status = 'pending'
        ORDER BY datetime(friend_requests.created_at) DESC
      `,
      [req.userId],
    );

    res.json({ incoming, outgoing });
  } catch (error) {
    next(error);
  }
});

app.post('/api/friend-requests/:id/accept', authMiddleware, async (req, res, next) => {
  try {
    const request = await get(
      `
        SELECT * FROM friend_requests
        WHERE id = ? AND receiver_id = ? AND status = 'pending'
      `,
      [req.params.id, req.userId],
    );

    if (!request) {
      res.status(404).json({ message: 'Không tìm thấy lời mời' });
      return;
    }

    const now = new Date().toISOString();
    await run(
      `INSERT OR IGNORE INTO friendships (user_id, friend_user_id, created_at)
       VALUES (?, ?, ?)`,
      [request.sender_id, request.receiver_id, now],
    );
    await run(
      `INSERT OR IGNORE INTO friendships (user_id, friend_user_id, created_at)
       VALUES (?, ?, ?)`,
      [request.receiver_id, request.sender_id, now],
    );
    await run("UPDATE friend_requests SET status = 'accepted' WHERE id = ?", [
      req.params.id,
    ]);

    res.status(204).send();
  } catch (error) {
    next(error);
  }
});

app.delete('/api/friend-requests/:id', authMiddleware, async (req, res, next) => {
  try {
    await run(
      `
        DELETE FROM friend_requests
        WHERE id = ? AND (sender_id = ? OR receiver_id = ?)
      `,
      [req.params.id, req.userId, req.userId],
    );
    res.status(204).send();
  } catch (error) {
    next(error);
  }
});

app.delete('/api/friends/:friendId', authMiddleware, async (req, res, next) => {
  try {
    const friendId = Number(req.params.friendId);
    await run(
      `
        DELETE FROM friendships
        WHERE (user_id = ? AND friend_user_id = ?)
           OR (user_id = ? AND friend_user_id = ?)
      `,
      [req.userId, friendId, friendId, req.userId],
    );
    res.status(204).send();
  } catch (error) {
    next(error);
  }
});

app.get('/api/posts', authMiddleware, async (req, res, next) => {
  try {
    const posts = await all(
      `
        SELECT
          posts.id,
          posts.user_id AS userId,
          posts.author_name AS name,
          posts.author_avatar AS avatar,
          posts.image_url AS image,
          posts.media_type AS mediaType,
          posts.caption,
          posts.created_at AS createdAt,
          CASE
            WHEN posts.user_id = ?
              AND posts.author_name = (SELECT name FROM users WHERE id = ?)
            THEN 1
            ELSE 0
          END AS canDelete
        FROM posts
        WHERE posts.user_id = ?
          OR posts.user_id IN (
            SELECT friend_user_id
            FROM friendships
            WHERE user_id = ?
          )
        ORDER BY datetime(posts.created_at) DESC
      `,
      [req.userId, req.userId, req.userId, req.userId],
    );
    res.json(posts);
  } catch (error) {
    next(error);
  }
});

app.post('/api/posts', authMiddleware, async (req, res, next) => {
  try {
    const { image, caption } = req.body;
    const mediaType = req.body.mediaType === 'video' ? 'video' : 'image';
    if (!image) {
      res.status(400).json({ message: 'Image URL is required' });
      return;
    }

    const user = await get('SELECT * FROM users WHERE id = ?', [req.userId]);
    const result = await run(
      `
        INSERT INTO posts (user_id, author_name, author_avatar, image_url, media_type, caption, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?)
      `,
      [
        req.userId,
        user.name,
        user.avatar,
        String(image),
        mediaType,
        String(caption || ''),
        new Date().toISOString(),
      ],
    );

    const post = await get(
      `
        SELECT
          id,
          user_id AS userId,
          author_name AS name,
          author_avatar AS avatar,
          image_url AS image,
          media_type AS mediaType,
          caption,
          created_at AS createdAt,
          1 AS canDelete
        FROM posts
        WHERE id = ?
      `,
      [result.lastID],
    );

    res.status(201).json(post);
  } catch (error) {
    next(error);
  }
});

app.delete('/api/posts/:id', authMiddleware, async (req, res, next) => {
  try {
    const post = await get('SELECT * FROM posts WHERE id = ?', [req.params.id]);

    if (!post) {
      res.status(404).json({ message: 'Post not found' });
      return;
    }

    const user = await get('SELECT * FROM users WHERE id = ?', [req.userId]);

    if (post.user_id !== req.userId || post.author_name !== user.name) {
      res.status(403).json({ message: 'You can only delete your own posts' });
      return;
    }

    await run('DELETE FROM posts WHERE id = ?', [req.params.id]);
    res.status(204).send();
  } catch (error) {
    next(error);
  }
});

app.get('/api/messages', authMiddleware, async (req, res, next) => {
  try {
    const conversations = await all(
      `
        SELECT
          users.id,
          users.name,
          users.avatar,
          latest.body AS message,
          latest.sent_at AS time,
          CASE WHEN latest.post_id IS NULL THEN 0 ELSE 1 END AS hasStory
        FROM (
          SELECT
            CASE
              WHEN sender_id = ? THEN receiver_id
              ELSE sender_id
            END AS friend_id,
            MAX(datetime(sent_at)) AS latest_time
          FROM messages
          WHERE sender_id = ? OR receiver_id = ?
          GROUP BY friend_id
        ) conversation
        INNER JOIN messages latest
          ON (
            (latest.sender_id = ? AND latest.receiver_id = conversation.friend_id)
            OR (latest.receiver_id = ? AND latest.sender_id = conversation.friend_id)
          )
          AND datetime(latest.sent_at) = conversation.latest_time
        INNER JOIN users ON users.id = conversation.friend_id
        ORDER BY datetime(latest.sent_at) DESC
      `,
      [req.userId, req.userId, req.userId, req.userId, req.userId],
    );

    res.json(
      conversations.map((conversation) => ({
        ...conversation,
        hasStory: Boolean(conversation.hasStory),
      })),
    );
  } catch (error) {
    next(error);
  }
});

app.get('/api/messages/:friendId', authMiddleware, async (req, res, next) => {
  try {
    const friendId = Number(req.params.friendId);
    const friendship = await get(
      'SELECT id FROM friendships WHERE user_id = ? AND friend_user_id = ?',
      [req.userId, friendId],
    );

    if (!friendship) {
      res.status(403).json({ message: 'Bạn chỉ có thể nhắn tin với bạn bè' });
      return;
    }

    const messages = await all(
      `
        SELECT
          messages.id,
          messages.sender_id AS senderId,
          messages.receiver_id AS receiverId,
          messages.body,
          messages.sent_at AS sentAt,
          CASE WHEN messages.sender_id = ? THEN 1 ELSE 0 END AS isMine,
          posts.id AS postId,
          posts.image_url AS postImage,
          posts.media_type AS postMediaType,
          posts.caption AS postCaption
        FROM messages
        LEFT JOIN posts ON posts.id = messages.post_id
        WHERE
          (messages.sender_id = ? AND messages.receiver_id = ?)
          OR (messages.sender_id = ? AND messages.receiver_id = ?)
        ORDER BY datetime(messages.sent_at), messages.id
      `,
      [req.userId, req.userId, friendId, friendId, req.userId],
    );

    res.json(
      messages.map((message) => ({
        ...message,
        isMine: Boolean(message.isMine),
      })),
    );
  } catch (error) {
    next(error);
  }
});

app.post('/api/messages', authMiddleware, async (req, res, next) => {
  try {
    const receiverId = Number(req.body.receiverId);
    const body = String(req.body.body || '').trim();
    const postId = req.body.postId == null ? null : Number(req.body.postId);

    if (!receiverId || !body) {
      res.status(400).json({ message: 'Vui lòng nhập tin nhắn' });
      return;
    }

    const friendship = await get(
      'SELECT id FROM friendships WHERE user_id = ? AND friend_user_id = ?',
      [req.userId, receiverId],
    );

    if (!friendship) {
      res.status(403).json({ message: 'Bạn chỉ có thể nhắn tin với bạn bè' });
      return;
    }

    if (postId) {
      const post = await get(
        `
          SELECT id FROM posts
          WHERE id = ?
            AND (
              user_id = ?
              OR user_id IN (
                SELECT friend_user_id FROM friendships WHERE user_id = ?
              )
            )
        `,
        [postId, req.userId, req.userId],
      );

      if (!post) {
        res.status(404).json({ message: 'Không tìm thấy ảnh để reply' });
        return;
      }
    }

    const result = await run(
      `
        INSERT INTO messages (sender_id, receiver_id, body, post_id, sent_at)
        VALUES (?, ?, ?, ?, ?)
      `,
      [req.userId, receiverId, body, postId, new Date().toISOString()],
    );

    const message = await get(
      `
        SELECT
          messages.id,
          messages.sender_id AS senderId,
          messages.receiver_id AS receiverId,
          messages.body,
          messages.sent_at AS sentAt,
          1 AS isMine,
          posts.id AS postId,
          posts.image_url AS postImage,
          posts.media_type AS postMediaType,
          posts.caption AS postCaption
        FROM messages
        LEFT JOIN posts ON posts.id = messages.post_id
        WHERE messages.id = ?
      `,
      [result.lastID],
    );

    res.status(201).json({
      ...message,
      isMine: true,
    });
  } catch (error) {
    next(error);
  }
});

app.delete('/api/messages/:id', authMiddleware, async (req, res, next) => {
  try {
    const message = await get('SELECT * FROM messages WHERE id = ?', [
      req.params.id,
    ]);

    if (!message) {
      res.status(404).json({ message: 'Không tìm thấy tin nhắn' });
      return;
    }

    if (message.sender_id !== req.userId) {
      res.status(403).json({ message: 'Bạn chỉ có thể xóa tin nhắn của mình' });
      return;
    }

    await run('DELETE FROM messages WHERE id = ?', [req.params.id]);
    res.status(204).send();
  } catch (error) {
    next(error);
  }
});

app.use((error, req, res, next) => {
  console.error(error);
  res.status(500).json({ message: 'Internal server error' });
});

await migrate();
await seed();
await cleanupSamplePosts();

app.listen(port, () => {
  console.log(`Locket backend running at http://localhost:${port}`);
});
