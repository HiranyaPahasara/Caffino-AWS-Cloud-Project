const http = require('node:http');
const fs = require('node:fs');
const crypto = require('node:crypto');
const { OAuth2Client } = require('google-auth-library');
const { db, isPostgres } = require('./db');
const { askBrewAI } = require('./bedrock');

const menu = require('./menu.json');
const client = process.env.GOOGLE_CLIENT_ID || '';
const google = new OAuth2Client(client);
const owner = (process.env.SHOP_EMAIL || '').trim().toLowerCase();
const sessions = new Map();

const stages = ['Received', 'Brewing', 'Ready', 'Collected'];

// AI usage limits
const aiEnabled = process.env.AI_ENABLED === 'true';
const aiUsage = new Map();
const AI_USER_DAILY_LIMIT = 10;
const AI_GLOBAL_DAILY_LIMIT = 100;

let aiDay = '';
let aiTotal = 0;

function reserveAIRequest(userId) {
    const today = new Date().toISOString().slice(0, 10);

    if (aiDay !== today) {
        aiDay = today;
        aiTotal = 0;
        aiUsage.clear();
    }

    const used = aiUsage.get(userId) || 0;

    if (
        used >= AI_USER_DAILY_LIMIT ||
        aiTotal >= AI_GLOBAL_DAILY_LIMIT
    ) {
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
    : ['localhost:8080', '127.0.0.1:8080'];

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
        sql = sql.replace(/\?/g, () => '$' + (++i));
        sql = sql.replace(/\browid\b/g, 'seq');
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
        sql = sql.replace(/\?/g, () => '$' + (++i));
        return db.query(sql, params);
    }

    return db.prepare(sql).run(...params);
}

// Order validation
function validate(v) {
    if (
        !Number.isInteger(v.i) ||
        !menu[v.i] ||
        !Array.isArray(v.s) ||
        v.s.length !== 4 ||
        !v.s.every((a, k) =>
            Number.isInteger(a) &&
            a >= 0 &&
            a <= [2, 2, 2, 3][k]
        )
    ) throw Error();

    const { i, s } = v;

    if (i === 6 && (s[1] === 2 || s[2] !== 0))
        throw Error();

    return menu[i][1] +
        ((i < 4 || i === 6)
            ? 100 * (s[0] + s[2]) +
              (s[1] === 1 ? 120 : 0)
            : 0);
}

