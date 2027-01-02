const http = require("node:http");
const fs = require("node:fs");
const crypto = require("node:crypto");
const { OAuth2Client } = require("google-auth-library");
const { db, isPostgres } = require("./db");
const { askBrewAI } = require("./bedrock");

const menu = require("./menu.json");
// Public OAuth web ID for this local storefront. Deployed hosts use their configured ID.
const client =
  (process.env.GOOGLE_CLIENT_ID || "").trim() ||
  (process.env.PUBLIC_HOST
    ? ""
    : "806960150976-vdfjtqnrp8n9uvkgudsb5eha4cogs3f7.apps.googleusercontent.com");
const google = new OAuth2Client(client);
const owner = (process.env.SHOP_EMAIL || "").trim().toLowerCase();
const digest = (value) =>
  crypto.createHash("sha256").update(value).digest("hex");
const life = 7 * 86400;
const categories = ["Hot", "Iced", "Bakery", "Food"];
const assetNames = new Set([
  "art.webp",
  "latte8.webp",
  "heart8.webp",
  "mist8.webp",
  "latte9.webp",
  "heart9.webp",
  "pour.webp",
  "heart.webp",
  "bean.png",
  "bg.webp",
  "coffee.webp",
  "snack.webp",
  "ai.png",
  "Boogaloo.ttf",
  "Nunito_400Regular.ttf",
  "Nunito_700Bold.ttf",
]);
function clean(x, n) {
  if (typeof x !== "string" || !x.trim() || x.length > n) throw Error();
  return x.trim();
}
async function setupShop() {
  await run(
    "CREATE TABLE IF NOT EXISTS cafe_sessions (id TEXT PRIMARY KEY, identity_json TEXT, expiry BIGINT NOT NULL)",
  );
  await run(
    "CREATE TABLE IF NOT EXISTS cafe_profiles (id TEXT PRIMARY KEY, display_name TEXT, photo TEXT)",
  );
  await run(
    "CREATE TABLE IF NOT EXISTS cafe_catalog (id INTEGER PRIMARY KEY, revision INTEGER NOT NULL, products TEXT NOT NULL)",
  );
  await run(
    "CREATE TABLE IF NOT EXISTS cafe_images (id TEXT PRIMARY KEY, data TEXT NOT NULL)",
  );
  const seed = menu.map(([name, price, note, category], id) => ({
    id,
    name,
    price,
    note,
    category,
    available: true,
    image: "",
  }));
  await run(
    "INSERT INTO cafe_catalog VALUES(1,1,?) ON CONFLICT(id) DO NOTHING",
    [JSON.stringify(seed)],
  );
  const sweep = () =>
    run("DELETE FROM cafe_sessions WHERE expiry < ?", [Date.now()]).catch(() =>
      console.error("Session cleanup failed"),
    );
  await sweep();
  setInterval(sweep, 3600000).unref();
}
async function catalog() {
  const row = await get("SELECT * FROM cafe_catalog WHERE id=1");
  return { revision: row.revision, items: JSON.parse(row.products) };
}
async function picture(data) {
  if (!data) return "";
  if (
    typeof data !== "string" ||
    data.length > 420000 ||
    !/^data:image\/jpeg;base64,\/9j\/[a-zA-Z0-9+/]+=*$/.test(data)
  )
    throw Error();
  return data;
}
async function profile(identity) {
  if (!identity) return null;
  const r = await get("SELECT * FROM cafe_profiles WHERE id=?", [identity.sub]);
  return {
    ...identity,
    staff:
      !!owner && identity.eligible && identity.email.toLowerCase() === owner,
    name: r?.display_name || identity.name,
    photo: r?.photo || identity.picture || "",
  };
}

const stages = ["Received", "Brewing", "Ready", "Collected"];

// AI usage limits
const aiEnabled = process.env.AI_ENABLED === "true";
const aiUsage = new Map();
const AI_USER_DAILY_LIMIT = 10;
const AI_GLOBAL_DAILY_LIMIT = 100;

let aiDay = "";
let aiTotal = 0;

function reserveAIRequest(userId) {
  const today = new Date().toISOString().slice(0, 10);

  if (aiDay !== today) {
    aiDay = today;
    aiTotal = 0;
    aiUsage.clear();
  }

  const used = aiUsage.get(userId) || 0;

  if (used >= AI_USER_DAILY_LIMIT || aiTotal >= AI_GLOBAL_DAILY_LIMIT) {
    return false;
  }

  aiUsage.set(userId, used + 1);
  aiTotal++;

  return true;
}