// HTTP server
const server = http.createServer(async (req, res) => {
    res.setHeader('Cache-Control', 'no-store');
    res.setHeader('X-Frame-Options', 'DENY');

    const send = (data, code = 200) => {
        res.writeHead(code, {
            'Content-Type': 'application/json'
        });
        res.end(JSON.stringify(data));
    };

    try {
        // Host validation
        if (!allowedHosts.includes(req.headers.host))
            return send({}, 403);

        // Expected origin based on environment
        const expectedOrigin =
            (isProduction ? 'https://' : 'http://') +
            req.headers.host;

        if (req.url === '/') {
            res.setHeader(
                'Content-Type',
                'text/html; charset=utf-8'
            );
            return res.end(
                fs.readFileSync(__dirname + '/index.html')
            );
        }

        let sid = (req.headers.cookie || '')
            .match(/(?:^|; )brew=([a-f0-9]{64})/)?.[1];

        let sess = sessions.get(sid);

        function start(user) {
            sessions.delete(sid);
            sid = crypto.randomBytes(32).toString('hex');

            sess = {
                user,
                expires: Date.now() + 28800000
            };

            sessions.set(sid, sess);

            // Secure cookies in production
            res.setHeader(
                'Set-Cookie',
                'brew=' + sid +
                '; HttpOnly; SameSite=Lax; Path=/; Max-Age=28800' +
                (isProduction ? '; Secure' : '')
            );
        }

        if (!sess || sess.expires < Date.now())
            start(null);

        const customer = sess.user?.sub ||
            crypto.createHash('sha256')
                .update(sid).digest('hex');

        const role = sess.user?.staff;
        const post = req.method === 'POST';

        if (req.method === 'GET') {
            if (req.url === '/api/me')
                return send({ client, user: sess.user });

            if (req.url === '/api/orders') {
                const rows = await all(
                    'SELECT value FROM orders WHERE customer=? ORDER BY rowid DESC',
                    [customer]
                );

                return send(
                    rows.map(o => JSON.parse(o.value))
                );
            }

            if (req.url === '/api/staff' && role) {
                const rows = await all(
                    'SELECT value FROM orders ORDER BY rowid DESC'
                );

                return send(
                    rows.map(o => JSON.parse(o.value))
                );
            }

            return send({}, 403);
        }

        // HTTP and HTTPS origin validation
        if (
            !post ||
            req.headers.origin !== expectedOrigin ||
            req.headers['content-type'] !== 'application/json'
        ) return send({}, 403);

        let raw = '';
        req.setEncoding('utf8');

        for await (const chunk of req) {
            raw += chunk;
            if (raw.length > 16384)
                return send({}, 413);
        }

        const b = JSON.parse(raw);

        // Amazon Bedrock AI endpoint
        if (req.url === '/api/ai') {

            if (!aiEnabled) {
                return send({
                    error: 'BrewAI is currently unavailable.'
                }, 503);
            }

            // Require Google authentication
            if (!sess.user?.sub) {
                return send({
                    error: 'Please sign in to use BrewAI.'
                }, 401);
            }

            // Validate AI question
            if (
                typeof b?.question !== 'string' ||
                !b.question.trim() ||
                b.question.length > 500
            ) {
                return send({
                    error: 'Enter a question of up to 500 characters.'
                }, 400);
            }

            // Protect AWS credits
            if (!reserveAIRequest(sess.user.sub)) {
                return send({
                    error: 'Daily AI usage limit reached.'
                }, 429);
            }

            try {
                const answer = await askBrewAI(
                    b.question.trim(),
                    menu
                );

                return send({ answer });

            } catch (error) {
                console.error(
                    'Bedrock request failed:',
                    error.name
                );

                return send({
                    error: 'BrewAI is temporarily unavailable.'
                }, 503);
            }
        }

        if (req.url === '/api/logout') {
            start(null);
            return send({});
        }

        if (req.url === '/api/login' && client) {
            const p = (await google.verifyIdToken({
                idToken: b.token,
                audience: client
            })).getPayload();

            if (!p.email_verified || !p.email || !p.sub)
                return send({}, 403);

            const u = {
                name: p.given_name || p.name || 'Member',
                sub: p.sub,
                staff: !!owner &&
                    p.email.toLowerCase() === owner &&
                    (/@gmail\.com$/i.test(p.email) || !!p.hd)
            };

            if (!sess.user) {
                await run(
                    'UPDATE orders SET customer=? WHERE customer=?',
                    [u.sub, customer]
                );
            }

            start(u);
            return send(u);
        }

        if (req.url === '/api/orders') {
            if (
                typeof b.name !== 'string' ||
                !b.name.trim() ||
                b.name.length > 40 ||
                !['ASAP', 'In 20 minutes', 'In 40 minutes']
                    .includes(b.pickup) ||
                !Array.isArray(b.items) ||
                !b.items.length ||
                b.items.length > 25
            ) return send({}, 400);

            const o = {
                id: crypto.randomBytes(5).toString('hex'),
                status: 'Received',
                at: Date.now(),
                name: b.name.trim(),
                pickup: b.pickup,
                total: b.items.reduce(
                    (a, v) => a + validate(v), 0
                ),
                items: b.items.map(({ i, s }) => ({ i, s }))
            };

            await run(
                'INSERT INTO orders (id, customer, value) VALUES (?, ?, ?)',
                [o.id, customer, JSON.stringify(o)]
            );

            return send(o, 201);
        }

        if (req.url === '/api/staff' && role) {
            const row = await get(
                'SELECT value FROM orders WHERE id=?',
                [b.id]
            );

            if (!row) return send({}, 404);

            const o = JSON.parse(row.value);

            if (o.status !== b.status ||
                o.status === 'Collected')
                return send({}, 409);

            o.status = stages[stages.indexOf(o.status) + 1];

            const result = await run(
                'UPDATE orders SET value=? WHERE id=? AND value=?',
                [JSON.stringify(o), o.id, row.value]
            );

            const changed = isPostgres
                ? result.rowCount
                : result.changes;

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
    .then(() => {
        server.listen(8080, '127.0.0.1', () => {
            console.log('Caffino http://localhost:8080');
            console.log(
                'Database: ' +
                (isPostgres ? 'PostgreSQL' : 'SQLite')
            );
            console.log(
                'BrewAI: ' +
                (aiEnabled ? 'Enabled' : 'Disabled')
            );
        });
    })
    .catch(error => {
        console.error('Database initialization failed:', error.message);
        process.exit(1);
    });