// Environment and security configuration
const publicHost = process.env.PUBLIC_HOST;
const isProduction = Boolean(publicHost);

const allowedHosts = isProduction
  ? [publicHost]
  : ["localhost:8080", "127.0.0.1:8080"];

// Database initialization
async function initDB() {
  if (isPostgres) {
    await db.query(`
            CREATE TABLE IF NOT EXISTS orders (
                id TEXT PRIMARY KEY,
                customer TEXT,
                value TEXT,
                seq BIGSERIAL UNIQUE
            )
        `);
  } else {
    db.exec(`
            CREATE TABLE IF NOT EXISTS orders (
                id TEXT PRIMARY KEY,
                customer TEXT,
                value TEXT
            )
        `);
  }
}

// Database query helpers
async function all(sql, params = []) {
  if (isPostgres) {
    let i = 0;
    sql = sql.replace(/\?/g, () => "$" + ++i);
    sql = sql.replace(/\browid\b/g, "seq");
    return (await db.query(sql, params)).rows;
  }

  return db.prepare(sql).all(...params);
}

async function get(sql, params = []) {
  return (await all(sql, params))[0];
}

async function run(sql, params = []) {
  if (isPostgres) {
    let i = 0;
    sql = sql.replace(/\?/g, () => "$" + ++i);
    return db.query(sql, params);
  }

  return db.prepare(sql).run(...params);
}

// Order validation
function validate(v, items) {
  if (
    !Number.isInteger(v.i) ||
    !items[v.i]?.available ||
    !Array.isArray(v.s) ||
    v.s.length !== 4 ||
    !v.s.every((a, k) => Number.isInteger(a) && a >= 0 && a <= [2, 2, 2, 3][k])
  )
    throw Error();

  const { i, s } = v;

  if (i === 6 && (s[1] === 2 || s[2] !== 0)) throw Error();

  return (
    items[i].price +
    (["Hot", "Iced"].includes(items[i].category)
      ? 100 * (s[0] + s[2]) + (s[1] === 1 ? 120 : 0)
      : 0)
  );
}

// HTTP server
const server = http.createServer(async (req, res) => {
  res.setHeader("Cache-Control", "no-store");
  res.setHeader("X-Frame-Options", "DENY");

  const send = (data, code = 200) => {
    res.writeHead(code, {
      "Content-Type": "application/json",
    });
    res.end(JSON.stringify(data));
  };

  try {
    // Host validation
    if (!allowedHosts.includes(req.headers.host)) return send({}, 403);

    // Expected origin based on environment
    const expectedOrigin =
      (isProduction ? "https://" : "http://") + req.headers.host;

    const path = req.url.split("?")[0];
    if (["GET", "HEAD"].includes(req.method)) {
      const name = path.slice(1);
      if (
        path === "/" ||
        path === "/admin" ||
        ["shop.js", "shop.css"].includes(name) ||
        assetNames.has(name)
      ) {
        const file = assetNames.has(name)
          ? "../mobile/assets/" + name
          : path === "/" || path === "/admin"
            ? "index.html"
            : name;
        const type = {
          html: "text/html; charset=utf-8",
          css: "text/css",
          js: "text/javascript",
          webp: "image/webp",
          png: "image/png",
          ttf: "font/ttf",
        };
        res.setHeader("Content-Type", type[file.split(".").pop()]);
        return res.end(fs.readFileSync(__dirname + "/" + file));
      }
      if (/^\/photos\/[0-9a-f]{64}$/.test(path)) {
        const row = await get("SELECT data FROM cafe_images WHERE id=?", [
          path.slice(8),
        ]);
        if (!row) return send({}, 404);
        res.setHeader("Content-Type", "image/jpeg");
        res.setHeader("X-Content-Type-Options", "nosniff");
        res.setHeader("Cache-Control", "public,max-age=604800,immutable");
        return res.end(Buffer.from(row.data.split(",")[1], "base64"));
      }
      if (path === "/api/menu") {
        const data = await catalog();
        data.aiEnabled = aiEnabled;
        const tag = '"menu-' + data.revision + (aiEnabled ? "-ai" : "") + '"';
        res.setHeader("ETag", tag);
        if (req.headers["if-none-match"] === tag) {
          res.writeHead(304);
          return res.end();
        }
        return send(data);
      }
    }
    let sid = (req.headers.cookie || "").match(
      /(?:^|; *)brew=([a-f0-9]{64})(?:;|$)/,
    )?.[1];
    const record =
      sid &&
      (await get(
        "SELECT identity_json FROM cafe_sessions WHERE id=? AND expiry>?",
        [digest(sid), Date.now()],
      ));
    let identity = record && JSON.parse(record.identity_json);
    const sess = { user: identity || null };
    async function start(user) {
      if (sid) await run("DELETE FROM cafe_sessions WHERE id=?", [digest(sid)]);
      sid = crypto.randomBytes(32).toString("hex");
      await run("INSERT INTO cafe_sessions VALUES(?,?,?)", [
        digest(sid),
        JSON.stringify(user),
        Date.now() + life * 1000,
      ]);
      res.setHeader(
        "Set-Cookie",
        "brew=" +
          sid +
          "; HttpOnly; SameSite=Lax; Path=/; Max-Age=" +
          life +
          (isProduction ? "; Secure" : ""),
      );
    }
    if (!record && ["/api/me", "/api/orders"].includes(req.url))
      await start(null);
    const customer = identity?.sub || digest(sid || crypto.randomUUID());
    const role =
      !!owner && identity?.eligible && identity.email.toLowerCase() === owner;
    const post = req.method === "POST";

    if (req.method === "GET") {
      if (req.url === "/api/me")
        return send({ client, user: await profile(identity), aiEnabled });

      if (req.url === "/api/orders") {
        const rows = await all(
          "SELECT value FROM orders WHERE customer=? ORDER BY rowid DESC",
          [customer],
        );

        return send(rows.map((o) => JSON.parse(o.value)));
      }

      if (req.url === "/api/staff" && role) {
        const rows = await all("SELECT value FROM orders ORDER BY rowid DESC");

        return send(rows.map((o) => JSON.parse(o.value)));
      }

      return send({}, 403);
    }

    // HTTP and HTTPS origin validation
    if (
      !post ||
      req.headers.origin !== expectedOrigin ||
      req.headers["content-type"] !== "application/json"
    )
      return send({}, 403);

    let raw = "";
    req.setEncoding("utf8");

    for await (const chunk of req) {
      raw += chunk;
      if (
        raw.length >
        ((role && req.url === "/api/menu") ||
        (identity && req.url === "/api/profile")
          ? 425000
          : 16384)
      )
        return send({}, 413);
    }

    const b = JSON.parse(raw);

    if (req.url === "/api/profile") {
      if (!identity) return send({}, 401);
      if ("name" in b)
        await run(
          "INSERT INTO cafe_profiles(id,display_name) VALUES(?,?) ON CONFLICT(id) DO UPDATE SET display_name=excluded.display_name",
          [identity.sub, clean(b.name, 40)],
        );
      if ("photo" in b)
        await run(
          "INSERT INTO cafe_profiles(id,photo) VALUES(?,?) ON CONFLICT(id) DO UPDATE SET photo=excluded.photo",
          [identity.sub, await picture(b.photo)],
        );
      return send(await profile(identity));
    }
    if (req.url === "/api/menu") {
      if (!role) return send({}, 403);
      const { items, revision } = await catalog();
      if (b.revision !== revision)
        return send({ error: "Menu changed. Reload and try again." }, 409);
      const id = b.id ?? items.length;
      const old = items[id];
      if (
        !Number.isInteger(id) ||
        id < 0 ||
        id > items.length ||
        id >= 250 ||
        !Number.isInteger(b.price) ||
        b.price < 1 ||
        b.price > 1000000 ||
        !categories.includes(b.category) ||
        typeof b.available !== "boolean" ||
        (id === 6 && !["Hot", "Iced"].includes(b.category))
      )
        return send({}, 400);
      let image = old?.image || "";
      if (b.photo) {
        const data = await picture(b.photo);
        const key = digest(data);
        await run(
          "INSERT INTO cafe_images VALUES(?,?) ON CONFLICT(id) DO NOTHING",
          [key, data],
        );
        image = "/photos/" + key;
      }
      items[id] = {
        id,
        name: clean(b.name, 40),
        note: clean(b.note, 120),
        category: b.category,
        price: b.price,
        available: b.available,
        image,
      };
      const result = await run(
        "UPDATE cafe_catalog SET products=?,revision=revision+1 WHERE id=1 AND revision=?",
        [JSON.stringify(items), revision],
      );
      if (!(result.changes || result.rowCount))
        return send({ error: "Refresh menu first" }, 409);
      return send({ items, revision: revision + 1 });
    }

    // Amazon Bedrock AI endpoint
    if (req.url === "/api/ai") {
      if (!aiEnabled) {
        return send(
          {
            error: "BrewAI is currently unavailable.",
          },
          503,
        );
      }

      // Require Google authentication
      if (!sess.user?.sub) {
        return send(
          {
            error: "Please sign in to use BrewAI.",
          },
          401,
        );
      }

      // Validate AI question
      if (
        typeof b?.question !== "string" ||
        !b.question.trim() ||
        b.question.length > 500
      ) {
        return send(
          {
            error: "Enter a question of up to 500 characters.",
          },
          400,
        );
      }

      // Protect AWS credits
      if (!reserveAIRequest(sess.user.sub)) {
        return send(
          {
            error: "Daily AI usage limit reached.",
          },
          429,
        );
      }

      try {
        const answer = await askBrewAI(
          b.question.trim(),
          (await catalog()).items
            .filter((x) => x.available)
            .map((x) => [x.name, x.price, x.note, x.category]),
        );

        return send({ answer });
      } catch (error) {
        console.error("Bedrock request failed:", error.name);

        return send(
          {
            error: "BrewAI is temporarily unavailable.",
          },
          503,
        );
      }
    }

    if (req.url === "/api/logout") {
      await start(null);
      return send({});
    }

    if (req.url === "/api/login" && client) {
      const p = (
        await google.verifyIdToken({
          idToken: b.token,
          audience: client,
        })
      ).getPayload();

      if (!p.email_verified || !p.email || !p.sub) return send({}, 403);

      const u = {
        name: p.given_name || p.name || "Member",
        sub: p.sub,
        email: p.email,
        picture: p.picture || "",
        eligible: /@gmail\.com$/i.test(p.email) || !!p.hd,
      };

      if (record && !sess.user) {
        await run("UPDATE orders SET customer=? WHERE customer=?", [
          u.sub,
          customer,
        ]);
      }

      await start(u);
      return send(await profile(u));
    }

    if (req.url === "/api/orders") {
      if (
        typeof b.name !== "string" ||
        !b.name.trim() ||
        b.name.length > 40 ||
        !["ASAP", "In 20 minutes", "In 40 minutes"].includes(b.pickup) ||
        !Array.isArray(b.items) ||
        !b.items.length ||
        b.items.length > 25
      )
        return send({}, 400);

      if (b.account && b.account !== identity?.sub)
        return send({ error: "Sign in again." }, 401);
      const { items, revision } = await catalog();
      if (
        (b.revision != null && b.revision !== revision) ||
        (b.revision == null && revision > 1) ||
        b.items.some((v) => !items[v.i]?.available)
      )
        return send(
          { error: "Menu changed. Review the bag before ordering." },
          409,
        );
      const o = {
        id: crypto.randomBytes(5).toString("hex"),
        status: "Received",
        at: Date.now(),
        name: b.name.trim(),
        pickup: b.pickup,
        total: b.items.reduce((a, v) => a + validate(v, items), 0),
        items: b.items.map(({ i, s }) => ({
          i,
          s,
          name: items[i].name,
          price: validate({ i, s }, items),
          category: items[i].category,
          note: items[i].note,
        })),
      };

      await run("INSERT INTO orders (id, customer, value) VALUES (?, ?, ?)", [
        o.id,
        customer,
        JSON.stringify(o),
      ]);

      return send(o, 201);
    }

    if (req.url === "/api/staff" && role) {
      const row = await get("SELECT value FROM orders WHERE id=?", [b.id]);

      if (!row) return send({}, 404);

      const o = JSON.parse(row.value);

      if (o.status !== b.status || o.status === "Collected")
        return send({}, 409);

      o.status = stages[stages.indexOf(o.status) + 1];

      const result = await run(
        "UPDATE orders SET value=? WHERE id=? AND value=?",
        [JSON.stringify(o), o.id, row.value],
      );

      const changed = isPostgres ? result.rowCount : result.changes;

      if (!changed) return send({}, 409);

      return send(o);
    }

    send({}, 403);
  } catch {
    send({}, 400);
  }
});

// Initialize database before starting server
initDB()
  .then(setupShop)
  .then(() => {
    server.listen(8080, "127.0.0.1", () => {
      console.log("Caffino http://localhost:8080");
      console.log("Database: " + (isPostgres ? "PostgreSQL" : "SQLite"));
      console.log("BrewAI: " + (aiEnabled ? "Enabled" : "Disabled"));
    });
  })
  .catch((error) => {
    console.error("Database initialization failed:", error.message);
    process.exit(1);
  });
